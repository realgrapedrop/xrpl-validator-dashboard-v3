# Email Alerts Setup Guide (Grafana 12)

**Step-by-step guide for configuring and testing email notifications in XRPL Monitor**

---

## Table of Contents

- [Overview](#overview)
- [Prerequisites](#prerequisites)
- [Step 1: Get SMTP Credentials](#step-1-get-smtp-credentials)
- [Step 2: Configure SMTP in docker-compose.yml](#step-2-configure-smtp-in-docker-composeyml)
- [Step 3: Restart Grafana](#step-3-restart-grafana)
- [Step 4: Verify SMTP Configuration in Grafana](#step-4-verify-smtp-configuration-in-grafana)
- [Step 5: Configure Email Contact Point](#step-5-configure-email-contact-point)
- [Step 6: Test Email Delivery](#step-6-test-email-delivery)
- [Step 7: Verify Alert Rules Are Active](#step-7-verify-alert-rules-are-active)
- [Step 8: Force an Alert to Test End-to-End](#step-8-force-an-alert-to-test-end-to-end)
- [Troubleshooting](#troubleshooting)
- [Verification Checklist](#verification-checklist)

---

## Overview

This guide walks through the complete process of setting up email alerts in Grafana 12. By the end, you'll have:

- SMTP configured in Grafana
- Email contact point set up
- Verified test email delivery
- Confirmed alerts trigger email notifications

**Time required:** 15-30 minutes

---

## Prerequisites

Before starting, ensure you have:

- [ ] XRPL Monitor stack running (`docker compose ps` shows all containers healthy)
- [ ] Access to an email account with SMTP capabilities
- [ ] Grafana admin credentials (default: admin/admin)

---

## Step 1: Get SMTP Credentials

### Option A: Gmail (Recommended for Testing)

Gmail requires an "App Password" (not your regular password).

**1.1 Enable 2-Factor Authentication (if not already enabled):**

1. Go to https://myaccount.google.com/security
2. Under "Signing in to Google", click "2-Step Verification"
3. Follow the prompts to enable 2FA

**1.2 Create App Password:**

1. Go to https://myaccount.google.com/apppasswords
2. You may need to sign in again
3. At the bottom, click "Select app" → choose "Mail"
4. Click "Select device" → choose "Other (Custom name)"
5. Enter: `XRPL Monitor`
6. Click "Generate"
7. **Copy the 16-character password** (format: `xxxx xxxx xxxx xxxx`)
8. Click "Done"

**Gmail SMTP Settings:**
```
Host: smtp.gmail.com
Port: 587
Username: your-email@gmail.com
Password: xxxx xxxx xxxx xxxx (the 16-character app password)
From Address: your-email@gmail.com
```

### Option B: SendGrid (Free Tier - 100 emails/day)

1. Sign up at https://sendgrid.com
2. Go to Settings → API Keys → Create API Key
3. Name it: "XRPL Monitor"
4. Choose "Restricted Access" → enable "Mail Send: Full Access"
5. Click "Create & View"
6. **Copy the API key** (starts with `SG.`)

**SendGrid SMTP Settings:**
```
Host: smtp.sendgrid.net
Port: 587
Username: apikey (literally the word "apikey")
Password: SG.your-api-key-here
From Address: your-verified-email@domain.com
```

### Option C: Mailgun (Free Tier - 5,000 emails/month)

1. Sign up at https://mailgun.com
2. Add and verify your domain (or use sandbox for testing)
3. Go to Sending → Domain Settings → SMTP Credentials
4. Copy the SMTP credentials

**Mailgun SMTP Settings:**
```
Host: smtp.mailgun.org
Port: 587
Username: postmaster@your-domain.mailgun.org
Password: (from Mailgun dashboard)
From Address: postmaster@your-domain.mailgun.org
```

---

## Step 2: Configure SMTP in docker-compose.yml

**2.1 Open docker-compose.yml in your editor:**

```bash
cd ~/xrpl-validator-dashboard-v3
nano docker-compose.yml
```

**2.2 Find the Grafana service section:**

Look for:
```yaml
grafana:
    image: grafana/grafana:latest
    container_name: xrpl-monitor-grafana
```

**2.3 Add SMTP environment variables:**

Under the `environment:` section of the Grafana service, add:

```yaml
    environment:
      - GF_SECURITY_ADMIN_USER=admin
      - GF_SECURITY_ADMIN_PASSWORD=admin
      - GF_USERS_ALLOW_SIGN_UP=false
      - GF_DASHBOARDS_MIN_REFRESH_INTERVAL=1s
      - GF_INSTALL_PLUGINS=
      # SMTP Configuration for Email Alerts
      - GF_SMTP_ENABLED=true
      - GF_SMTP_HOST=smtp.gmail.com:587
      - GF_SMTP_USER=your-email@gmail.com
      - GF_SMTP_PASSWORD=xxxx xxxx xxxx xxxx
      - GF_SMTP_FROM_ADDRESS=your-email@gmail.com
      - GF_SMTP_FROM_NAME=XRPL Validator Monitor
```

**Important notes:**
- Replace `your-email@gmail.com` with your actual email
- Replace `xxxx xxxx xxxx xxxx` with your app password
- The port (587) is included in the HOST value
- Spaces in the app password are OK

**2.4 Save the file:**
- In nano: `Ctrl+O`, Enter, `Ctrl+X`
- In vim: `:wq`

**Example complete Grafana section:**

```yaml
  grafana:
    image: grafana/grafana:latest
    container_name: xrpl-monitor-grafana
    ports:
      - "3003:3000"
    volumes:
      - grafana_data:/var/lib/grafana
      - ./config/grafana/provisioning:/etc/grafana/provisioning:ro
    environment:
      - GF_SECURITY_ADMIN_USER=admin
      - GF_SECURITY_ADMIN_PASSWORD=admin
      - GF_USERS_ALLOW_SIGN_UP=false
      - GF_DASHBOARDS_MIN_REFRESH_INTERVAL=1s
      - GF_INSTALL_PLUGINS=
      # SMTP Configuration for Email Alerts
      - GF_SMTP_ENABLED=true
      - GF_SMTP_HOST=smtp.gmail.com:587
      - GF_SMTP_USER=your-email@gmail.com
      - GF_SMTP_PASSWORD=xxxx xxxx xxxx xxxx
      - GF_SMTP_FROM_ADDRESS=your-email@gmail.com
      - GF_SMTP_FROM_NAME=XRPL Validator Monitor
    restart: unless-stopped
    depends_on:
      - victoria-metrics
    networks:
      - xrpl-monitor-network
    cpus: "2.0"
    mem_limit: "1g"
```

---

## Step 3: Restart Grafana

**3.1 Restart the Grafana container to apply changes:**

```bash
docker compose restart grafana
```

**3.2 Wait for Grafana to fully start (about 10-15 seconds):**

```bash
docker compose logs grafana --tail 20
```

Look for:
```
HTTP Server Listen ...
```

**3.3 Verify Grafana is healthy:**

```bash
docker ps --filter "name=xrpl-monitor-grafana" --format "table {{.Names}}\t{{.Status}}"
```

Expected output:
```
NAMES                    STATUS
xrpl-monitor-grafana     Up X seconds (healthy)
```

---

## Step 4: Verify SMTP Configuration in Grafana

**4.1 Open Grafana in your browser:**

```
http://localhost:3003
```
(or your configured port)

**4.2 Log in:**
- Username: `admin`
- Password: `admin` (or your configured password)

**4.3 Navigate to Administration → Settings:**

1. Click the hamburger menu (☰) in the top left
2. Click "Administration" (gear icon at bottom of menu)
3. Click "Settings"
4. In the search box, type: `smtp`

**4.4 Verify SMTP settings are loaded:**

You should see:
```
smtp.enabled = true
smtp.host = smtp.gmail.com:587
smtp.user = your-email@gmail.com
smtp.from_address = your-email@gmail.com
smtp.from_name = XRPL Validator Monitor
```

**If SMTP settings don't appear:**
- Check docker-compose.yml syntax
- Restart Grafana again: `docker compose restart grafana`
- Check logs: `docker compose logs grafana | grep -i smtp`

---

## Step 5: Configure Email Contact Point

**5.1 Navigate to Alerting → Contact points:**

1. Click the hamburger menu (☰)
2. Click "Alerting" (bell icon)
3. Click "Contact points"

**5.2 Find or create email contact point:**

Look for "grafana-default-email" in the list.

**If it exists:**
1. Click on "grafana-default-email"
2. Click "Edit"
3. In the "Addresses" field, enter your email address
4. Click "Save contact point"

**If it doesn't exist:**
1. Click "Add contact point"
2. Name: `grafana-default-email`
3. Integration: Select "Email"
4. Addresses: Enter your email address
5. Click "Save contact point"

**5.3 Multiple email addresses (optional):**

To send to multiple recipients, separate with semicolons:
```
admin@example.com;ops@example.com;alerts@example.com
```

---

## Step 6: Test Email Delivery

This is the critical test to verify SMTP is working.

**6.1 Navigate to Contact points (if not already there):**

Alerting → Contact points

**6.2 Find your email contact point:**

Look for "grafana-default-email"

**6.3 Click the "Test" button:**

On the right side of the contact point row, click "Test"

**6.4 Confirm the test:**

A modal will appear. Click "Send test notification"

**6.5 Check your email:**

Within 1-2 minutes, you should receive an email:
- Subject: `[FIRING:1] (TestAlert Grafana)`
- From: `XRPL Validator Monitor <your-email@gmail.com>`
- Body: Contains "Someone is testing the alert notification within Grafana"

**6.6 Check spam/junk folder:**

If no email arrives, check your spam folder. Gmail sometimes flags automated emails.

**6.7 If test email arrives: SUCCESS! ✅**

Proceed to Step 7.

**6.8 If test email fails:**

Check Grafana logs for errors:
```bash
docker compose logs grafana | grep -i "smtp\|email\|error" | tail -20
```

Common errors:
- `535 Authentication failed` - Wrong password or app password not set up
- `534 Please log in via your web browser` - App password required (not regular password)
- `Connection refused` - Wrong host or port

See [Troubleshooting](#troubleshooting) section.

---

## Step 7: Verify Alert Rules Are Active

Now verify the pre-configured alert rules are active and will use your email contact point.

**7.1 Navigate to Alert rules:**

Alerting → Alert rules

**7.2 Verify rules exist:**

You should see 14 alert rules across 3 folders:

**Critical Monitoring (5 rules):**
| Alert Name | Severity |
|------------|----------|
| Validation Agreement Below 90% | Critical |
| Validator Not Proposing | Critical |
| Validator State Unhealthy | Critical |
| WebSocket Unhealthy | Critical |
| HTTP RPC Unhealthy | Critical |

**Network Monitoring (3 rules):**
| Alert Name | Severity |
|------------|----------|
| Peer Count Low | Warning |
| Peer Disconnections High | Warning |
| Network Connectivity Issues | Critical |

**Performance Monitoring (4 rules):**
| Alert Name | Severity |
|------------|----------|
| High IO Latency (Trending Up) | Warning |
| High Load Factor | Warning |
| Peer Latency Degradation | Warning |
| Memory Usage Critical | Critical |

**7.3 Check alert states:**

Each rule should show a state:
- 🟢 **Normal** - Condition not met (good!)
- 🟡 **Pending** - Condition met, waiting for duration
- 🔴 **Firing** - Alert is active

**7.4 Verify notification policy:**

1. Click "Notification policies" in the left sidebar
2. Verify the default policy routes to your email contact point

---

## Step 8: Force an Alert to Test End-to-End

To verify the complete alert → email flow, temporarily trigger an alert.

**WARNING:** Only do this in a test/dev environment or if you understand the implications.

**8.1 Option A: Lower a threshold temporarily (Recommended)**

Edit an alert rule to trigger immediately:

1. Alerting → Alert rules
2. Click on "Peer Count Low"
3. Click "Edit"
4. Find the expression: `xrpl_peers_connected < 10`
5. Change to: `xrpl_peers_connected < 999`
6. Change "For" duration to: `1m` (1 minute)
7. Click "Save rule and exit"
8. Wait 1-2 minutes
9. Check your email for the firing alert

**8.2 Revert the change immediately:**

1. Edit the rule again
2. Change back to: `xrpl_peers_connected < 10`
3. Change "For" back to: `20m`
4. Click "Save rule and exit"

**8.3 Wait for resolution email:**

After reverting, you should receive a "Resolved" email within 1-2 minutes.

**8.4 Option B: Check if any alerts are already firing**

If your validator has any existing issues, alerts may already be firing:
1. Alerting → Alert rules
2. Look for any rules with 🔴 Firing state
3. Check your email for those alerts

---

## Troubleshooting

### Email Not Arriving

**Check Grafana logs:**
```bash
docker compose logs grafana | grep -i "smtp\|notification\|email" | tail -30
```

**Common log errors and solutions:**

| Error | Cause | Solution |
|-------|-------|----------|
| `535 Authentication failed` | Wrong credentials | Use app password, not regular password |
| `534 Please log in via web browser` | App password required | Generate app password in Gmail settings |
| `Connection refused` | Wrong host/port | Verify `smtp.gmail.com:587` |
| `x509: certificate signed by unknown authority` | TLS issue | Try adding `GF_SMTP_SKIP_VERIFY=true` |
| `dial tcp: lookup smtp.gmail.com: no such host` | DNS issue | Check Docker network DNS |

### Gmail-Specific Issues

**"Less secure app access" is deprecated:**
- Google removed this option in 2022
- You MUST use app passwords now
- 2FA must be enabled to create app passwords

**App password not working:**
1. Make sure 2FA is enabled on your Google account
2. Go to https://myaccount.google.com/apppasswords
3. Generate a NEW app password
4. Use the new password (spaces are OK)
5. Restart Grafana

### Test Button Shows Error

**Error: "Failed to send test alert"**
```bash
# Check detailed error in logs
docker compose logs grafana --tail 50 | grep -i error
```

**Error: "context deadline exceeded"**
- SMTP server not reachable
- Firewall blocking port 587
- Try: `telnet smtp.gmail.com 587` from the host

### Verify SMTP Port is Open

```bash
# Test connectivity to Gmail SMTP
nc -zv smtp.gmail.com 587

# Expected output:
# Connection to smtp.gmail.com 587 port [tcp/submission] succeeded!
```

### Check Environment Variables Loaded

```bash
# Verify environment variables in running container
docker exec xrpl-monitor-grafana env | grep GF_SMTP
```

Expected output:
```
GF_SMTP_ENABLED=true
GF_SMTP_HOST=smtp.gmail.com:587
GF_SMTP_USER=your-email@gmail.com
GF_SMTP_PASSWORD=xxxx xxxx xxxx xxxx
GF_SMTP_FROM_ADDRESS=your-email@gmail.com
GF_SMTP_FROM_NAME=XRPL Validator Monitor
```

---

## Verification Checklist

Use this checklist to confirm email alerts are fully working:

### Setup Verification
- [ ] SMTP credentials obtained (Gmail app password or other provider)
- [ ] docker-compose.yml updated with SMTP settings
- [ ] Grafana restarted after configuration changes
- [ ] SMTP settings visible in Grafana Admin → Settings

### Contact Point Verification
- [ ] Email contact point exists in Alerting → Contact points
- [ ] Correct email address configured
- [ ] Test button sends email successfully
- [ ] Test email received in inbox (check spam folder)

### Alert Rules Verification
- [ ] 14 alert rules visible in Alerting → Alert rules
- [ ] Rules show Normal/Pending/Firing states (not "No data")
- [ ] Notification policy routes to email contact point

### End-to-End Verification
- [ ] Forced alert test (lowered threshold) triggered email
- [ ] Firing email received with alert details
- [ ] Resolved email received after reverting threshold
- [ ] Both emails contain correct alert name, status, and summary

---

## Security Notes

- **Never commit SMTP passwords to git** - Add docker-compose.yml to .gitignore or use environment variables
- **Use app passwords, not account passwords** - More secure and revocable
- **Gmail daily limit:** 500 emails/day for free accounts
- **Consider dedicated alerting email** - Separate from personal email

---

## Next Steps

After verifying email alerts work:

1. **Add additional recipients** - Update contact point with team emails
2. **Configure webhook alerts** - Discord, Slack, etc. for real-time notifications
3. **Tune alert thresholds** - Adjust for your specific environment
4. **Set up alert silences** - For planned maintenance windows

See [ALERTS.md](ALERTS.md) for complete alert configuration documentation.

---

**Last Updated:** November 2025
**Grafana Version:** 12.x
**XRPL Monitor Version:** 3.0
