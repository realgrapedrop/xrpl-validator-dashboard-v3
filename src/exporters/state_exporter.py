#!/usr/bin/env python3
"""
Real-time State Exporter for rippled

Polls rippled HTTP API every 2 seconds for server state.
Exposes both /metrics and /api/v1/query endpoints for Grafana.

Purpose: Provide instant state updates for Grafana dashboard (2-3s latency)
bypassing VictoriaMetrics storage lag (20-30s latency).

Key feature: Implements minimal Prometheus query API so Grafana can query
directly without going through VictoriaMetrics.
"""
import os
import asyncio
import logging
import time
import json
import re
from http.server import HTTPServer, BaseHTTPRequestHandler
from urllib.parse import urlparse, parse_qs
import threading
import httpx

# Configuration
HTTP_URL = os.getenv("XRPL_HTTP_URL", "http://localhost:5005")
POLL_INTERVAL = float(os.getenv("POLL_INTERVAL", "2"))
EXPORTER_PORT = int(os.getenv("EXPORTER_PORT", "9103"))
INSTANCE = os.getenv("INSTANCE_LABEL", "validator")
LOG_LEVEL = os.getenv("LOG_LEVEL", "INFO")

# Setup logging
logging.basicConfig(
    level=getattr(logging, LOG_LEVEL.upper()),
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# State value mapping (aligned with collector)
# 0 = DOWN (rippled not responding or null status)
# 1-7 = rippled states
STATE_VALUES = {
    'down': 0,
    'disconnected': 1,
    'connected': 2,
    'syncing': 3,
    'tracking': 4,
    'full': 5,
    'validating': 6,
    'proposing': 7
}

# Global state storage (updated by polling loop)
current_metrics = {
    'state_value': 0,
    'state_name': 'down',
    'timestamp': time.time()
}
metrics_lock = threading.Lock()


class MetricsHandler(BaseHTTPRequestHandler):
    """HTTP handler for /metrics and /api/v1/query endpoints"""

    def log_message(self, format, *args):
        """Suppress default HTTP logging (too noisy)"""
        pass

    def do_GET(self):
        """Handle GET requests"""
        parsed = urlparse(self.path)

        if parsed.path == '/metrics':
            self.serve_metrics()
        elif parsed.path == '/api/v1/query':
            self.serve_query(parsed)
        elif parsed.path == '/health' or parsed.path == '/':
            self.serve_health()
        else:
            self.send_error(404, "Not Found")

    def do_POST(self):
        """Handle POST requests (Grafana sometimes uses POST for queries)"""
        parsed = urlparse(self.path)

        if parsed.path == '/api/v1/query':
            # Read POST body for query parameter
            content_length = int(self.headers.get('Content-Length', 0))
            post_body = self.rfile.read(content_length).decode('utf-8')
            # Parse form data
            params = parse_qs(post_body)
            self.serve_query(parsed, post_params=params)
        else:
            self.send_error(404, "Not Found")

    def serve_health(self):
        """Serve health check endpoint"""
        self.send_response(200)
        self.send_header('Content-Type', 'text/plain')
        self.end_headers()
        self.wfile.write(b'OK')

    def serve_metrics(self):
        """Serve Prometheus exposition format metrics"""
        with metrics_lock:
            state_value = current_metrics['state_value']
            state_name = current_metrics['state_name']

        lines = []

        # xrpl_state_realtime_value
        lines.append('# HELP xrpl_state_realtime_value Real-time validator state as numeric value (0-7)')
        lines.append('# TYPE xrpl_state_realtime_value gauge')
        lines.append(f'xrpl_state_realtime_value{{instance="{INSTANCE}"}} {state_value}')

        # xrpl_state_realtime (one line per state)
        lines.append('# HELP xrpl_state_realtime Real-time validator state (1=current state, 0=other states)')
        lines.append('# TYPE xrpl_state_realtime gauge')
        for name in STATE_VALUES.keys():
            value = 1 if name == state_name else 0
            lines.append(f'xrpl_state_realtime{{instance="{INSTANCE}",state="{name}"}} {value}')

        content = '\n'.join(lines) + '\n'

        self.send_response(200)
        self.send_header('Content-Type', 'text/plain; charset=utf-8')
        self.end_headers()
        self.wfile.write(content.encode('utf-8'))

    def serve_query(self, parsed, post_params=None):
        """Serve Prometheus query API response"""
        # Get query from URL params or POST body
        if post_params:
            query = post_params.get('query', [''])[0]
        else:
            params = parse_qs(parsed.query)
            query = params.get('query', [''])[0]

        with metrics_lock:
            state_value = current_metrics['state_value']
            state_name = current_metrics['state_name']
            timestamp = current_metrics['timestamp']

        # Handle different queries
        result = []

        if 'xrpl_state_realtime_value' in query:
            # Return numeric state value
            result.append({
                "metric": {
                    "__name__": "xrpl_state_realtime_value",
                    "instance": INSTANCE
                },
                "value": [timestamp, str(state_value)]
            })
        elif 'xrpl_state_realtime' in query:
            # Check if query filters by state label
            state_filter = None
            match = re.search(r'state\s*=\s*["\']?(\w+)["\']?', query)
            if match:
                state_filter = match.group(1)

            for name in STATE_VALUES.keys():
                if state_filter and name != state_filter:
                    continue
                value = 1 if name == state_name else 0
                result.append({
                    "metric": {
                        "__name__": "xrpl_state_realtime",
                        "instance": INSTANCE,
                        "state": name
                    },
                    "value": [timestamp, str(value)]
                })
        else:
            # Unknown metric - return empty result
            pass

        response = {
            "status": "success",
            "data": {
                "resultType": "vector",
                "result": result
            }
        }

        content = json.dumps(response)

        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.end_headers()
        self.wfile.write(content.encode('utf-8'))


async def fetch_server_state(client: httpx.AsyncClient) -> dict:
    """
    Fetch server_info from rippled HTTP API

    Returns:
        dict with keys: server_state (str), state_value (int)
        Returns 'down' state if rippled is not responding or returns null
    """
    try:
        response = await client.post(
            HTTP_URL,
            json={"method": "server_info", "params": [{}]},
            timeout=5.0
        )

        if response.status_code == 200:
            data = response.json()

            if 'result' in data and 'info' in data['result']:
                info = data['result']['info']
                server_state = info.get('server_state')

                # Handle null or missing server_state as DOWN
                if not server_state or server_state == 'null':
                    logger.debug("rippled returned null server_state (still starting up)")
                    return {
                        'server_state': 'down',
                        'state_value': 0
                    }

                server_state = server_state.lower()
                state_value = STATE_VALUES.get(server_state, 0)

                return {
                    'server_state': server_state,
                    'state_value': state_value
                }
            else:
                logger.warning(f"Unexpected response format: {data}")
                return {'server_state': 'down', 'state_value': 0}
        else:
            logger.error(f"HTTP {response.status_code}: {response.text}")
            return {'server_state': 'down', 'state_value': 0}

    except httpx.ConnectError:
        logger.debug("rippled not reachable (connection refused)")
        return {'server_state': 'down', 'state_value': 0}
    except httpx.TimeoutException:
        logger.warning("rippled HTTP timeout")
        return {'server_state': 'down', 'state_value': 0}
    except Exception as e:
        logger.error(f"Error fetching server_info: {e}", exc_info=True)
        return {'server_state': 'down', 'state_value': 0}


# Track last state for change detection
last_state = None


async def run_polling_loop():
    """
    Main loop: Poll rippled HTTP API every 2 seconds and update metrics
    """
    global last_state, current_metrics

    async with httpx.AsyncClient() as client:
        logger.info(f"Starting state polling loop: {HTTP_URL} every {POLL_INTERVAL}s")

        while True:
            try:
                result = await fetch_server_state(client)

                if result:
                    server_state = result['server_state']
                    state_value = result['state_value']

                    # Update global metrics (thread-safe)
                    with metrics_lock:
                        current_metrics['state_value'] = state_value
                        current_metrics['state_name'] = server_state
                        current_metrics['timestamp'] = time.time()

                    # Log state changes
                    if last_state != server_state:
                        if last_state is not None:
                            logger.info(f"State changed: {last_state} → {server_state} (value={state_value})")
                        else:
                            logger.info(f"Initial state: {server_state} (value={state_value})")
                        last_state = server_state

                await asyncio.sleep(POLL_INTERVAL)

            except Exception as e:
                logger.error(f"Error in polling loop: {e}", exc_info=True)
                await asyncio.sleep(POLL_INTERVAL)


def run_http_server():
    """Run the HTTP server in a separate thread"""
    server = HTTPServer(('0.0.0.0', EXPORTER_PORT), MetricsHandler)
    logger.info(f"HTTP server started on port {EXPORTER_PORT}")
    logger.info(f"Endpoints: /metrics, /api/v1/query, /health")
    server.serve_forever()


def main():
    """Start HTTP server and run polling loop"""
    try:
        # Start HTTP server in background thread
        server_thread = threading.Thread(target=run_http_server, daemon=True)
        server_thread.start()

        # Run polling loop in main thread
        asyncio.run(run_polling_loop())

    except KeyboardInterrupt:
        logger.info("Exporter stopped by user")
    except Exception as e:
        logger.error(f"Fatal error: {e}", exc_info=True)
        raise


if __name__ == "__main__":
    main()
