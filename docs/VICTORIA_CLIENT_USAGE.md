# VictoriaMetrics Client Usage Guide

**Module:** `src/clients/victoria_client.py`

**Purpose:** Async HTTP client for writing metrics to VictoriaMetrics in Prometheus exposition format.

---

## Quick Start

```python
import asyncio
from clients.victoria_client import VictoriaMetricsClient, create_gauge

async def main():
    # Create client
    client = VictoriaMetricsClient(url="http://localhost:8428")

    # Start connection
    await client.start()

    # Write a metric
    metric = create_gauge("xrpl_ledger_sequence", 93847123)
    await client.write_metric(metric, flush_immediately=True)

    # Close connection
    await client.close()

asyncio.run(main())
```

---

## Client Initialization

```python
from clients.victoria_client import VictoriaMetricsClient

client = VictoriaMetricsClient(
    url="http://localhost:8428",  # VictoriaMetrics base URL
    timeout=10.0,                  # HTTP request timeout (seconds)
    max_retries=3,                 # Retry attempts on failures
    batch_size=100                 # Max metrics per batch write
)
```

### Parameters

- **url**: VictoriaMetrics base URL (default: `http://localhost:8428`)
- **timeout**: HTTP request timeout in seconds (default: `10.0`)
- **max_retries**: Maximum retry attempts on write failures (default: `3`)
- **batch_size**: Maximum metrics per batch write (default: `100`)

---

## Connection Management

### Manual Start/Stop

```python
await client.start()   # Initialize HTTP client
await client.close()   # Close connection and flush pending metrics
```

### Context Manager (Recommended)

```python
async with VictoriaMetricsClient(url="http://localhost:8428") as client:
    # Use client
    await client.write_metric(metric)
# Automatically closes and flushes on exit
```

---

## Creating Metrics

### Gauge Metrics

Gauges represent point-in-time measurements (can go up or down).

```python
from clients.victoria_client import create_gauge

# Simple gauge
metric = create_gauge("xrpl_ledger_sequence", 93847123)

# Gauge with labels
metric = create_gauge(
    name="xrpl_peer_count",
    value=25,
    labels={"region": "us-east"}
)

# Gauge with custom timestamp (milliseconds)
metric = create_gauge(
    name="xrpl_load_factor",
    value=1.0,
    timestamp=1699564823000
)
```

### Counter Metrics

Counters are monotonically increasing values (cumulative counts).

```python
from clients.victoria_client import create_counter

# Simple counter
metric = create_counter("xrpl_state_changes_total", 42)

# Counter with labels
metric = create_counter(
    name="xrpl_validations_checked_total",
    value=12500,
    labels={"validator": "nHU123..."}
)
```

**Important:** Counters should always increase. Write the cumulative value, not the delta.

### Info Metrics

Info metrics store metadata as labels (value is always 1).

```python
from clients.victoria_client import create_info

# Server information
metric = create_info(
    name="xrpl_server_info",
    labels={
        "build_version": "2.2.0",
        "node_size": "huge",
        "pubkey_validator": "nHU123...",
        "complete_ledgers": "32570-93847123"
    }
)
```

---

## Writing Metrics

### Single Metric

```python
# Write immediately (bypasses batching)
await client.write_metric(metric, flush_immediately=True)

# Add to batch (writes when batch_size reached)
await client.write_metric(metric, flush_immediately=False)
```

### Multiple Metrics (Batch)

```python
metrics = [
    create_gauge("xrpl_ledger_sequence", 93847123),
    create_gauge("xrpl_peer_count", 25),
    create_gauge("xrpl_load_factor", 1.0),
    create_counter("xrpl_state_changes_total", 42)
]

# Write entire batch immediately
await client.write_metrics(metrics, flush_immediately=True)
```

### Manual Flush

```python
# Write any pending metrics in the batch
await client.flush()
```

---

## Health Check

```python
is_healthy = await client.health_check()
if is_healthy:
    print("VictoriaMetrics is ready")
else:
    print("VictoriaMetrics is not responding")
```

---

## Querying Metrics

The client supports PromQL queries:

```python
# Execute instant query
result = await client.query("xrpl_ledger_sequence")

if result and result.get("data", {}).get("result"):
    value = float(result["data"]["result"][0]["value"][1])
    print(f"Current ledger: {value}")
```

**Note:** Use VictoriaMetrics range queries for recently written data:
```python
# Range query (last 5 minutes)
result = await client.query("xrpl_ledger_sequence[5m]")
```

---

## Complete Example: XRPL Monitor

```python
import asyncio
import time
from clients.victoria_client import (
    VictoriaMetricsClient,
    create_gauge,
    create_counter,
    create_info
)

async def write_xrpl_metrics():
    """Write realistic XRPL validator metrics"""

    async with VictoriaMetricsClient(url="http://localhost:8428") as client:
        # Check health
        if not await client.health_check():
            print("VictoriaMetrics is not available")
            return

        timestamp = int(time.time() * 1000)

        # Prepare batch of metrics
        metrics = [
            # State metrics
            create_gauge("xrpl_validator_state_value", 6, timestamp=timestamp),
            create_info(
                "xrpl_validator_state_info",
                {"state": "proposing"},
                timestamp=timestamp
            ),

            # Ledger metrics
            create_gauge("xrpl_ledger_sequence", 93847123, timestamp=timestamp),
            create_gauge("xrpl_ledger_age_seconds", 4, timestamp=timestamp),
            create_gauge("xrpl_base_fee_xrp", 0.00001, timestamp=timestamp),

            # Peer metrics
            create_gauge("xrpl_peer_count", 25, timestamp=timestamp),
            create_gauge("xrpl_peers_inbound", 12, timestamp=timestamp),
            create_gauge("xrpl_peers_outbound", 13, timestamp=timestamp),

            # Performance metrics
            create_gauge("xrpl_load_factor", 1, timestamp=timestamp),
            create_gauge("xrpl_io_latency_ms", 5, timestamp=timestamp),

            # Validation metrics
            create_gauge("xrpl_validation_quorum", 28, timestamp=timestamp),
            create_gauge("xrpl_validation_agreements_1h", 1150, timestamp=timestamp),
            create_gauge("xrpl_validation_agreement_pct_1h", 99.8, timestamp=timestamp),

            # Counters
            create_counter("xrpl_state_changes_total", 42, timestamp=timestamp),
            create_counter("xrpl_validations_checked_total", 12500, timestamp=timestamp),

            # Server info
            create_info(
                "xrpl_server_info",
                {
                    "build_version": "2.2.0",
                    "node_size": "huge",
                    "pubkey_validator": "nHU...",
                    "complete_ledgers": "32570-93847123"
                },
                timestamp=timestamp
            )
        ]

        # Write all metrics in one batch
        await client.write_metrics(metrics, flush_immediately=True)
        print(f"✓ Wrote {len(metrics)} metrics to VictoriaMetrics")

asyncio.run(write_xrpl_metrics())
```

---

## Metric Format Reference

### Prometheus Exposition Format

Metrics are written in Prometheus text format:

```
# Simple gauge
xrpl_ledger_sequence 93847123 1699564823000

# Labeled gauge
xrpl_peer_count{region="us-east"} 25 1699564823000

# Counter (cumulative value)
xrpl_state_changes_total 42 1699564823000

# Info metric (labels only, value=1)
xrpl_server_info{build_version="2.2.0",node_size="huge"} 1 1699564823000
```

**Format:** `metric_name{label1="value1",label2="value2"} value timestamp_ms`

---

## Error Handling

The client includes automatic retry logic with exponential backoff:

```python
# Retries automatically on failure
await client.write_metric(metric)

# Check logs for write failures
# Metrics are discarded after max_retries attempts
```

**Logging levels:**
- `DEBUG`: Successful writes, query results
- `WARNING`: Write failures (retrying)
- `ERROR`: Write failures after all retries

---

## Best Practices

### 1. Use Context Managers

```python
# Good: Automatically closes and flushes
async with VictoriaMetricsClient() as client:
    await client.write_metric(metric)

# Avoid: Manual start/close (risk of unflushed data)
client = VictoriaMetricsClient()
await client.start()
await client.write_metric(metric)
# Might forget to close!
```

### 2. Batch Writes for Performance

```python
# Good: Batch multiple metrics
metrics = [gauge1, gauge2, counter1, info1]
await client.write_metrics(metrics)

# Inefficient: Multiple individual writes
await client.write_metric(gauge1, flush_immediately=True)
await client.write_metric(gauge2, flush_immediately=True)
```

### 3. Use Explicit Timestamps

```python
import time

timestamp = int(time.time() * 1000)

# Good: All metrics in a batch have the same timestamp
metrics = [
    create_gauge("metric1", 10, timestamp=timestamp),
    create_gauge("metric2", 20, timestamp=timestamp)
]
```

### 4. Handle Health Checks

```python
async with VictoriaMetricsClient() as client:
    if not await client.health_check():
        logger.error("VictoriaMetrics unavailable, skipping write")
        return

    await client.write_metrics(metrics)
```

---

## Prometheus vs VictoriaMetrics

VictoriaMetrics is compatible with Prometheus format but has some differences:

### Query Behavior
- **Instant queries** (`/api/v1/query`): May require data to be within recent time window
- **Range queries** (`/api/v1/query_range`): Recommended for recently written data

### Write Format
- Both support Prometheus exposition format
- VictoriaMetrics has better write performance
- VictoriaMetrics supports longer retention periods

### Integration
```python
# Works with both Prometheus and VictoriaMetrics
client = VictoriaMetricsClient(url="http://localhost:8428")  # VictoriaMetrics
client = VictoriaMetricsClient(url="http://localhost:9090")  # Prometheus
```

---

## Testing

Run integration tests:

```bash
# Start VictoriaMetrics
docker compose up -d victoria-metrics

# Activate venv
source venv/bin/activate

# Run tests
python tests/integration/test_victoria_write.py
```

Expected output:
```
======================================================================
VictoriaMetrics Client Integration Tests
======================================================================
✓ Basic write test passed
✓ Labeled metrics test passed
✓ Counter test passed
✓ Info metric test passed
✓ Real XRPL metrics test passed
======================================================================
Results: 5-6 passed
======================================================================
```

---

## Troubleshooting

### Metrics not appearing in queries

**Issue:** Wrote metrics but instant queries return empty results

**Solution:** Use range queries for recently written data:
```python
# Instead of instant query
result = await client.query("xrpl_ledger_sequence")

# Use range query
result = await client.query("xrpl_ledger_sequence[5m]")
```

### Connection timeout

**Issue:** `httpx.TimeoutException` on writes

**Solutions:**
- Increase timeout: `VictoriaMetricsClient(timeout=30.0)`
- Check VictoriaMetrics is running: `curl http://localhost:8428/health`
- Verify network connectivity

### Metrics discarded after retries

**Issue:** Logs show "Failed to write metrics after N attempts"

**Solutions:**
- Check VictoriaMetrics logs: `docker logs sentinel-victoria-metrics`
- Verify disk space (VictoriaMetrics needs storage)
- Increase retry attempts: `VictoriaMetricsClient(max_retries=5)`

---

## Related Documentation

- **[VICTORIAMETRICS_SCHEMA.md](VICTORIAMETRICS_SCHEMA.md)** - Complete metric schema (43 metrics)
- **[METRICS.md](../../../xrpl-validator-dashboard/docs/METRICS.md)** - v2.0 metrics reference (read-only)
- **[Integration Tests](../../tests/integration/test_victoria_write.py)** - Client test examples

---

**Document Version:** 1.0
**Created:** 2025-11-09
**Module:** `src/clients/victoria_client.py`
**Status:** ✅ Production ready
