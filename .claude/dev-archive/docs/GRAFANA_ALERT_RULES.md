# Grafana 12.1.1 - Alert Rules for XRPL Validator Monitoring

**Feature:** Leverage Grafana 12.1.1's redesigned Alert Rule list for validator monitoring

**Purpose:** Proactive alerting when validator health, performance, or network connectivity degrades

---

## Overview

Grafana 12.1.1 introduces a redesigned Alert Rule list with improved organization, filtering, and management capabilities. This document outlines the alert strategy for XRPL validator monitoring.

**Key improvements in Grafana 12.1.1:**
- Folder-based organization for grouping related alerts
- Enhanced search and filtering by name, state, labels
- Simplified alert creation workflow
- Label-based grouping and routing
- Better visualization of alert status

---

## Alert Organization Structure

### Folder Hierarchy

```
XRPL Validator Alerts
├── 1. Critical Alerts (P0)
│   ├── Validator Not Proposing
│   ├── Validation Agreement Below 90%
│   └── State Transitions (Stuck)
├── 2. Performance Alerts (P1)
│   ├── High IO Latency (Trending Up)
│   ├── High Load Factor
│   ├── Peer Latency Degradation
│   └── Memory Usage Critical
└── 3. Network Alerts (P2)
    ├── Peer Count Low
    ├── Peer Disconnections High
    └── Network Connectivity Issues
```

### Label System

All alerts will use consistent labels for filtering and routing:

| Label | Values | Purpose |
|-------|--------|---------|
| `severity` | `critical`, `warning`, `info` | Alert importance level |
| `component` | `validation`, `performance`, `network`, `system` | System component affected |
| `priority` | `p0`, `p1`, `p2`, `p3` | Operational priority |
| `environment` | `production`, `staging` | Deployment environment |
| `validator` | `{validator_name}` | Which validator (for multi-validator setups) |

---

## Alert Rules Specification

### 1. Critical Alerts (P0)

#### 1.1. Validator Not Proposing

**What it detects:** Validator state is not 6 (PROPOSING) for extended period

**Why it matters:** Your validator is not actively participating in consensus - immediate action required

**Query:**
```promql
xrpl_validator_state_value < 6
```

**Threshold:**
- State < 6 for more than 5 minutes
- Severity: Critical

**Labels:**
- `severity`: `critical`
- `component`: `validation`
- `priority`: `p0`

**Response Actions:**
1. Check rippled service status: `systemctl status rippled`
2. Check rippled logs for errors
3. Verify network connectivity to XRPL network
4. Check disk space and system resources

---

#### 1.2. Validation Agreement Below 90%

**What it detects:** Validator is agreeing with network less than 90% of the time (24h window)

**Why it matters:** Low agreement indicates your validator is out of sync with the network or experiencing issues

**Query:**
```promql
xrpl_validation_agreement_pct_24h < 90
```

**Threshold:**
- Agreement < 90% for more than 15 minutes
- Severity: Critical

**Labels:**
- `severity`: `critical`
- `component`: `validation`
- `priority`: `p0`

**Response Actions:**
1. Check if validator is stuck on old ledger
2. Verify network time synchronization (NTP)
3. Check for high IO latency or system resource issues
4. Review recent rippled configuration changes

---

#### 1.3. State Transitions (Stuck in Syncing)

**What it detects:** Validator stuck in syncing state (state < 6) for extended period

**Why it matters:** Validator unable to sync with network - not operational

**Query:**
```promql
xrpl_validator_state_value < 6
```

**Threshold:**
- State < 6 for more than 30 minutes
- Severity: Critical

**Labels:**
- `severity`: `critical`
- `component`: `validation`
- `priority`: `p0`

**Response Actions:**
1. Check network connectivity
2. Verify peers are connecting successfully
3. Check disk I/O performance
4. Review rippled logs for database issues

---

### 2. Performance Alerts (P1)

#### 2.1. High IO Latency (Trending Up)

**What it detects:** IO latency trending upward over 6-hour window

**Why it matters:** Degrading storage performance can lead to validator falling behind

**Query (uses trendline):**
```promql
# This requires using the Grafana UI to create a trendline-based alert
# We'll flag when the trendline slope is positive and value > 50ms
deriv(xrpl_io_latency_ms[1h]) > 0 and xrpl_io_latency_ms > 50
```

**Threshold:**
- Trendline shows increasing latency AND absolute value > 50ms
- Sustained for 30 minutes
- Severity: Warning

**Labels:**
- `severity`: `warning`
- `component`: `performance`
- `priority`: `p1`

**Response Actions:**
1. Check disk I/O metrics: `iostat -x 1`
2. Identify I/O intensive processes: `iotop`
3. Check NuDB database size and fragmentation
4. Consider database optimization or hardware upgrade

---

#### 2.2. High Load Factor

**What it detects:** Validator load factor consistently above 1000

**Why it matters:** High load indicates validator is struggling to keep up with network

**Query:**
```promql
xrpl_load_factor > 1000
```

**Threshold:**
- Load factor > 1000 for more than 15 minutes
- Severity: Warning

**Labels:**
- `severity`: `warning`
- `component`: `performance`
- `priority`: `p1`

**Response Actions:**
1. Check CPU usage
2. Review transaction volume
3. Check for resource-intensive background processes
4. Monitor memory usage

---

#### 2.3. Peer Latency Degradation

**What it detects:** Average peer latency increasing over time

**Query:**
```promql
avg(xrpl_peer_latency_ms) > 500
```

**Threshold:**
- Avg peer latency > 500ms for more than 20 minutes
- Severity: Warning

**Labels:**
- `severity`: `warning`
- `component`: `network`
- `priority`: `p1`

**Response Actions:**
1. Check network connectivity
2. Review peer list for geographically distant peers
3. Check for network congestion
4. Consider peer configuration adjustments

---

#### 2.4. Memory Usage Critical

**What it detects:** System memory usage above 90%

**Why it matters:** High memory usage can lead to OOM kills and service crashes

**Query:**
```promql
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 90
```

**Threshold:**
- Memory usage > 90% for more than 10 minutes
- Severity: Warning

**Labels:**
- `severity`: `warning`
- `component`: `system`
- `priority`: `p1`

**Response Actions:**
1. Check memory usage: `free -h`
2. Identify memory-intensive processes: `top` or `htop`
3. Check for memory leaks in rippled
4. Consider increasing system memory

---

### 3. Network Alerts (P2)

#### 3.1. Peer Count Low

**What it detects:** Connected peer count below healthy threshold

**Query:**
```promql
xrpl_peers_connected < 10
```

**Threshold:**
- Peer count < 10 for more than 20 minutes
- Severity: Info

**Labels:**
- `severity`: `info`
- `component`: `network`
- `priority`: `p2`

**Response Actions:**
1. Check network connectivity
2. Review rippled peer configuration
3. Check firewall rules
4. Verify rippled service is running

---

#### 3.2. Peer Disconnections High

**What it detects:** High rate of peer disconnections

**Query:**
```promql
rate(xrpl_peers_disconnected_total[5m]) > 0.1
```

**Threshold:**
- Disconnection rate > 0.1/sec for more than 15 minutes
- Severity: Info

**Labels:**
- `severity`: `info`
- `component`: `network`
- `priority`: `p2`

**Response Actions:**
1. Check network stability
2. Review firewall logs for connection issues
3. Check for DDoS or attack patterns
4. Verify rippled configuration

---

## Implementation Steps

### Option 1: Manual Creation (Recommended for Initial Setup)

**Why manual first:** Allows you to test thresholds and fine-tune before automating

**Steps:**

1. **Access Alerting UI**
   ```
   Navigate to: Grafana → Alerting → Alert rules
   ```

2. **Create Folder Structure**
   - Create folder: "1. Critical Alerts (P0)"
   - Create folder: "2. Performance Alerts (P1)"
   - Create folder: "3. Network Alerts (P2)"

3. **Create Alert Rules**
   - Click "New alert rule"
   - Select folder
   - Configure query and thresholds (see above)
   - Add labels
   - Set evaluation interval (1m for critical, 5m for others)
   - Save

4. **Test Each Alert**
   - Use Grafana's "Test" feature to verify alert logic
   - Adjust thresholds based on your validator's normal behavior

5. **Export Alert Rules**
   - Once satisfied, export to YAML for version control
   - Store in `config/grafana/provisioning/alerting/`

---

### Option 2: Provisioning via YAML (For Production)

**Advantages:** Version-controlled, reproducible, automated deployment

**Structure:**
```
config/grafana/provisioning/alerting/
├── alert-rules.yaml          # Alert rule definitions
└── contact-points.yaml       # Notification channels
```

**Note:** Alert provisioning in Grafana requires specific YAML format. See Grafana documentation for examples.

---

## Notification Setup

### Contact Points (Notification Channels)

Recommended notification channels:

1. **Email** (for all alerts)
   - Configure SMTP in Grafana
   - Set up distribution list

2. **Slack/Discord** (for critical alerts)
   - Create webhook URL
   - Configure channel-specific routing

3. **PagerDuty** (optional, for production 24/7 monitoring)
   - Integration token
   - Escalation policies

### Notification Policies

**Policy structure:**
```
Default Policy (Email)
├── Critical Alerts (P0) → Email + Slack + SMS
├── Performance Alerts (P1) → Email + Slack
└── Network Alerts (P2) → Email only
```

**Group by:** `priority`, `component`
**Group wait:** 30s
**Group interval:** 5m
**Repeat interval:** 4h

---

## Testing Plan

### 1. Simulate Alert Conditions

**Validator Not Proposing:**
```bash
# Temporarily stop rippled to trigger state change
sudo systemctl stop rippled
# Wait 5 minutes, alert should fire
# Restart: sudo systemctl start rippled
```

**High IO Latency:**
```bash
# Create artificial I/O load
stress --io 4 --timeout 600s
# Monitor alert firing
```

### 2. Verify Notifications

- Confirm alerts appear in Grafana UI
- Verify email notifications received
- Check Slack/Discord messages
- Test alert resolution notifications

### 3. Fine-Tune Thresholds

Based on your validator's normal operational metrics:
- Adjust thresholds to reduce false positives
- Ensure critical alerts fire before actual issues occur
- Balance sensitivity vs noise

---

## Maintenance

### Regular Review (Monthly)

1. Review alert firing frequency
2. Adjust thresholds based on operational experience
3. Add new alerts for discovered edge cases
4. Remove alerts that generate noise without value

### Alert Metrics to Track

- **Mean Time to Detect (MTTD):** How quickly alerts fire after issue starts
- **False Positive Rate:** Percentage of alerts that don't require action
- **Alert Coverage:** Percentage of actual incidents caught by alerts

---

## Phase 2 Completion Checklist

- [x] Create folder structure in Grafana UI
- [x] Create all Critical Alerts (P0)
- [ ] Test Critical Alerts
- [x] Create Performance Alerts (P1)
- [ ] Test Performance Alerts
- [x] Create Network Alerts (P2)
- [ ] Test Network Alerts
- [x] Configure notification channels (grafana-default-email → captain@grapedrop.xyz)
- [ ] Set up notification policies
- [ ] Test end-to-end alert → notification flow
- [ ] Document alert thresholds for your specific validator
- [ ] Export alert rules to YAML
- [ ] Update docker-compose.yml with alerting provisioning
- [ ] Document Phase 2 completion in RELEASE_NOTES.md

**Implementation Notes:**
- All 14 alert rules created via Grafana Provisioning API
- Folder structure: XRPL Monitor Alerts > {Critical, Performance, Network} Alerts
- Evaluation intervals: 1m (Critical), 5m (Performance), 5m (Network)
- Automation script saved: `/tmp/create_all_alerts.py`

---

## Next Steps (Phase 3+)

Future enhancements:
- **Grafana Advisor integration** - AI-powered alert recommendations
- **Composite alerts** - Multiple conditions triggering single alert
- **Silencing rules** - Suppress alerts during maintenance windows
- **Alert history analysis** - Track patterns over time
- **Custom alert annotations** - Add context to dashboards when alerts fire

---

**Document Version:** 1.0
**Created:** 2025-11-11
**Status:** Implementation guide ready
