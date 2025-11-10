# VictoriaMetrics Schema - XRPL Sentinel v3.0

**Purpose:** Complete metric schema for VictoriaMetrics database with 100% v2.0 parity

**Total Metrics:** 43 (matching v2.0 Prometheus exactly)

**Format:** Prometheus exposition format (compatible with VictoriaMetrics)

**Source:** Based on `/home/grapedrop/projects/xrpl-validator-dashboard/src/exporters/prometheus_exporter.py`

---

## Metric Types

- **Gauge**: Point-in-time measurements (can go up or down)
- **Counter**: Monotonically increasing values (cumulative counts)
- **Info**: Metadata labels (key-value pairs)

---

## 1. State Metrics (4 metrics)

### xrpl_validator_state_value
- **Type:** Gauge
- **Description:** Validator state as numeric value (0-7)
- **Values:**
  - 0 = unknown
  - 1 = disconnected
  - 2 = connected
  - 3 = syncing
  - 4 = tracking
  - 5 = full
  - 6 = proposing
  - 7 = unreachable
- **Source:** WebSocket `server` stream OR HTTP `server_info`
- **Update:** Instant (WebSocket) or 30s (HTTP fallback)
- **Important Note:** The "proposing" state (value 6) is **only visible via internal CLI** (`docker exec <container> rippled -q server_state`). External APIs (HTTP/WebSocket) report "full" (value 5) as the effective operational state, even when actively proposing. This is expected rippled behavior - external monitoring sees "full" while internal state shows "proposing" during consensus rounds. **A healthy validator showing "full" IS actively proposing.** Verify actual proposing activity using validation metrics (`xrpl_validation_agreement_pct_*`).
- **Workaround (Optional):** If you prefer to see "PROPOSING" in the Grafana State panel, you can modify the value mapping to map both 4 (full) and 6 (proposing) to display text "PROPOSING". Note: This could show false positives if your validator is synced ("full") but not actually validating (e.g., missing validator_token configuration). Always verify with validation metrics to confirm actual proposing activity.

### xrpl_validator_state
- **Type:** Info
- **Description:** Current validator state as string
- **Labels:** `state` (string value like "proposing", "validating", etc.)
- **Source:** WebSocket `server` stream OR HTTP `server_info`
- **Update:** Instant (WebSocket) or 30s (HTTP fallback)
- **Important Note:** See note above for `xrpl_validator_state_value` - external APIs report "full" instead of "proposing" during consensus.

### xrpl_time_in_current_state_seconds
- **Type:** Gauge
- **Description:** Time spent in current state (calculated locally)
- **Unit:** Seconds
- **Source:** Calculated from state change timestamps
- **Update:** Continuous (local calculation)

### xrpl_server_state_duration_seconds
- **Type:** Gauge
- **Description:** Time in current state from rippled server
- **Unit:** Seconds (converted from microseconds)
- **Source:** HTTP `server_info` → `server_state_duration_us`
- **Update:** Every 30s (HTTP polling)

---

## 2. Ledger Metrics (5 metrics)

### xrpl_ledger_sequence
- **Type:** Gauge
- **Description:** Current validated ledger sequence number
- **Source:** WebSocket `ledger` stream → `validated_ledger.seq`
- **Update:** Instant (every 3-5 seconds as ledgers close)

### xrpl_ledger_age_seconds
- **Type:** Gauge
- **Description:** Age of last validated ledger
- **Unit:** Seconds (calculated: current_time - ledger_close_time)
- **Source:** WebSocket `ledger` stream
- **Update:** Instant

### xrpl_base_fee_xrp
- **Type:** Gauge
- **Description:** Network base transaction fee
- **Unit:** XRP (converted from drops)
- **Source:** WebSocket `ledger` stream → `fee_base`
- **Update:** Instant

### xrpl_reserve_base_xrp
- **Type:** Gauge
- **Description:** Base account reserve requirement
- **Unit:** XRP (converted from drops)
- **Source:** WebSocket `ledger` stream → `reserve_base`
- **Update:** Instant

### xrpl_reserve_inc_xrp
- **Type:** Gauge
- **Description:** Owner reserve increment per object
- **Unit:** XRP (converted from drops)
- **Source:** WebSocket `ledger` stream → `reserve_inc`
- **Update:** Instant

---

## 3. Peer Metrics (7 metrics)

### xrpl_peer_count
- **Type:** Gauge
- **Description:** Total number of connected peers
- **Source:** HTTP `server_info` → `peers`
- **Update:** Every 30s (HTTP polling)
- **Note:** Can also track via `peer_status` stream events

### xrpl_peers_inbound
- **Type:** Gauge
- **Description:** Number of inbound peer connections
- **Source:** HTTP `peers` command → count where `type` = "in"
- **Update:** Every 60s (HTTP polling)

### xrpl_peers_outbound
- **Type:** Gauge
- **Description:** Number of outbound peer connections
- **Source:** HTTP `peers` command → count where `type` = "out"
- **Update:** Every 60s (HTTP polling)

### xrpl_peers_insane
- **Type:** Gauge
- **Description:** Number of peers on wrong ledger (insane peers)
- **Source:** HTTP `peers` command → count where `sanity` = "insane"
- **Update:** Every 60s (HTTP polling)

### xrpl_peer_latency_p90_ms
- **Type:** Gauge
- **Description:** 90th percentile peer latency
- **Unit:** Milliseconds
- **Source:** HTTP `peers` command → calculate P90 from `latency` values
- **Update:** Every 60s (HTTP polling)

### xrpl_peer_disconnects_total
- **Type:** Counter
- **Description:** Total peer disconnections (cumulative)
- **Source:** HTTP `server_info` → `peer_disconnects`
- **Update:** Every 30s (increment by delta)

### xrpl_peer_disconnects_resources_total
- **Type:** Counter
- **Description:** Peer disconnections due to resource constraints
- **Source:** HTTP `server_info` → `peer_disconnects_resources`
- **Update:** Every 30s (increment by delta)

---

## 4. Performance Metrics (4 metrics)

### xrpl_load_factor
- **Type:** Gauge
- **Description:** Server load factor (fee multiplier)
- **Source:** HTTP `server_info` → `load_factor`
- **Update:** Every 30s (HTTP polling)
- **Note:** May also be in `server` WebSocket stream (needs testing)

### xrpl_io_latency_ms
- **Type:** Gauge
- **Description:** Disk I/O latency
- **Unit:** Milliseconds
- **Source:** HTTP `server_info` → `io_latency_ms`
- **Update:** Every 30s (HTTP polling)

### xrpl_consensus_converge_time_seconds
- **Type:** Gauge
- **Description:** Time to reach consensus on last ledger
- **Unit:** Seconds
- **Source:** HTTP `server_info` → `last_close.converge_time_s`
- **Update:** Every 30s (HTTP polling)
- **Note:** May also be in `consensus` WebSocket stream (needs testing)

### xrpl_jq_trans_overflow_total
- **Type:** Counter
- **Description:** Transaction job queue overflows (cumulative)
- **Source:** HTTP `server_info` → `jq_trans_overflow`
- **Update:** Every 30s (increment by delta)

---

## 5. Transaction Metrics (1 metric)

### xrpl_transaction_rate
- **Type:** Gauge
- **Description:** Network transactions per second
- **Unit:** TPS (transactions per second)
- **Source:** WebSocket `ledger` stream → `txn_count` / ledger_close_interval
- **Update:** Instant (calculated from ledger stream)

---

## 6. Validation Metrics (11 metrics)

### xrpl_validation_quorum
- **Type:** Gauge
- **Description:** Number of validations needed for quorum
- **Source:** HTTP `server_info` → `validation_quorum`
- **Update:** Every 30s (HTTP polling)
- **Note:** May also be in `consensus` WebSocket stream (needs testing)

### xrpl_proposers
- **Type:** Gauge
- **Description:** Number of proposers in last consensus round
- **Source:** HTTP `server_info` → `last_close.proposers`
- **Update:** Every 30s (HTTP polling)
- **Note:** May also be in `consensus` WebSocket stream (needs testing)

### xrpl_validations_checked_total
- **Type:** Counter
- **Description:** Total validation messages processed by monitor
- **Source:** WebSocket `validations` stream (count each message)
- **Update:** Instant (increment on each validation)

### xrpl_validation_agreement_rate
- **Type:** Gauge
- **Description:** Validation agreement rate percentage (overall)
- **Unit:** Percentage (0-100)
- **Source:** Calculated from SQLite/VictoriaMetrics validation history
- **Update:** Continuous (recalculated from stored validations)

### xrpl_validation_rate
- **Type:** Gauge
- **Description:** Validation rate percentage (overall)
- **Unit:** Percentage (0-100)
- **Source:** Calculated from validation history
- **Update:** Continuous

### xrpl_validation_agreements_1h
- **Type:** Gauge
- **Description:** Number of ledgers agreed with consensus (last 1 hour)
- **Source:** Calculated from validation history (window query)
- **Update:** Continuous (rolling 1h window)

### xrpl_validation_missed_1h
- **Type:** Gauge
- **Description:** Number of ledgers missed/disagreed (last 1 hour)
- **Source:** Calculated from validation history (window query)
- **Update:** Continuous (rolling 1h window)

### xrpl_validation_agreements_24h
- **Type:** Gauge
- **Description:** Number of ledgers agreed with consensus (last 24 hours)
- **Source:** Calculated from validation history (window query)
- **Update:** Continuous (rolling 24h window)

### xrpl_validation_missed_24h
- **Type:** Gauge
- **Description:** Number of ledgers missed/disagreed (last 24 hours)
- **Source:** Calculated from validation history (window query)
- **Update:** Continuous (rolling 24h window)

### xrpl_validation_agreement_pct_1h
- **Type:** Gauge
- **Description:** Agreement percentage (last 1 hour)
- **Unit:** Percentage (0-100)
- **Source:** Calculated: (agreements_1h / (agreements_1h + missed_1h)) * 100
- **Update:** Continuous

### xrpl_validation_agreement_pct_24h
- **Type:** Gauge
- **Description:** Agreement percentage (last 24 hours)
- **Unit:** Percentage (0-100)
- **Source:** Calculated: (agreements_24h / (agreements_24h + missed_24h)) * 100
- **Update:** Continuous

---

## 7. State Accounting Metrics (2 metrics with labels)

### xrpl_state_accounting_duration_seconds{state="..."}
- **Type:** Gauge (labeled)
- **Description:** Time spent in each state since server start
- **Unit:** Seconds (converted from microseconds)
- **Labels:** `state` (e.g., "proposing", "validating", "tracking", etc.)
- **Source:** HTTP `server_state` → `state_accounting[state].duration_us`
- **Update:** Every 5 minutes (HTTP polling)

### xrpl_state_accounting_transitions{state="..."}
- **Type:** Gauge (labeled)
- **Description:** Number of transitions into each state
- **Labels:** `state`
- **Source:** HTTP `server_state` → `state_accounting[state].transitions`
- **Update:** Every 5 minutes (HTTP polling)

---

## 8. System Metrics (3 metrics)

### xrpl_validator_uptime_seconds
- **Type:** Gauge
- **Description:** Validator (rippled) uptime in seconds
- **Unit:** Seconds
- **Source:** HTTP `server_info` → `uptime`
- **Update:** Every 30s (HTTP polling)

### xrpl_initial_sync_duration_seconds
- **Type:** Gauge
- **Description:** Time taken for initial ledger sync
- **Unit:** Seconds (converted from microseconds)
- **Source:** HTTP `server_state` → `initial_sync_duration_us`
- **Update:** Every 5 minutes (HTTP polling)

### xrpl_monitor_uptime_seconds
- **Type:** Gauge
- **Description:** Monitor application uptime
- **Unit:** Seconds (calculated: current_time - start_time)
- **Source:** Calculated locally
- **Update:** Continuous

---

## 9. Database Size Metrics (2 metrics)

### xrpl_ledger_db_bytes
- **Type:** Gauge
- **Description:** Main ledger database size
- **Unit:** Bytes
- **Source:** HTTP `server_state` → `db_sizes.ledger_db`
- **Update:** Every 5 minutes (HTTP polling)

### xrpl_ledger_nudb_bytes
- **Type:** Gauge
- **Description:** NuDB key-value store size
- **Unit:** Bytes
- **Source:** HTTP `server_state` → `db_sizes.nudb`
- **Update:** Every 5 minutes (HTTP polling)
- **Note:** v2.0 uses `ledger_nudb_bytes`, keep same name

---

## 10. Counter Metrics (3 metrics)

### xrpl_state_changes_total
- **Type:** Counter
- **Description:** Total validator state changes (cumulative)
- **Source:** Calculated locally (increment on state transitions)
- **Update:** Instant (on state change events)

### xrpl_alerts_sent_total
- **Type:** Counter
- **Description:** Total alerts sent by monitor (cumulative)
- **Source:** Calculated locally (increment on alert dispatch)
- **Update:** Instant (when alerts sent)

### xrpl_api_errors_total
- **Type:** Counter
- **Description:** Total API errors encountered (cumulative)
- **Source:** Calculated locally (increment on API failures)
- **Update:** Instant (on error occurrence)

---

## 11. Info Metrics (1 metric)

### xrpl_server
- **Type:** Info
- **Description:** Server information metadata
- **Labels:**
  - `build_version` (e.g., "2.2.0")
  - `node_size` (e.g., "huge", "large", "medium", "small")
  - `pubkey_validator` (validator public key starting with "nH")
  - `complete_ledgers` (ledger range string like "32570-93847123")
- **Source:** HTTP `server_state`
- **Update:** Once at startup, refresh if changed

---

## Summary Statistics

| Category | Gauges | Counters | Info | Total |
|----------|--------|----------|------|-------|
| State | 3 | 0 | 1 | 4 |
| Ledger | 5 | 0 | 0 | 5 |
| Peer | 5 | 2 | 0 | 7 |
| Performance | 3 | 1 | 0 | 4 |
| Transaction | 1 | 0 | 0 | 1 |
| Validation | 10 | 1 | 0 | 11 |
| State Accounting | 2 | 0 | 0 | 2 |
| System | 3 | 0 | 0 | 3 |
| Database | 2 | 0 | 0 | 2 |
| Counters | 0 | 3 | 0 | 3 |
| Info | 0 | 0 | 1 | 1 |
| **TOTAL** | **34** | **7** | **2** | **43** |

---

## Data Collection Strategy

**WebSocket Streams (22-27 metrics, 51-63%):**
- `ledger` stream → 5 ledger metrics + transaction_rate
- `server` stream → 3 state metrics + state_changes_total
- `validations` stream → 9 validation metrics + validations_checked_total
- `consensus` stream → potentially 3 performance/validation metrics (needs testing)
- `peer_status` stream → potentially peer_count tracking

**HTTP Polling (16-21 metrics, 37-49%):**
- `server_info` every 30s → 11 metrics (state, peers, performance, validation, system)
- `peers` every 60s → 4 metrics (peer details and latency)
- `server_state` every 5min → 6 metrics (state accounting, database sizes, initial sync)
- `server_state` at startup → 1 metric (server info)

**Local Calculations (5 metrics):**
- monitor_uptime_seconds
- time_in_current_state_seconds
- state_changes_total
- alerts_sent_total
- api_errors_total

**Total HTTP Requests:** ~3.2/min (92% reduction from v2.0's 42/min)

---

## VictoriaMetrics Write Format

All metrics will be written in Prometheus exposition format:

```
# Gauge example
xrpl_ledger_sequence 93847123

# Gauge with timestamp (milliseconds)
xrpl_ledger_age_seconds 4.2 1699564823000

# Labeled gauge
xrpl_state_accounting_duration_seconds{state="proposing"} 86400.5

# Counter (VictoriaMetrics handles cumulative)
xrpl_state_changes_total 42

# Info metric (labels only, value always 1)
xrpl_validator_state_info{state="proposing"} 1
xrpl_server_info{build_version="2.2.0",node_size="huge",pubkey_validator="nHU...",complete_ledgers="32570-93847123"} 1
```

---

## Implementation Notes

1. **Metric Names:** Exactly match v2.0 (100% Grafana dashboard compatibility)
2. **Units:** Convert microseconds → seconds, drops → XRP where needed
3. **Counters:** Track last value and write deltas to VictoriaMetrics
4. **Info Metrics:** Write as labeled metrics with value=1
5. **Batch Writes:** Group up to 100 metrics per VictoriaMetrics write request
6. **Error Handling:** Increment `api_errors_total` on VictoriaMetrics write failures
7. **Timestamps:** Include millisecond timestamps for accurate time-series data

---

**Document Version:** 1.0
**Created:** 2025-11-09
**Source:** v2.0 `/src/exporters/prometheus_exporter.py`
**Status:** ✅ Complete baseline for v3.0 implementation
