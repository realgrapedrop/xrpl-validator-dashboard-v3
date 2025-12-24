# Peer Latency Analysis & Improvement Plan

**Document Purpose:** Analyze peer latency alerts, understand root causes, and develop improvements for both alerting and validator tuning.

**Review Period:** December 17-24, 2025 (7 days)
**Last Updated:** December 24, 2025

---

## Table of Contents

1. [Executive Summary](#executive-summary)
2. [Current Alert Configuration](#current-alert-configuration)
3. [Alert History](#alert-history)
4. [Understanding P90 Latency](#understanding-p90-latency)
5. [Root Cause Analysis](#root-cause-analysis)
6. [rippled Peer Management Options](#rippled-peer-management-options)
7. [Improvement Plan](#improvement-plan)
8. [Appendix](#appendix)

---

## Executive Summary

### The Problem
- **10 peer latency alerts** fired in 7 days (threshold: >500ms for 2 minutes)
- Peak latency reached **2399ms** (Dec 22, 02:56-03:48)
- Alerts are noisy but **validation performance is unaffected** (0-2 missed validations)

### Key Finding
The P90 metric is sensitive to **geographic outliers** - just 2 slow peers out of 20 can spike the alert. This doesn't impact consensus because validators only need a subset of responsive peers.

### Actions Taken
1. **Alerting:** ✅ Implemented latency + disconnect rate correlation (Dec 24, 2025)
2. **Validator Tuning:** Configure `[ips_fixed]` with curated low-latency peers (pending)
3. **Monitoring:** Track which specific peers cause latency spikes (pending)

---

## Current Alert Configuration

| Setting | Value |
|---------|-------|
| **Rule Name** | Peer Latency with Disconnect Correlation |
| **UID** | cf3s82tit1zpca |
| **Metrics** | `xrpl_peer_latency_p90_realtime` + `xrpl_peer_disconnects_total` |
| **Condition** | Latency > 500ms **AND** Disconnects > 2 in 5m |
| **Duration** | 2 minutes |
| **Severity** | Warning |
| **noDataState** | OK |

### 7-Day Statistics

| Metric | Value |
|--------|-------|
| Total data points | 2017 (5-min intervals) |
| Average latency | 278ms |
| Min latency | 222ms |
| Max latency | 2399ms |
| Samples above threshold | 31 |
| **Alerts fired** | **10** |
| **Alerts resolved** | **10** |

---

## Alert History

### Last 7 Days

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

### Pattern Observations

- **Worst Incident (Dec 22, 02:56-03:48):** 52 minutes, peak 2399ms - likely a distant peer with connectivity issues
- **Most spikes resolve in 10-15 minutes** - consistent with peer reconnection/stabilization
- **Clustering on Dec 22-23** (7 of 10 incidents) - possible upstream network issues
- **All alerts properly resolved** - no stuck states

---

## Understanding P90 Latency

### What P90 Means

The metric `xrpl_peer_latency_p90_realtime` is the **90th percentile** latency from rippled's `peers` command:

```
With ~20 peers:
- P90 = the 2nd slowest peer's latency
- P50 (median) = the 10th peer's latency
```

### Why P90 Spikes Don't Affect Validations

When P90 spikes to 800-2400ms:
- **90% of peers (18 out of 20) still have normal latency**
- Only **2 peers** are slow - they drag up the P90 metric
- Consensus only needs a subset of responsive peers

**Key observation:** Despite 10 alerts (some with 2000ms+ latency), missed validations remained at 0-2, consistent with healthy UNL validators.

### Why Validations Aren't Affected

| Reason | Explanation |
|--------|-------------|
| **Consensus needs subset** | You don't need all peers, just enough UNL validators |
| **Different validation path** | Validations go to/from UNL validators specifically, not random peers |
| **Small messages** | Validation messages are tiny and tolerate latency |
| **Redundant paths** | Multiple routes to each UNL validator |

---

## Root Cause Analysis

### Likely Causes of Latency Spikes

| Cause | Likelihood | Description |
|-------|------------|-------------|
| **Geographic outliers** | High | Peers in distant regions (Asia, S. America) naturally have 500ms+ latency |
| **Peer reconnections** | High | Initial latency is high until connection stabilizes (~10-15 min) |
| **Non-validator stock nodes** | Medium | Regular rippled nodes under heavy load, not optimized validators |
| **BGP routing changes** | Medium | Internet routing shifts temporarily increase latency to specific peers |
| **Slow peer hardware** | Low | Their server performance issue, not yours |

### Specific Incident Analysis

| Incident | Likely Cause |
|----------|--------------|
| Dec 22, 02:56-03:48 (52 min, 2399ms) | Distant peer with connectivity issues, eventually disconnected |
| Dec 22-23 clustering (7 incidents) | Possible upstream network maintenance or BGP instability |
| Brief spikes (~6-10 min) | Peer reconnections stabilizing |

---

## rippled Peer Management Options

### Current Limitations

**rippled does NOT have built-in latency-based peer selection or automatic geographic optimization.** Peer management is manual.

### Available Configuration Options

| Feature | Config | Description |
|---------|--------|-------------|
| **Fixed Peers** | `[ips_fixed]` | Always connect to specific IPs - manually curated |
| **Peer Reservations** | `peer_reservations_add` | Reserve slots for specific node keys (survives IP changes) |
| **Max Peers** | `[peers_max]` | Limit total connections (default 21) |
| **Private Mode** | `[peer_private] 1` | Only connect to fixed peers, no auto-discovery |

### What's NOT Available

- Latency-based peer scoring/weighting
- Automatic geographic preference
- Auto-drop slow peers in favor of faster ones
- Bandwidth-based prioritization ([requested in GitHub #3061](https://github.com/XRPLF/rippled/issues/3061) but not implemented)

### Manual Peer Curation Strategy

To reduce latency spikes, manually configure low-latency peers:

```ini
# rippled.cfg

[peer_private]
1

[ips_fixed]
# Regional public hubs (example for US)
r.ripple.com 51235
s1.ripple.com 51235
hub.xrpl-commons.org 51235

# Add trusted peers in your geographic region
your-trusted-peer.example.com 51235
```

### Finding Good Peers

1. **XRPL Foundation Hubs:** [hub.xrpl-commons.org](https://xrpl.org/docs/infrastructure/configuration/peering/connect-your-rippled-to-the-xrp-test-net)
2. **Regional operators:** Contact validator operators in your geographic region
3. **Measure latency:** Use `ping` or the rippled `peers` API to identify consistently low-latency peers
4. **Monitor dashboard:** Track which peers consistently appear in high-latency samples

---

## Improvement Plan

### Phase 1: Alert Tuning - COMPLETED (Dec 24, 2025)

#### Change Summary

The peer latency alert was updated to correlate latency with disconnect rate, reducing false positives while detecting actual network issues.

#### Before (Latency Only)

```yaml
title: Peer Latency Degradation
condition: C
data:
  - refId: A
    expr: xrpl_peer_latency_p90_realtime  # From state-exporter
  - refId: C
    expression: A > 500                    # Threshold only
for: 2m
description: P90 peer latency is {{ $values.A.Value }}ms, above 500ms threshold
```

**Problem:** Alert fired 10 times in 7 days due to geographic outliers and peer reconnections, but validations were unaffected (0-2 missed). This created alert fatigue.

#### After (Latency + Disconnect Correlation)

```yaml
title: Peer Latency with Disconnect Correlation
condition: E
data:
  - refId: A
    expr: xrpl_peer_latency_p90_realtime           # Latency from state-exporter
  - refId: B
    expr: increase(xrpl_peer_disconnects_total[5m]) # Disconnects from VictoriaMetrics
  - refId: C
    expression: A > 500                             # Latency threshold
  - refId: D
    expression: B > 2                               # Disconnect threshold
  - refId: E
    expression: $C * $D                             # AND logic (both must be true)
for: 2m
description: P90 peer latency is {{ $values.A.Value }}ms AND {{ $values.B.Value }} peers disconnected in 5m
```

**Improvement:** Alert only fires when BOTH conditions are true:
- P90 latency > 500ms
- More than 2 peers disconnected in last 5 minutes

#### Why This Is Better

| Scenario | Latency | Disconnects | Old Alert | New Alert |
|----------|---------|-------------|-----------|-----------|
| Geographic outliers | High | Low | 🔴 Fires | 🟢 Silent |
| Peer reconnecting | High | Low | 🔴 Fires | 🟢 Silent |
| **Network issue** | High | **High** | 🔴 Fires | 🔴 **Fires** |
| **ISP problem** | High | **High** | 🔴 Fires | 🔴 **Fires** |

#### Options Considered and Rejected

| Option | Why Rejected |
|--------|--------------|
| Raise threshold to 1000ms | Hides latency rather than solving it |
| Use P50 (median) | Facade - ignores slowest peers entirely |
| Peer count correlation | Peer count can stay stable during churn (5 leave, 5 join = still 20) |

**Chosen:** Disconnect rate correlation - directly measures network instability events.

### Phase 2: Validator Peer Tuning (Short-term)

| Action | Priority | Rationale |
|--------|----------|-----------|
| Identify high-latency peers | High | Query `peers` API during spike to find culprits |
| Curate `[ips_fixed]` list | High | Configure known low-latency regional peers |
| Enable `[peer_private]` | Medium | Prevent random high-latency peers from connecting |
| Set up peer reservations | Medium | Ensure slots for critical UNL validators |

### Phase 3: Enhanced Monitoring (Medium-term)

| Action | Priority | Rationale |
|--------|----------|-----------|
| Track per-peer latency | High | Identify specific problem peers over time |
| Correlate with geographic data | Medium | Map peer IPs to regions |
| Create peer health dashboard | Medium | Visualize peer latency distribution |

### Phase 4: Feature Request (Long-term)

Consider submitting a rippled feature request for:
- Peer scoring based on latency percentiles
- Configurable latency threshold for peer retention
- Geographic preference via latency or explicit region config

---

## Appendix

### A. Detailed State Transitions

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

### B. Data Sources

| Source | Query/Location |
|--------|----------------|
| VictoriaMetrics | `xrpl_peer_latency_p90_ms` |
| State-exporter | `xrpl_peer_latency_p90_realtime` |
| Alert rules | `config/grafana/provisioning/alerting/alert-rules.yaml` |

### C. Analysis Commands

```bash
# Query 7-day latency data
curl -s "http://localhost:8429/api/v1/query_range?query=xrpl_peer_latency_p90_ms&start=$(date -d '7 days ago' +%s)&end=$(date +%s)&step=5m"

# Get alert state history
curl -s -u admin:admin2 "http://localhost:3003/api/v1/rules/history?ruleUID=cf3s82tit1zpca&from=$(date -d '7 days ago' +%s)&to=$(date +%s)"

# Get current peers with latency (requires admin API)
curl -s -X POST http://localhost:5005 -H "Content-Type: application/json" -d '{"method":"peers","params":[{}]}'
```

### D. References

- [Peer Protocol - XRPL.org](https://xrpl.org/docs/concepts/networks-and-servers/peer-protocol)
- [Use a Peer Reservation](https://xrpl.org/docs/infrastructure/configuration/peering/use-a-peer-reservation)
- [Set Maximum Number of Peers](https://xrpl.org/docs/infrastructure/configuration/peering/set-max-number-of-peers)
- [Bandwidth Management Feature Request - GitHub #3061](https://github.com/XRPLF/rippled/issues/3061)
- [rippled Overlay README](https://github.com/XRPLF/rippled/blob/develop/src/ripple/overlay/README.md)
