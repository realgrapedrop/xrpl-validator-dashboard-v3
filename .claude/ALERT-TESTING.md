# Full Cycle Alert Testing Procedure

This document describes how to perform a complete alert testing cycle for the XRPL Validator Dashboard v3.

## Prerequisites

- Access to OCI Compute test environment (rippled can be stopped/started freely)
- Grafana access with admin credentials
- Email contact point configured and working

## Overview

The alert testing cycle validates that:
1. Alerts fire correctly when conditions are met
2. Email notifications are sent when alerts fire
3. Alerts resolve when conditions return to normal
4. "Resolved" email notifications are sent

## Test Environment

**OCI Compute (SAFE for testing):**
- Host: ubuntu@64.181.206.190
- Path: `/home/ubuntu/xrpl-validator-dashboard-v3/`
- rippled: Native installation (systemctl controlled)

**DO NOT test on Ubuntu local machine** - that has production rippled!

## Full Cycle Test Procedure

### Step 1: Verify Starting State

```bash
# Check rippled is running and healthy
sudo systemctl status rippled
curl -s -X POST -H 'Content-Type: application/json' -d '{"method":"server_info"}' http://localhost:5005 | jq -r '.result.info.server_state'

# Should show: proposing or full

# Check no alerts are firing
curl -s -u admin:admin2 'http://localhost:3000/api/alertmanager/grafana/api/v2/alerts' | jq -r '.[] | "\(.labels.alertname): \(.status.state)"'

# Should show no output or all "suppressed"
```

### Step 2: Stop rippled to Trigger Alerts

```bash
# Stop rippled
sudo systemctl stop rippled

# Verify it's stopped
sudo systemctl status rippled
```

### Step 3: Monitor Alert Firing

```bash
# Watch alerts transition to firing (check every 30s)
watch -n 30 'curl -s -u admin:admin2 "http://localhost:3000/api/alertmanager/grafana/api/v2/alerts" | jq -r ".[] | \"\(.labels.alertname): \(.status.state)\""'
```

**Expected alerts to fire:**
- `Validator State Unhealthy` - fires when state is not "proposing" or "full"
- `Validator Not Proposing` - fires when no validations for 5+ minutes
- `Validator CPU High` - may fire due to stale high CPU reading

**Timing:**
- `group_wait: 30s` - first notification after 30 seconds
- Check email inbox for firing notifications

### Step 4: Verify Firing Emails Received

Check your email for alerts with subject like:
- `[FIRING:1] Validator State Unhealthy`
- `[FIRING:1] Validator Not Proposing`

### Step 5: Start rippled to Resolve Alerts

```bash
# Start rippled
sudo systemctl start rippled

# Monitor state recovery
watch -n 5 'curl -s -X POST -H "Content-Type: application/json" -d "{\"method\":\"server_info\"}" http://localhost:5005 | jq -r ".result.info.server_state"'

# Wait for "proposing" state
```

### Step 6: Monitor Alert Resolution

```bash
# Watch alerts resolve
watch -n 30 'curl -s -u admin:admin2 "http://localhost:3000/api/alertmanager/grafana/api/v2/alerts" | jq -r ".[] | \"\(.labels.alertname): \(.status.state)\""'
```

Alerts should disappear or show "suppressed" as they resolve.

### Step 7: Verify Resolved Emails Received

Check your email for resolved notifications with subject like:
- `[RESOLVED] Validator State Unhealthy`
- `[RESOLVED] Validator Not Proposing`

## Alert Rules Reference

| Alert Name | Condition | For Duration | Severity |
|------------|-----------|--------------|----------|
| Validator State Unhealthy | state != proposing/full | 1m | critical |
| Validator Not Proposing | no validations 5m | 5m | critical |
| Validator CPU High | CPU > 90% | 5m | warning |
| Validator Memory High | Memory > 85% | 5m | warning |
| Validation Agreement Low | < 80% agreement | 10m | warning |
| Missed Validations High | > 5 missed/hour | 15m | warning |
| Peer Count Low | < 10 peers | 5m | warning |
| Ledger Lag High | > 10 ledgers behind | 2m | warning |
| Disk Space Low | < 15% free | 5m | warning |
| Disk Space Critical | < 5% free | 1m | critical |
| System Load High | load > 80% | 5m | warning |
| NuDB Size High | > 45GB | 5m | warning |
| Uptime Exporter Down | no scrape 2m | 2m | warning |
| State Exporter Down | no scrape 2m | 2m | warning |

## Notification Policy Settings

```yaml
receiver: xrpl-monitor-email
group_by: [grafana_folder, alertname]
group_wait: 30s       # Wait before first notification
group_interval: 5m    # Wait between notifications for same group
repeat_interval: 4h   # Don't repeat same alert for 4 hours
```

## Troubleshooting

### Alerts not firing
1. Check metrics are being collected:
   ```bash
   curl -s "http://localhost:8428/api/v1/query?query=xrpl_server_state" | jq '.data.result'
   ```
2. Verify alert rules are loaded in Grafana UI: Alerting → Alert rules

### Emails not sending
1. Test contact point manually:
   ```bash
   curl -s -u admin:admin2 -X POST 'http://localhost:3000/api/alertmanager/grafana/config/api/v1/receivers/test' \
     -H 'Content-Type: application/json' \
     -d '{"receivers":[{"name":"xrpl-monitor-email","grafana_managed_receiver_configs":[{"uid":"xrpl-email","name":"xrpl-monitor-email","type":"email","settings":{"addresses":"YOUR_EMAIL"}}]}],"alert":{"labels":{"alertname":"TestAlert"}}}'
   ```
2. Check Grafana logs for SMTP errors:
   ```bash
   docker logs xrpl-monitor-grafana 2>&1 | grep -i smtp
   ```

### Alerts stuck in "pending"
- Alerts need to exceed their "for" duration before firing
- Check the "For" value in alert rule configuration

### No resolved emails
- `disableResolveMessage` must be `false` in contact point config
- Check contact point settings in Grafana UI

## Test Results Log

Track your test results here:

| Date | Tester | Alerts Tested | Firing Email | Resolved Email | Notes |
|------|--------|---------------|--------------|----------------|-------|
| 2025-11-30 | - | All 14 rules | ✅ | ✅ | Initial full cycle test |

---

**Last Updated:** 2025-11-30
