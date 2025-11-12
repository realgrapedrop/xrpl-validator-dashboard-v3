# Architecture Overview - v3.0

**Event-Driven Real-Time Monitoring System**

---

## System Design Philosophy

v3.0 is built on three core principles:

1. **Event-Driven** - React to real-time events, don't poll unnecessarily
2. **Type-Safe** - Use Python type hints and validated models throughout
3. **Simple** - Single database, official libraries, clean separation of concerns

---

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                    XRPL Validator Node (rippled)                    │
│                                                                      │
│  ┌──────────────────────┐           ┌───────────────────────────┐  │
│  │  WebSocket API       │           │  HTTP JSON-RPC API        │  │
│  │  Port: 6006          │           │  Port: 5005               │  │
│  │                      │           │                           │  │
│  │  Streams:            │           │  Methods:                 │  │
│  │  • ledger            │           │  • server_info            │  │
│  │  • server            │           │  • peers                  │  │
│  │  • peer_status       │           │  • server_state           │  │
│  │  • consensus         │           │                           │  │
│  │  • validations       │           │                           │  │
│  └──────────────────────┘           └───────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
                  │                                  │
                  │                                  │
                  ▼                                  ▼
┌─────────────────────────────────────────────────────────────────────┐
│              XRPL Validator Dashboard v3.0 (Python)                 │
│                                                                      │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │                    Monitor (async_monitor.py)                 │  │
│  │                                                               │  │
│  │  Main async event loop coordinating all monitoring tasks     │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                      │
│  ┌─────────────────────────┐     ┌──────────────────────────────┐  │
│  │  WebSocket Handler      │     │  HTTP Poller                 │  │
│  │  (websocket_handler.py) │     │  (http_poller.py)            │  │
│  │                         │     │                              │  │
│  │  Uses xrpl-py:          │     │  Uses xrpl-py:               │  │
│  │  AsyncWebsocketClient   │     │  AsyncJsonRpcClient          │  │
│  │                         │     │  GenericRequest              │  │
│  │  Subscribes once,       │     │                              │  │
│  │  receives events        │     │  Polls periodically:         │  │
│  │  continuously           │     │  • server_info (30s)         │  │
│  │                         │     │  • peers (60s)               │  │
│  │  Event types:           │     │  • server_state (5min)       │  │
│  │  • ledgerClosed         │     │                              │  │
│  │  • serverStatus         │     │  Provides metrics not        │  │
│  │  • peerStatusChange     │     │  available in streams        │  │
│  │  • consensusPhase       │     │                              │  │
│  │  • validationReceived   │     │                              │  │
│  └─────────────────────────┘     └──────────────────────────────┘  │
│                  │                            │                      │
│                  └────────────┬───────────────┘                      │
│                               ▼                                      │
│                  ┌────────────────────────┐                          │
│                  │   Event Processor      │                          │
│                  │  (event_processor.py)  │                          │
│                  │                        │                          │
│                  │  • Parse events        │                          │
│                  │  • Calculate metrics   │                          │
│                  │  • Detect anomalies    │                          │
│                  │  • Trigger alerts      │                          │
│                  └────────────────────────┘                          │
│                               │                                      │
│                               ▼                                      │
│                  ┌────────────────────────┐                          │
│                  │  VictoriaMetrics       │                          │
│                  │  Client                │                          │
│                  │  (victoria_client.py)  │                          │
│                  │                        │                          │
│                  │  • Format metrics      │                          │
│                  │  • Batch writes        │                          │
│                  │  • Handle errors       │                          │
│                  └────────────────────────┘                          │
└─────────────────────────────────────────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      VictoriaMetrics (Docker)                       │
│                                                                      │
│  Time-series database storing all metrics                           │
│  • PromQL query interface                                           │
│  • 30-day retention                                                 │
│  • Automatic compression (7x better than Prometheus)                │
│  • HTTP API on port 8428                                            │
└─────────────────────────────────────────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────────┐
│                         Grafana (Docker)                            │
│                                                                      │
│  Visualization and alerting platform                                │
│  • Pre-configured VictoriaMetrics datasource                        │
│  • Auto-provisioned dashboards                                      │
│  • Email alert rules                                                │
│  • Web UI on port 3000                                              │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Component Details

### 1. Monitor (async_monitor.py)

**Role:** Main orchestrator

**Responsibilities:**
- Initialize xrpl-py clients (WebSocket and HTTP)
- Start WebSocket subscription task
- Start HTTP polling tasks (30s, 60s, 5min intervals)
- Coordinate graceful shutdown
- Handle top-level errors

**Key Features:**
- Fully async using asyncio
- Runs multiple tasks concurrently
- Automatic reconnection on failures
- Signal handling (SIGTERM, SIGINT)

**Pseudo-code:**
```python
async def main():
    # Initialize clients
    ws_client = AsyncWebsocketClient(ws_url)
    http_client = AsyncJsonRpcClient(http_url)
    vm_client = VictoriaMetricsClient(vm_url)

    # Start concurrent tasks
    await asyncio.gather(
        websocket_handler.listen(ws_client, vm_client),
        http_poller.poll_30s(http_client, vm_client),
        http_poller.poll_60s(http_client, vm_client),
        http_poller.poll_5min(http_client, vm_client)
    )
```

---

### 2. WebSocket Handler (websocket_handler.py)

**Role:** Real-time event processing

**Responsibilities:**
- Subscribe to 5 WebSocket streams
- Process incoming events
- Extract metrics from events
- Write to VictoriaMetrics
- Handle stream-specific logic

**Streams Handled:**

| Stream | Event Type | Metrics Extracted |
|--------|-----------|-------------------|
| `ledger` | ledgerClosed | ledger_sequence, ledger_age, base_fee, reserves, txn_count |
| `server` | serverStatus | server_state, load_factor (if available) |
| `peer_status` | peerStatusChange | peer_connect/disconnect events |
| `consensus` | consensusPhase | validation_quorum, proposers, converge_time (if available) |
| `validations` | validationReceived | validation tracking, agreement rates |

**Key Features:**
- Non-blocking async iteration
- Auto-reconnect on disconnect
- Event type routing
- Error isolation (one stream failure doesn't crash others)

**Pseudo-code:**
```python
async def listen(ws_client, vm_client):
    async with ws_client as client:
        # Subscribe to all streams
        await client.send(Subscribe(
            streams=[
                StreamParameter.LEDGER,
                StreamParameter.SERVER,
                StreamParameter.PEER_STATUS,
                StreamParameter.CONSENSUS,
                StreamParameter.VALIDATIONS
            ]
        ))

        # Process events forever
        async for message in client:
            msg_type = message.get("type")

            if msg_type == "ledgerClosed":
                await handle_ledger_event(message, vm_client)
            elif msg_type == "serverStatus":
                await handle_server_event(message, vm_client)
            elif msg_type == "peerStatusChange":
                await handle_peer_event(message, vm_client)
            # ... etc
```

---

### 3. HTTP Poller (http_poller.py)

**Role:** Supplementary metric collection

**Responsibilities:**
- Poll HTTP API at scheduled intervals
- Collect metrics not available in WebSocket streams
- Write to VictoriaMetrics
- Handle polling errors

**Polling Schedule:**

| Method | Interval | Metrics |
|--------|----------|---------|
| `server_info` | 30s | io_latency, load_factor, validation_quorum, proposers, uptime, peer_disconnects |
| `peers` | 60s | peer_inbound, peer_outbound, peer_insane, peer_latency_p90 |
| `server_state` | 5min | state_accounting, database_sizes, initial_sync_duration |
| `server_state` | Startup | server_info (build_version, node_size, pubkey_validator) |

**Key Features:**
- Independent polling loops (failures isolated)
- Exponential backoff on errors
- Metric caching to avoid duplicate writes
- Graceful degradation

**Pseudo-code:**
```python
async def poll_30s(http_client, vm_client):
    while True:
        try:
            response = await http_client.request(ServerInfo())
            metrics = extract_server_info_metrics(response.result)
            await vm_client.write(metrics)
        except Exception as e:
            log_error(e)

        await asyncio.sleep(30)
```

---

### 4. Event Processor (event_processor.py)

**Role:** Metrics calculation and analysis

**Responsibilities:**
- Parse WebSocket and HTTP events
- Calculate derived metrics (e.g., transaction rate)
- Track state changes
- Detect anomalies
- Trigger alerts

**Processing Pipeline:**
```
Event → Validate → Extract → Calculate → Format → Write
```

**Example Calculations:**
- **Transaction Rate:** txn_count / ledger_interval (from ledger stream)
- **Validation Agreement Rate:** validations_matched / validations_total (from validations stream)
- **Peer Count:** Track +1/-1 from peer_status events (cross-check with server_info)

---

### 5. VictoriaMetrics Client (victoria_client.py)

**Role:** Database interface

**Responsibilities:**
- Format metrics in Prometheus exposition format
- Batch writes for efficiency
- Handle write errors and retries
- Health checks

**Metric Format:**
```python
# Prometheus exposition format
xrpl_ledger_sequence{validator="validator1"} 85000000 1699564800000
xrpl_server_state_value{state="proposing"} 6 1699564800000
```

**Key Features:**
- Batch writes (up to 100 metrics per request)
- Automatic timestamp handling
- Label support
- Error retry with exponential backoff

---

### 6. XRPL Client Wrapper (xrpl_client.py)

**Role:** xrpl-py abstraction

**Responsibilities:**
- Wrap AsyncWebsocketClient and AsyncJsonRpcClient
- Handle connection management
- Provide convenience methods
- Centralize error handling

**Why Wrapper?**
- Easier to mock for testing
- Consistent error handling
- Connection pooling (if needed later)
- Easier to swap xrpl-py version

---

## Data Flow

### Real-Time Event Flow (WebSocket)

```
rippled WebSocket → Subscribe → Event Stream → Parse Event → Extract Metrics
                                                                    ↓
                                                            VictoriaMetrics
                                                                    ↓
                                                                 Grafana
```

**Latency:** ~0-100ms from rippled event to VictoriaMetrics write

---

### Supplementary Polling Flow (HTTP)

```
Timer (30s/60s/5min) → HTTP Request → Parse Response → Extract Metrics
                                                              ↓
                                                      VictoriaMetrics
                                                              ↓
                                                           Grafana
```

**Latency:** 10-50ms per HTTP request + polling interval

---

## Technology Choices

### Why xrpl-py?

✅ **Official library** - Maintained by XRPL team
✅ **Type-safe** - Full Python type hints
✅ **Auto-validated** - Requests and responses validated
✅ **Async-native** - AsyncWebsocketClient and AsyncJsonRpcClient
✅ **Production-proven** - Used by major XRPL projects
✅ **Less code** - 60% reduction vs manual HTTP/WebSocket

### Why VictoriaMetrics?

✅ **Single database** - Replaces SQLite + Prometheus (simpler)
✅ **PromQL compatible** - Grafana dashboards work unchanged
✅ **Better compression** - 7x better than Prometheus
✅ **Lower resources** - 26-35% less RAM, 66-76% less disk
✅ **Production-proven** - Used at scale
✅ **Easy to operate** - Single binary, no dependencies

### Why Async Python?

✅ **Non-blocking** - WebSocket listener doesn't block HTTP polling
✅ **Efficient** - Single process handles all monitoring
✅ **Modern** - Python 3.8+ async/await is mature
✅ **Scalable** - Can handle high-volume streams (validations = 50-100/sec)

---

## Deployment Architecture

### Docker Compose Stack

```yaml
services:
  monitor:
    # Python monitoring application
    # Connects to rippled on host network
    # Writes to VictoriaMetrics

  victoria-metrics:
    # Time-series database
    # Stores all metrics
    # HTTP API on :8428

  grafana:
    # Dashboards and alerts
    # Queries VictoriaMetrics
    # Web UI on :3000
```

**Network:**
- Monitor → rippled (host network or bridge)
- Monitor → VictoriaMetrics (Docker network)
- Grafana → VictoriaMetrics (Docker network)
- User → Grafana (exposed port 3000)

**Volumes:**
- `victoria_data` - Persistent metrics storage
- `grafana_data` - Dashboard and config storage

---

## Error Handling Strategy

### Connection Errors

**WebSocket disconnect:**
1. Log error
2. Wait 5 seconds
3. Reconnect automatically
4. Re-subscribe to streams

**HTTP timeout:**
1. Log warning
2. Retry with exponential backoff (max 3 attempts)
3. Continue on failure (don't crash)

### Data Errors

**Invalid event:**
1. Log error with event details
2. Skip event
3. Continue processing

**VictoriaMetrics write failure:**
1. Log error
2. Retry once
3. Drop metrics on failure (don't queue - prevents memory leak)

### Fatal Errors

**xrpl-py client initialization failure:**
- Log error
- Exit with non-zero code
- Systemd/Docker will restart

---

## Performance Characteristics

### Resource Usage (Estimated)

| Resource | v2.0 | v3.0 | Improvement |
|----------|------|------|-------------|
| **CPU (idle)** | 2-5% | 1-3% | Lower |
| **CPU (active)** | 5-15% | 3-10% | Lower |
| **RAM** | 180-230 MB | 100-150 MB | 26-35% less |
| **Disk (30d)** | 611 MB - 2.1 GB | 200-500 MB | 66-76% less |
| **Network** | 42 req/min × 50KB ≈ 2 MB/min | 3.2 req/min × 50KB + WS ≈ 0.5 MB/min | 75% less |

### Throughput

**WebSocket events:**
- Ledger closes: ~20-30/min (every 3-5 seconds)
- Server status: Variable (state changes)
- Peer status: Variable (connect/disconnect)
- Consensus: ~20-30/min (per ledger)
- Validations: ~1,500-3,000/min (50-100 per ledger)

**Total event rate:** ~1,500-3,500 events/min

**VictoriaMetrics writes:** ~1-2 writes/second (batched)

---

## Scalability

### Current Scale
- **Single validator** monitoring
- **43 metrics** tracked
- **~3,500 events/min** processed

### Future Scale (v4.1+)
- **Multiple validators** (10-100)
- **430-4,300 metrics** (43 per validator)
- **35,000-350,000 events/min**

**Scalability Strategy:**
- Async Python can handle this load easily
- VictoriaMetrics can handle millions of samples/sec
- May need to shard VictoriaMetrics if >1000 validators

---

## Security Considerations

### rippled API Access

**WebSocket (port 6006):**
- Should only accept localhost connections
- No authentication by default (secured by firewall)

**HTTP Admin API (port 5005):**
- Should only accept localhost connections
- No authentication by default (secured by firewall)

**Recommendation:** Use Docker host network mode or restrict to localhost only

### Grafana

**Default credentials:** admin/admin (must change on first login)

**Recommendations:**
- Change default password immediately
- Enable HTTPS (reverse proxy)
- Restrict access to dashboard (IP whitelist or VPN)

### VictoriaMetrics

**No authentication** by default

**Recommendations:**
- Not exposed to internet (Docker internal network)
- Only Grafana and monitor can access
- Optional: Add auth proxy if needed

---

## Monitoring the Monitor

### Health Checks

**Monitor process:**
- Systemd watchdog (if using systemd)
- Docker health check (if using Docker)
- Logs to stdout/stderr

**VictoriaMetrics:**
- HTTP health endpoint: `http://localhost:8428/health`
- Grafana datasource health check

**Grafana:**
- HTTP health endpoint: `http://localhost:3000/api/health`

### Alerting on Monitor Failures

**Grafana alert:**
- "Monitor offline" - No new metrics in 60 seconds
- "VictoriaMetrics down" - Datasource health check fails
- "WebSocket disconnected" - No ledger events in 30 seconds

---

## Testing Strategy

### Unit Tests
- Test event parsing logic
- Test metric calculations
- Test error handling
- Mock xrpl-py clients

### Integration Tests
- Test with real rippled (devnet/testnet)
- Verify all 43 metrics collected
- Test WebSocket reconnection
- Test HTTP polling fallback

### Load Tests
- Simulate high-volume validation stream
- Verify no memory leaks
- Verify VictoriaMetrics write performance

---

## Future Architecture Enhancements

### v4.1: Multi-Validator Support
- Monitor multiple validators from single dashboard
- Aggregate metrics across validators
- Comparative dashboards

### v4.2: Distributed Deployment
- Monitor instances on different servers
- Centralized VictoriaMetrics
- Federation support

### v4.3: Plugin System
- Custom metric collectors
- Custom alert handlers
- Custom exporters

---

**Document Version:** 1.0
**Date:** 2025-11-09
**Status:** Initial architecture design
