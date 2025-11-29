# XRPL Monitor Monitor Architecture

**Phase 2 Design:** Async WebSocket Monitor with Event-Driven Metric Collection

---

## Overview

The monitor is an async Python application that:
1. Connects to rippled via WebSocket (xrpl-py)
2. Subscribes to real-time event streams
3. Processes events and extracts metrics
4. Writes metrics to VictoriaMetrics
5. Supplements with HTTP polling for missing metrics

---

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                      XRPL Monitor Monitor                       │
│                                                                  │
│  ┌──────────────┐         ┌─────────────────┐                  │
│  │   Main Loop  │────────▶│  Stream Manager │                  │
│  │  (async)     │         │                 │                  │
│  └──────────────┘         └────────┬────────┘                  │
│         │                           │                            │
│         │                  ┌────────▼────────┐                  │
│         │                  │ WebSocket Client│                  │
│         │                  │   (xrpl-py)     │                  │
│         │                  └────────┬────────┘                  │
│         │                           │                            │
│    ┌────▼─────┐         WebSocket  │  Subscriptions             │
│    │  HTTP    │         Events ────┘                            │
│    │  Poller  │            │                                     │
│    │ (async)  │            │                                     │
│    └────┬─────┘            │                                     │
│         │         ┌────────▼───────────┐                        │
│         │         │  Stream Handlers   │                        │
│         │         ├────────────────────┤                        │
│         │         │ • Ledger Handler   │                        │
│         │         │ • Server Handler   │                        │
│         │         │ • Validations      │                        │
│         │         │ • Consensus (opt)  │                        │
│         │         │ • Peer Status(opt) │                        │
│         │         └────────┬───────────┘                        │
│         │                  │                                     │
│         │         ┌────────▼───────────┐                        │
│         └────────▶│  Metric Collector  │                        │
│                   │                    │                        │
│                   └────────┬───────────┘                        │
│                            │                                     │
│                   ┌────────▼───────────┐                        │
│                   │ VictoriaMetrics    │                        │
│                   │      Client        │                        │
│                   └────────────────────┘                        │
└──────────────────────────┬───────────────────────────────────┘
                           │
                           ▼
                  VictoriaMetrics DB
```

---

## Component Design

### 1. Main Loop (`src/monitor/main.py`)

**Responsibilities:**
- Initialize all components
- Start WebSocket connection
- Start HTTP poller
- Handle graceful shutdown
- Restart on failures

**Pseudocode:**
```python
async def main():
    # Initialize clients
    victoria_client = VictoriaMetricsClient()
    xrpl_client = XRPLWebSocketClient(url=RIPPLED_WS_URL)

    # Initialize handlers
    handlers = {
        'ledger': LedgerHandler(victoria_client),
        'server': ServerHandler(victoria_client),
        'validations': ValidationsHandler(victoria_client)
    }

    # Start all tasks
    tasks = [
        asyncio.create_task(xrpl_client.connect_and_subscribe(handlers)),
        asyncio.create_task(http_poller(victoria_client)),
        asyncio.create_task(monitor_uptime_updater(victoria_client))
    ]

    # Wait for shutdown signal
    await asyncio.gather(*tasks)
```

---

### 2. XRPL WebSocket Client (`src/clients/xrpl_client.py`)

**Wrapper around xrpl-py's AsyncWebsocketClient**

**Responsibilities:**
- Connect to rippled WebSocket
- Subscribe to streams
- Route messages to handlers
- Auto-reconnect on disconnection

**Key Methods:**
```python
class XRPLWebSocketClient:
    async def connect(self):
        """Connect to rippled WebSocket"""

    async def subscribe(self, streams: List[str]):
        """Subscribe to WebSocket streams"""

    async def listen(self, handlers: Dict[str, Handler]):
        """Listen for messages and route to handlers"""

    async def request(self, command: str, params: dict):
        """Make HTTP-style request over WebSocket"""
```

---

### 3. Stream Handlers

Each handler processes a specific stream type and extracts metrics.

#### Ledger Handler (`src/handlers/ledger_handler.py`)

**Subscribes to:** `ledger` stream

**Metrics Collected (6 total):**
- `xrpl_ledger_sequence` - Ledger index
- `xrpl_ledger_age_seconds` - Calculated from ledger_time
- `xrpl_base_fee_xrp` - From fee_base (drops → XRP)
- `xrpl_reserve_base_xrp` - From reserve_base (drops → XRP)
- `xrpl_reserve_inc_xrp` - From reserve_inc (drops → XRP)
- `xrpl_transaction_rate` - From txn_count / ledger_close_interval

**Event Frequency:** Every 3-5 seconds (ledger close)

**Example Message:**
```json
{
  "type": "ledgerClosed",
  "ledger_index": 93847123,
  "ledger_hash": "ABC123...",
  "ledger_time": 778825230,
  "fee_base": 10,
  "reserve_base": 10000000,
  "reserve_inc": 2000000,
  "txn_count": 25
}
```

---

#### Server Handler (`src/handlers/server_handler.py`)

**Subscribes to:** `server` stream

**Metrics Collected (3-4 total):**
- `xrpl_validator_state_value` - Numeric state (0-6)
- `xrpl_validator_state_info` - String state ("proposing", etc.)
- `xrpl_time_in_current_state_seconds` - Calculated locally
- `xrpl_state_changes_total` - Counter (increment on state change)
- `xrpl_load_factor` - If included in stream (needs testing)

**Event Frequency:** On state changes (rare, seconds to minutes)

**Example Message:**
```json
{
  "type": "serverStatus",
  "server_status": "proposing",
  "load_base": 256,
  "load_factor": 256
}
```

---

#### Validations Handler (`src/handlers/validations_handler.py`)

**Subscribes to:** `validations` stream

**Metrics Collected (9-11 total):**
- `xrpl_validations_checked_total` - Counter (increment on each validation)
- `xrpl_validation_agreements_1h` - Calculated from validation history
- `xrpl_validation_missed_1h` - Calculated from validation history
- `xrpl_validation_agreements_24h` - Calculated from validation history
- `xrpl_validation_missed_24h` - Calculated from validation history
- `xrpl_validation_agreement_pct_1h` - Calculated percentage
- `xrpl_validation_agreement_pct_24h` - Calculated percentage
- `xrpl_validation_agreement_rate` - Overall rate
- `xrpl_validation_rate` - Overall rate

**Event Frequency:** HIGH (150-300 messages per ledger, every 3-5 seconds)

**Storage Needed:** In-memory circular buffer for validation history (1h + 24h windows)

**Example Message:**
```json
{
  "type": "validationReceived",
  "validation_public_key": "nHU...",
  "ledger_hash": "ABC...",
  "ledger_index": 93847123,
  "flags": 1,
  "signature": "3045..."
}
```

---

### 4. HTTP Poller (`src/monitor/http_poller.py`)

**Purpose:** Poll for metrics NOT available via WebSocket

**Polling Schedule:**
- **Every 30s:** `server_info` command
  - io_latency_ms
  - load_factor (if not in server stream)
  - validation_quorum
  - proposers
  - uptime
  - peer_disconnects
  - server_state_duration

- **Every 60s:** `peers` command (via HTTP admin API)
  - peers_inbound
  - peers_outbound
  - peers_insane
  - peer_latency_p90
  - **Note:** Uses HTTP instead of WebSocket for reliable admin authentication

- **Every 5min:** `server_state` command (via WebSocket)
  - state_accounting
  - database_sizes
  - initial_sync_duration

- **Once at startup:** `server_state` command
  - Server info (build_version, node_size, pubkey_validator)

**Total HTTP Requests:** ~3.2/min (92% reduction from v2.0)

---

### 5. Metric Collector (`src/models/metric_collector.py`)

**Purpose:** Central service for writing metrics to VictoriaMetrics

**Responsibilities:**
- Batch metrics from multiple handlers
- Apply timestamps
- Write to VictoriaMetrics
- Handle write errors

**Key Methods:**
```python
class MetricCollector:
    def __init__(self, victoria_client):
        self.victoria_client = victoria_client
        self.batch = []

    async def collect(self, metric: Metric):
        """Add metric to batch"""

    async def flush(self):
        """Write batch to VictoriaMetrics"""

    async def start_periodic_flush(self):
        """Flush every N seconds"""
```

---

## Data Flow

### WebSocket Event Flow

```
rippled WebSocket
    │
    ├─▶ ledger event
    │       │
    │       ├─▶ LedgerHandler.handle(event)
    │       │       │
    │       │       ├─▶ Extract: ledger_sequence, age, fees, reserves
    │       │       └─▶ MetricCollector.collect(metrics)
    │       │
    │       └─▶ VictoriaMetrics (batch write)
    │
    ├─▶ server event
    │       │
    │       └─▶ ServerHandler.handle(event)
    │               │
    │               ├─▶ Detect state change?
    │               ├─▶ Update time_in_state
    │               └─▶ MetricCollector.collect(metrics)
    │
    └─▶ validation event
            │
            └─▶ ValidationsHandler.handle(event)
                    │
                    ├─▶ Add to validation history buffer
                    ├─▶ Calculate 1h/24h stats
                    └─▶ MetricCollector.collect(metrics)
```

### HTTP Polling Flow

```
Every 30s Timer
    │
    └─▶ HTTPPoller.poll_server_info()
            │
            ├─▶ Request: server_info
            ├─▶ Extract: io_latency, validation_quorum, etc.
            └─▶ MetricCollector.collect(metrics)
```

---

## State Management

### In-Memory State

**Validation History Buffer:**
```python
class ValidationHistory:
    def __init__(self):
        self.validations = deque(maxlen=10000)  # ~24h at 15/min

    def add(self, validation):
        self.validations.append({
            'timestamp': time.time(),
            'ledger_index': validation.ledger_index,
            'agreed': validation.agreed_with_network
        })

    def stats_1h(self) -> dict:
        cutoff = time.time() - 3600
        recent = [v for v in self.validations if v['timestamp'] > cutoff]
        agreed = sum(1 for v in recent if v['agreed'])
        return {
            'agreed': agreed,
            'missed': len(recent) - agreed,
            'percentage': (agreed / len(recent) * 100) if recent else 0
        }
```

**Server State Tracking:**
```python
class StateTracker:
    def __init__(self):
        self.current_state = None
        self.state_since = None

    def update(self, new_state):
        if new_state != self.current_state:
            self.current_state = new_state
            self.state_since = time.time()

    def time_in_state(self) -> float:
        return time.time() - self.state_since if self.state_since else 0
```

---

## Error Handling

### WebSocket Disconnection
```python
try:
    await xrpl_client.listen(handlers)
except WebSocketException:
    logger.error("WebSocket disconnected, reconnecting in 5s")
    await asyncio.sleep(5)
    await xrpl_client.connect()
```

### VictoriaMetrics Write Failure
```python
# Client handles retries internally (3 attempts)
# If all fail, metrics are logged and discarded
# Increment xrpl_api_errors_total counter
```

### HTTP Polling Failure
```python
try:
    result = await http_client.request("server_info")
except Exception as e:
    logger.error(f"HTTP poll failed: {e}")
    # Increment xrpl_api_errors_total
    # Continue polling (don't crash)
```

---

## Configuration

**Environment Variables:**
```bash
# rippled connection
RIPPLED_WS_URL=ws://localhost:6006
RIPPLED_HTTP_URL=http://localhost:5005

# VictoriaMetrics
VICTORIA_METRICS_URL=http://victoria-metrics:8428

# Logging
LOG_LEVEL=INFO

# Polling intervals (seconds)
POLL_INTERVAL_SERVER_INFO=30
POLL_INTERVAL_PEERS=60
POLL_INTERVAL_SERVER_STATE=300
```

---

## Performance Considerations

### WebSocket Message Rate

**Estimated incoming messages per second:**
- Ledger: 0.2-0.3/sec (every 3-5s)
- Server: ~0.01/sec (rare state changes)
- Validations: **50-100/sec** (150-300 per ledger × 0.2-0.3 ledgers/sec)

**Total:** ~50-100 messages/sec (manageable for async Python)

### Memory Usage

**Validation history buffer:**
- 10,000 validations × ~100 bytes = ~1 MB
- Acceptable for in-memory storage

### VictoriaMetrics Writes

**Batch writes:**
- Every 5 seconds OR 100 metrics (whichever comes first)
- Estimated: 10-20 writes/min
- Much lower than v2.0's 42 HTTP requests/min

---

## Testing Strategy

### Unit Tests
- Test individual handlers with mock WebSocket events
- Test metric extraction logic
- Test validation history calculations

### Integration Tests
- Connect to live rippled (Docker test instance)
- Subscribe to streams
- Verify metrics written to VictoriaMetrics
- Validate metric values against rippled state

### Load Tests
- Simulate high validation message rate
- Verify memory usage stays bounded
- Confirm no message drops

---

## Implementation Order

**Phase 2a: Core Infrastructure**
1. ✅ VictoriaMetrics client (done in Phase 1)
2. XRPL WebSocket client wrapper
3. Main monitor loop skeleton

**Phase 2b: WebSocket Handlers**
1. Ledger handler (simplest, 6 metrics)
2. Server handler (state tracking)
3. Validations handler (complex, in-memory calculations)

**Phase 2c: HTTP Polling**
1. HTTP poller for server_info (30s)
2. HTTP poller for peers (60s)
3. HTTP poller for server_state (5min + startup)

**Phase 2d: Integration & Testing**
1. Connect to Docker rippled
2. Verify all metrics flowing
3. Run for 1 hour, validate data quality

---

**Document Version:** 1.0
**Created:** 2025-11-09
**Status:** Design approved, ready for implementation
