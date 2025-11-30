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

# Webhook Testing Procedure

This section describes how to test webhook notifications for integrating alerts with external systems (Slack, PagerDuty, custom endpoints, etc.).

## Why Test Webhooks?

- Verify payload format before integrating with production systems
- Understand what data Grafana sends in alert notifications
- Test custom webhook endpoints without affecting production
- Document payload structure for integration development

## Prerequisites

- Grafana admin access
- Internet access from OCI Compute (for requestbin.com)
- Or a local webhook receiver for air-gapped testing

## Method 1: Using RequestBin (Recommended for Testing)

RequestBin provides a free, temporary URL that captures and displays HTTP requests.

### Step 1: Create a RequestBin Endpoint

1. Go to https://requestbin.com (or https://webhook.site as alternative)
2. Click "Create a RequestBin" or similar
3. Copy the unique URL provided (e.g., `https://xxx.requestbin.com/xxx`)
4. Keep the browser tab open to see incoming requests

### Step 2: Add Webhook Contact Point in Grafana

**Via UI:**
1. Open Grafana: http://64.181.206.190:3000
2. Navigate to: Alerting → Contact points
3. Click "Add contact point"
4. Configure:
   - Name: `webhook-test`
   - Type: `Webhook`
   - URL: paste your RequestBin URL
   - HTTP Method: `POST`
5. Click "Save contact point"

**Via API:**
```bash
curl -s -u admin:admin2 -X POST 'http://localhost:3000/api/v1/provisioning/contact-points' \
  -H 'Content-Type: application/json' \
  -d '{
    "name": "webhook-test",
    "type": "webhook",
    "settings": {
      "url": "YOUR_REQUESTBIN_URL",
      "httpMethod": "POST"
    }
  }'
```

### Step 3: Test the Webhook

**Option A: Send test notification via API**
```bash
curl -s -u admin:admin2 -X POST 'http://localhost:3000/api/alertmanager/grafana/config/api/v1/receivers/test' \
  -H 'Content-Type: application/json' \
  -d '{
    "receivers": [{
      "name": "webhook-test",
      "grafana_managed_receiver_configs": [{
        "name": "webhook-test",
        "type": "webhook",
        "settings": {
          "url": "YOUR_REQUESTBIN_URL",
          "httpMethod": "POST"
        }
      }]
    }],
    "alert": {
      "labels": {
        "alertname": "TestWebhook",
        "severity": "warning"
      },
      "annotations": {
        "summary": "Test webhook notification",
        "description": "This is a test alert to verify webhook integration"
      }
    }
  }'
```

**Option B: Trigger a real alert**
1. Temporarily add `webhook-test` to notification policy
2. Stop rippled to trigger alerts
3. Check RequestBin for the payload
4. Restore notification policy

### Step 4: Examine the Payload

Check RequestBin to see the JSON payload. Example Grafana webhook payload:

```json
{
  "receiver": "webhook-test",
  "status": "firing",
  "alerts": [
    {
      "status": "firing",
      "labels": {
        "alertname": "Validator State Unhealthy",
        "grafana_folder": "XRPL Validator Alerts",
        "severity": "critical"
      },
      "annotations": {
        "summary": "Validator is not in proposing or full state",
        "description": "Current state: disconnected"
      },
      "startsAt": "2025-11-30T19:00:00.000Z",
      "endsAt": "0001-01-01T00:00:00Z",
      "generatorURL": "http://localhost:3000/alerting/...",
      "fingerprint": "abc123...",
      "silenceURL": "http://localhost:3000/alerting/silence/new?...",
      "dashboardURL": "",
      "panelURL": "",
      "values": {},
      "valueString": "[ var='A' value=0 ]"
    }
  ],
  "groupLabels": {
    "alertname": "Validator State Unhealthy"
  },
  "commonLabels": {
    "alertname": "Validator State Unhealthy",
    "severity": "critical"
  },
  "commonAnnotations": {
    "summary": "Validator is not in proposing or full state"
  },
  "externalURL": "http://localhost:3000/",
  "version": "1",
  "groupKey": "{}:{alertname=\"Validator State Unhealthy\"}",
  "truncatedAlerts": 0,
  "orgId": 1,
  "title": "[FIRING:1] Validator State Unhealthy",
  "state": "alerting",
  "message": "**Firing**\n\nValue: ...\nLabels:\n - alertname = Validator State Unhealthy\n..."
}
```

### Step 5: Clean Up

After testing, remove the test contact point:

**Via UI:**
1. Grafana → Alerting → Contact points
2. Find `webhook-test`
3. Click delete (trash icon)

**Via API:**
```bash
curl -s -u admin:admin2 -X DELETE 'http://localhost:3000/api/v1/provisioning/contact-points/webhook-test'
```

## Method 2: Local Webhook Receiver

For air-gapped environments or debugging, run a local webhook receiver.

### Using Python

```python
#!/usr/bin/env python3
"""Simple webhook receiver for testing Grafana alerts."""
from http.server import HTTPServer, BaseHTTPRequestHandler
import json

class WebhookHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        content_length = int(self.headers['Content-Length'])
        body = self.rfile.read(content_length)

        print("\n" + "="*60)
        print("WEBHOOK RECEIVED")
        print("="*60)
        print(f"Path: {self.path}")
        print(f"Headers: {dict(self.headers)}")
        print(f"Body:\n{json.dumps(json.loads(body), indent=2)}")
        print("="*60 + "\n")

        self.send_response(200)
        self.end_headers()
        self.wfile.write(b'OK')

if __name__ == '__main__':
    server = HTTPServer(('0.0.0.0', 9999), WebhookHandler)
    print("Webhook receiver listening on http://0.0.0.0:9999")
    server.serve_forever()
```

Save as `webhook_receiver.py` and run:
```bash
python3 webhook_receiver.py
```

Then configure Grafana webhook URL as: `http://localhost:9999/webhook`

### Using netcat (Quick & Dirty)

```bash
# Listen and print raw request (one-shot)
nc -l -p 9999

# Or loop to receive multiple
while true; do nc -l -p 9999; done
```

## Method 3: Testing with curl (Simulate Grafana)

Test your webhook endpoint by simulating what Grafana sends:

```bash
curl -X POST "YOUR_WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d '{
    "receiver": "webhook-test",
    "status": "firing",
    "alerts": [{
      "status": "firing",
      "labels": {
        "alertname": "Test Alert",
        "severity": "critical"
      },
      "annotations": {
        "summary": "Test alert summary",
        "description": "Test alert description"
      },
      "startsAt": "2025-11-30T12:00:00.000Z"
    }],
    "title": "[FIRING:1] Test Alert",
    "state": "alerting"
  }'
```

## Webhook Payload Reference

### Key Fields

| Field | Description |
|-------|-------------|
| `status` | `firing` or `resolved` |
| `alerts` | Array of alert objects |
| `alerts[].labels` | Alert labels (alertname, severity, etc.) |
| `alerts[].annotations` | Alert annotations (summary, description) |
| `alerts[].startsAt` | When alert started firing (ISO 8601) |
| `alerts[].endsAt` | When alert resolved (ISO 8601), or `0001-01-01...` if still firing |
| `title` | Human-readable title like `[FIRING:1] Alert Name` |
| `state` | `alerting` or `ok` |
| `commonLabels` | Labels common to all alerts in this notification |
| `groupLabels` | Labels used for grouping |

### Customizing Webhook Payload

Grafana supports custom webhook templates. Configure in contact point settings:
- Title template
- Message template
- Custom HTTP headers
- Basic auth credentials

## Integration Examples

### Slack Incoming Webhook

```bash
# Grafana can send directly to Slack, but you can also use webhook type
# Slack expects a specific format:
curl -X POST "https://hooks.slack.com/services/XXX/YYY/ZZZ" \
  -H "Content-Type: application/json" \
  -d '{"text": "Alert: Validator State Unhealthy is FIRING"}'
```

### PagerDuty

Use Grafana's built-in PagerDuty contact point type, or webhook with:
- URL: `https://events.pagerduty.com/v2/enqueue`
- Custom payload transformation needed

### Custom API

For custom integrations, create a middleware service that:
1. Receives Grafana webhook
2. Transforms payload to target format
3. Forwards to destination API

## Webhook Test Results Log

| Date | Endpoint Type | Firing Received | Resolved Received | Payload Documented | Notes |
|------|---------------|-----------------|-------------------|-------------------|-------|
| | | | | | |

---

**Last Updated:** 2025-11-30
