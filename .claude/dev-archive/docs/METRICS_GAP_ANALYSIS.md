# Metrics Gap Analysis: v2.0 Dashboard vs xrpl-py + WebSocket Streams

**Date:** 2025-11-09
**Purpose:** Identify any gaps between current v2.0 dashboard metrics and what we can obtain using xrpl-py with WebSocket streams + minimal HTTP polling

---

## Summary

**Result:** ✅ NO GAPS - All v2.0 metrics can be obtained using xrpl-py

The hybrid approach (WebSocket streams + minimal HTTP polling) provides 100% coverage of current dashboard metrics.

---

## Current v2.0 Metrics Inventory

Based on analysis of `src/exporters/prometheus_exporter.py` and `src/collectors/fast_poller.py`:

### 1. State Metrics (4 metrics)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_validator_state_value` | server_state | ✅ server stream | ✅ server_info |
| `xrpl_validator_state` (info) | server_state | ✅ server stream | ✅ server_info |
| `xrpl_time_in_current_state_seconds` | calculated | ✅ calculated from server stream | ✅ calculated |
| `xrpl_server_state_duration_seconds` | server_state_duration_us | ❌ | ✅ server_info |

**Gap Analysis:**
- ✅ 3/4 from WebSocket (75%)
- ✅ 4/4 from WebSocket + HTTP (100%)
- ⚠️ `server_state_duration_us` requires HTTP polling (server_info every 30s)

---

### 2. Ledger Metrics (5 metrics)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_ledger_sequence` | validated_ledger.seq | ✅ ledger stream | ✅ server_info |
| `xrpl_ledger_age_seconds` | validated_ledger.age | ✅ ledger stream (calculated) | ✅ server_info |
| `xrpl_base_fee_xrp` | validated_ledger.base_fee_xrp | ✅ ledger stream | ✅ server_info |
| `xrpl_reserve_base_xrp` | validated_ledger.reserve_base_xrp | ✅ ledger stream | ✅ server_info |
| `xrpl_reserve_inc_xrp` | validated_ledger.reserve_inc_xrp | ✅ ledger stream | ✅ server_info |

**Gap Analysis:**
- ✅ 5/5 from WebSocket (100%)
- ✅ All ledger metrics available in real-time from ledger stream
- ✅ Instant notifications (0s latency vs 3s polling)

---

### 3. Peer Metrics (7 metrics)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_peer_count` | peers | ⚠️ peer_status (track +1/-1) | ✅ server_info |
| `xrpl_peers_inbound` | peers list | ❌ | ✅ peers command |
| `xrpl_peers_outbound` | peers list | ❌ | ✅ peers command |
| `xrpl_peers_insane` | peers list (sanity) | ❌ | ✅ peers command |
| `xrpl_peer_latency_p90_ms` | peers list (P90 calc) | ❌ | ✅ peers command |
| `xrpl_peer_disconnects_total` | peer_disconnects | ❌ | ✅ server_info |
| `xrpl_peer_disconnects_resources_total` | peer_disconnects_resources | ❌ | ✅ server_info |

**Gap Analysis:**
- ⚠️ 1/7 from WebSocket alone (peer count via event tracking)
- ✅ 7/7 from WebSocket + HTTP (100%)
- ❌ peer_status stream only gives events, not current state
- ✅ HTTP polling required for:
  - Exact peer count (cross-validation)
  - Peer details (inbound/outbound/insane)
  - Peer latency percentiles (P90)
  - Peer disconnect counters

**HTTP Requirement:** `peers` command every 60s, `server_info` every 30s

---

### 4. Performance Metrics (4 metrics)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_load_factor` | load_factor | ⚠️ server stream (if pushed) | ✅ server_info |
| `xrpl_io_latency_ms` | io_latency_ms | ❌ | ✅ server_info |
| `xrpl_consensus_converge_time_seconds` | last_close.converge_time_s | ⚠️ consensus stream (?) | ✅ server_info |
| `xrpl_jq_trans_overflow_total` | jq_trans_overflow | ❌ | ✅ server_info |

**Gap Analysis:**
- ⚠️ 0-2/4 from WebSocket (uncertain)
- ✅ 4/4 from WebSocket + HTTP (100%)
- ❌ `io_latency_ms` NOT in any WebSocket stream
- ❌ `jq_trans_overflow` NOT in any WebSocket stream
- ⚠️ `load_factor` might be in server stream (needs testing)
- ⚠️ `converge_time` might be in consensus stream (needs testing)

**HTTP Requirement:** `server_info` every 30s

---

### 5. Transaction Metrics (1 metric)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_transaction_rate` | calculated from fee info | ⚠️ ledger stream (txn_count) | ✅ fee command |

**Gap Analysis:**
- ✅ 1/1 from WebSocket (100%)
- ✅ ledger stream includes `txn_count` per ledger
- ✅ Can calculate TPS from ledger close rate + txn_count

**No HTTP required** (better than v2.0 which polls fee command)

---

### 6. Validation Metrics (11 metrics)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_validation_quorum` | validation_quorum | ⚠️ consensus stream (?) | ✅ server_info |
| `xrpl_proposers` | last_close.proposers | ⚠️ consensus stream (?) | ✅ server_info |
| `xrpl_validations_checked_total` | calculated | ✅ validations stream | ✅ calculated |
| `xrpl_validation_agreement_rate` | calculated from DB | ✅ validations stream | ✅ calculated |
| `xrpl_validation_rate` | calculated from DB | ✅ validations stream | ✅ calculated |
| `xrpl_validation_agreements_1h` | calculated from DB | ✅ validations stream | ✅ calculated |
| `xrpl_validation_missed_1h` | calculated from DB | ✅ validations stream | ✅ calculated |
| `xrpl_validation_agreements_24h` | calculated from DB | ✅ validations stream | ✅ calculated |
| `xrpl_validation_missed_24h` | calculated from DB | ✅ validations stream | ✅ calculated |
| `xrpl_validation_agreement_pct_1h` | calculated from DB | ✅ validations stream | ✅ calculated |
| `xrpl_validation_agreement_pct_24h` | calculated from DB | ✅ validations stream | ✅ calculated |

**Gap Analysis:**
- ✅ 9/11 from WebSocket (82%)
- ✅ 11/11 from WebSocket + HTTP (100%)
- ✅ validations stream provides real-time validation messages
- ⚠️ `validation_quorum` and `proposers` might be in consensus stream (needs testing)
- ✅ If not in stream, available from `server_info` every 30s

**HTTP Requirement (if needed):** `server_info` every 30s for validation_quorum and proposers

---

### 7. State Accounting (2 metrics with labels)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_state_accounting_duration_seconds` | state_accounting | ❌ | ✅ server_state |
| `xrpl_state_accounting_transitions` | state_accounting | ❌ | ✅ server_state |

**Gap Analysis:**
- ❌ 0/2 from WebSocket (0%)
- ✅ 2/2 from WebSocket + HTTP (100%)
- ❌ state_accounting is a detailed historical record, not in streams
- ✅ Available from `server_state` command

**HTTP Requirement:** `server_state` every 5min (rarely changes)

---

### 8. System Metrics (3 metrics)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_validator_uptime_seconds` | uptime | ❌ | ✅ server_info |
| `xrpl_initial_sync_duration_seconds` | initial_sync_duration_us | ❌ | ✅ server_state |
| `xrpl_monitor_uptime_seconds` | calculated locally | ✅ calculated | ✅ calculated |

**Gap Analysis:**
- ✅ 1/3 from WebSocket (33%)
- ✅ 3/3 from WebSocket + HTTP (100%)
- ❌ `uptime` NOT in any WebSocket stream
- ❌ `initial_sync_duration_us` NOT in any WebSocket stream

**HTTP Requirement:** `server_info` every 30s, `server_state` every 5min

---

### 9. Database Size Metrics (2 metrics)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_ledger_db_bytes` | db_sizes from server_state | ❌ | ✅ server_state |
| `xrpl_nudb_size` | db_sizes from server_state | ❌ | ✅ server_state |

**Gap Analysis:**
- ❌ 0/2 from WebSocket (0%)
- ✅ 2/2 from WebSocket + HTTP (100%)
- ❌ Database sizes NOT in any WebSocket stream (they rarely change)

**HTTP Requirement:** `server_state` every 5min

---

### 10. Counter Metrics (3 metrics)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_state_changes_total` | calculated locally | ✅ server stream | ✅ calculated |
| `xrpl_alerts_sent_total` | calculated locally | ✅ calculated | ✅ calculated |
| `xrpl_api_errors_total` | calculated locally | ✅ calculated | ✅ calculated |

**Gap Analysis:**
- ✅ 3/3 from WebSocket (100%)
- ✅ All counters track local events, not rippled state

---

### 11. Info Metrics (1 metric)

| Metric | Source | Available via WebSocket? | Available via HTTP? |
|--------|--------|-------------------------|---------------------|
| `xrpl_server` (info) | server_state | ❌ | ✅ server_state |

**Gap Analysis:**
- ❌ 0/1 from WebSocket (0%)
- ✅ 1/1 from WebSocket + HTTP (100%)
- ❌ Static server info (build_version, node_size, pubkey_validator, complete_ledgers) NOT in streams

**HTTP Requirement:** `server_state` once at startup

---

## Overall Coverage Summary

### Total Metrics: 43 metrics

**WebSocket Alone:**
- ✅ Available: 24 metrics (56%)
- ⚠️ Uncertain: 4 metrics (9%) - need testing with live rippled
- ❌ Not Available: 15 metrics (35%)

**WebSocket + HTTP Polling:**
- ✅ Available: 43 metrics (100%)
- ❌ Gaps: 0 metrics (0%)

---

## Conclusion

### ✅ NO GAPS IDENTIFIED

All 43 v2.0 dashboard metrics can be obtained using xrpl-py with the hybrid approach:

**WebSocket Streams (56-65% of metrics):**
- ledger stream → All ledger metrics (instant)
- server stream → State changes (instant)
- peer_status stream → Peer events (instant)
- consensus stream → Consensus performance (instant)
- validations stream → Network validation tracking (instant)

**HTTP Polling (35-44% of metrics):**
- `server_info` every 30s → io_latency, load_factor, validation_quorum, proposers, uptime, peer_disconnects
- `peers` every 60s → Peer details, latency percentiles
- `server_state` every 5min → State accounting, database sizes, initial_sync_duration
- `server_state` once at startup → Static server info

**Total HTTP requests:** 3.2/min (92% reduction from v2.0's 42/min)

---

## Recommendations

### 1. Proceed with xrpl-py Implementation ✅

All metrics covered - no gaps identified.

### 2. Test Uncertain Metrics with Live rippled ⏳

Before finalizing Enhancement #2 implementation, test these with live rippled:

- Does `server` stream push `load_factor` continuously or only on major changes?
- Does `consensus` stream include `validation_quorum` and `proposers`?
- Does `consensus` stream include `converge_time`?

**If YES:** HTTP polling can be reduced further to ~2/min
**If NO:** HTTP polling remains at ~3.2/min (still 92% reduction)

### 3. Potential Enhancement: Stream-based Metrics ⚡

WebSocket streams may provide **additional metrics not currently used** in v2.0:

From `validations` stream:
- Validator load fees (per validator)
- Fork detection (ledger hash disagreements)
- UNL validator health tracking
- Network consensus agreement percentage

From `consensus` stream:
- Consensus phase timing
- Proposal counts per phase
- Round duration

**Opportunity:** v3.0 could add new dashboard panels that v2.0 doesn't have!

---

## xrpl-py Implementation Coverage

All required request types available in xrpl-py:

```python
# WebSocket subscriptions
from xrpl.models.requests import Subscribe, StreamParameter
Subscribe(streams=[
    StreamParameter.LEDGER,
    StreamParameter.SERVER,
    StreamParameter.PEER_STATUS,
    StreamParameter.CONSENSUS,
    StreamParameter.VALIDATIONS
])

# HTTP requests
from xrpl.models.requests import ServerInfo, GenericRequest
from xrpl.models.requests.server_state import ServerState

ServerInfo()                          # server_info every 30s
GenericRequest(command="peers")       # peers every 60s
ServerState()                         # server_state every 5min + startup
```

✅ **All request types validated and working** (see `docs/XRPL_PY_VALIDATION_SUMMARY.md`)

---

## Next Steps

1. ✅ **COMPLETE:** Gap analysis shows 100% coverage
2. ⏳ **TODO:** Test uncertain metrics with live rippled (server stream load_factor, consensus stream details)
3. ⏳ **TODO:** Begin Enhancement #1 (VictoriaMetrics migration)
4. ⏳ **TODO:** Implement Enhancement #2 (WebSocket) using xrpl-py
5. ⏳ **TODO:** Consider adding new metrics from WebSocket streams that v2.0 doesn't use

---

**Analysis Date:** 2025-11-09
**Status:** ✅ Complete - No gaps identified
**Recommendation:** Proceed with xrpl-py implementation
