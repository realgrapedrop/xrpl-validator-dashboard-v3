# Peer Latency Alert Review - December 2025

**Review Period:** December 17-24, 2025 (7 days)
**Generated:** December 24, 2025

## Alert Configuration

| Setting | Value |
|---------|-------|
| **Rule Name** | Peer Latency Degradation |
| **UID** | cf3s82tit1zpca |
| **Metric** | `xrpl_peer_latency_p90_realtime` |
| **Threshold** | > 500ms |
| **Duration** | 2 minutes |
| **Severity** | Warning |
| **noDataState** | OK |

## Summary Statistics

| Metric | Value |
|--------|-------|
| Total data points | 2017 (5-min intervals) |
| Average latency | 278ms |
| Min latency | 222ms |
| Max latency | 2399ms |
| Samples above threshold | 31 |
| **Alerts fired** | **10** |
| **Alerts resolved** | **10** |

## Alert Incidents

### Alert History (Last 7 Days)

| # | 🔴 Fired | 🟢 Resolved | Duration | Max Latency | Notes |
|---|----------|-------------|----------|-------------|-------|
| 10 | Dec 23, 18:55 | Dec 23, 19:10 | ~15 min | 843ms | Evening spike |
| 9 | Dec 23, 11:02 | Dec 23, 11:12 | ~10 min | 1052ms | |
| 8 | Dec 23, 10:03 | Dec 23, 10:17 | ~14 min | 1953ms | |
| 7 | Dec 23, 09:27 | Dec 23, 09:33 | ~6 min | 736ms | Brief spike |
| 6 | Dec 22, 22:03 | Dec 22, 22:10 | ~7 min | 946ms | |
| 5 | Dec 22, 04:13 | Dec 22, 04:26 | ~13 min | 1595ms | |
| **4** | **Dec 22, 02:56** | **Dec 22, 03:48** | **~52 min** | **2399ms** | **Worst incident** |
| 3 | Dec 21, 15:13 | Dec 21, 15:24 | ~11 min | 1650ms | |
| 2 | Dec 19, 21:24 | Dec 19, 21:34 | ~10 min | 1611ms | |
| 1 | Dec 19, 17:56 | Dec 19, 18:03 | ~7 min | 804ms | |

### Detailed State Transitions

```
2025-12-23 19:10:30 | Alerting → Normal
2025-12-23 18:55:40 | Pending → Alerting
2025-12-23 18:53:40 | Normal → Pending
2025-12-23 11:12:00 | Alerting → Normal
2025-12-23 11:02:10 | Pending → Alerting
2025-12-23 11:00:10 | Normal → Pending
2025-12-23 10:17:30 | Alerting → Normal
2025-12-23 10:03:50 | Pending → Alerting
2025-12-23 10:01:50 | Normal → Pending
2025-12-23 09:33:50 | Alerting → Normal
2025-12-23 09:27:10 | Pending → Alerting
2025-12-23 09:25:10 | Normal → Pending
2025-12-22 22:10:30 | Alerting → Normal
2025-12-22 22:03:40 | Pending → Alerting
2025-12-22 22:01:40 | Normal → Pending
2025-12-22 04:26:30 | Alerting → Normal
2025-12-22 04:13:40 | Pending → Alerting
2025-12-22 04:11:40 | Normal → Pending
2025-12-22 03:48:30 | Alerting → Normal
2025-12-22 02:56:40 | Pending → Alerting
2025-12-22 02:54:40 | Normal → Pending
2025-12-21 15:24:00 | Alerting → Normal
2025-12-21 15:13:20 | Pending → Alerting
2025-12-21 15:11:20 | Normal → Pending
2025-12-19 21:34:30 | Alerting → Normal
2025-12-19 21:24:50 | Pending → Alerting
2025-12-19 21:22:50 | Normal → Pending
2025-12-19 18:03:30 | Alerting → Normal
2025-12-19 17:56:40 | Pending → Alerting
2025-12-19 17:54:40 | Normal → Pending
```

## Analysis

### Key Observations

1. **Worst Incident (Dec 22, 02:56-03:48)**
   - Duration: 52 minutes
   - Peak latency: 2399ms (nearly 5x threshold)
   - 10 consecutive samples above 500ms
   - Occurred during early morning hours (possible network maintenance?)

2. **Pattern Analysis**
   - Most incidents resolve within 10-15 minutes
   - Spikes tend to cluster (Dec 22-23 had 7 of 10 incidents)
   - No stuck alerts - all properly resolved
   - Average latency (278ms) is healthy, spikes are transient

3. **Alert Effectiveness**
   - 500ms threshold appears appropriate
   - 2-minute duration prevents noise from brief spikes
   - All alerts properly transitioned through Pending → Alerting → Normal

### Recommendations

1. **Monitor Dec 22-23 pattern** - Multiple incidents may indicate upstream network issues
2. **Consider correlation** - Check if peer count drops coincide with latency spikes
3. **Threshold review** - Current 500ms threshold seems appropriate given 278ms average

## Why High Peer Latency Doesn't Affect Validations

**Key observation:** Despite 10 peer latency alerts firing (some with 2000ms+ latency), missed validations remained at 0-2, consistent with healthy UNL validators.

### Understanding P90 Latency

The metric `xrpl_peer_latency_p90_realtime` is the **90th percentile** latency from rippled's `peers` command. This means:

- With ~20 peers, P90 = the 2nd slowest peer's latency
- When P90 spikes to 800-2400ms, **90% of peers (18 out of 20) still have normal latency**
- Only **2 peers** are slow, and those 2 slow peers drag up the P90 metric

### Likely Causes of Latency Spikes

| Cause | Likelihood | Why It Doesn't Affect Validations |
|-------|------------|-----------------------------------|
| **Geographic outliers** | High | Peers in distant regions (Asia, S. America) naturally have higher latency. Consensus uses closer peers. |
| **Peer reconnections** | High | When a peer reconnects, initial latency is high. Temporary. |
| **Non-validator stock nodes** | Medium | Some peers are regular rippled nodes under heavy load, not UNL validators. |
| **BGP routing changes** | Medium | Internet routing shifts can temporarily increase latency to specific peers. |
| **Slow peer hardware** | Low | Their server, not yours. |

### Why Validations Aren't Affected

1. **Consensus only needs a subset** - You don't need all peers, just enough UNL validators
2. **Validation path is different** - Validations go to/from UNL validators specifically, not random peers
3. **Small messages** - Validation messages are tiny and can tolerate some latency
4. **Redundant paths** - Multiple routes to each UNL validator

### Pattern Analysis

Looking at the specific spikes:

- **Dec 22 02:56-03:48** (52 min, 2399ms peak) - Likely a peer with connectivity issues or a distant peer that eventually disconnected
- **Most spikes ~10-15 min** - Consistent with peer reconnection/stabilization time

### Threshold Considerations

The current 500ms threshold may be too sensitive for P90. Options to reduce noise:

1. **Raise threshold to 1000ms** - P90 > 1000ms is more indicative of real network issues
2. **Add peer count correlation** - Alert only if P90 > 500ms AND peer_count drops significantly
3. **Switch to P50 (median)** - More stable metric, less affected by outliers

## Raw Data Location

- VictoriaMetrics query: `xrpl_peer_latency_p90_ms`
- State-exporter metric: `xrpl_peer_latency_p90_realtime`
- Alert rule file: `config/grafana/provisioning/alerting/alert-rules.yaml`

## Commands Used for Analysis

```bash
# Query 7-day latency data
curl -s "http://localhost:8429/api/v1/query_range?query=xrpl_peer_latency_p90_ms&start=$(date -d '7 days ago' +%s)&end=$(date +%s)&step=5m"

# Get alert state history
curl -s -u admin:admin2 "http://localhost:3003/api/v1/rules/history?ruleUID=cf3s82tit1zpca&from=$(date -d '7 days ago' +%s)&to=$(date +%s)"
```
