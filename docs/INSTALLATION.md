# XRPL Monitor v3.0 - Installation Guide

## Quick Start

Run the automated installation script:

```bash
./install.sh
```

The installer will:
1. Check prerequisites (Docker, Docker Compose)
2. Prompt for your email address for alert notifications
3. Automatically configure Grafana alert notifications
4. Build and start all services
5. Provide access URLs and next steps

## What Gets Installed

### Services
- **VictoriaMetrics** (port 8428) - Time-series metrics database
- **Grafana** (port 3003) - Dashboards and alerting
- **Node Exporter** (port 9103) - System metrics collection
- **vmagent** - Metrics scraping and forwarding
- **Collector** - XRPL validator metrics collection

### Auto-Configured Components
All of the following are configured automatically during installation:

1. **VictoriaMetrics Datasource** - Connected to Grafana
2. **Main Dashboard** - XRPL validator monitoring dashboard
3. **10 Alert Rules** (automatically provisioned):
   - **Critical (P0) - 3 rules:**
     - Validator Not Proposing (5m)
     - Validation Agreement Below 90% (15m)
     - State Transitions - Stuck Syncing (30m)

   - **Performance (P1) - 4 rules:**
     - High IO Latency (Trending Up) (30m)
     - High Load Factor (15m)
     - Peer Latency Degradation (20m)
     - Memory Usage Critical (10m)

   - **Network (P2) - 3 rules:**
     - Peer Count Low (20m)
     - Peer Disconnections High (15m)
     - Network Connectivity Issues (10m)

4. **Email Notifications** - Configured with your email address

## Prerequisites

- Docker (20.10 or later)
- Docker Compose (v2.0 or later)
- User must be in `docker` group or have Docker permissions
- Ports 3003, 8428, 9103 available

## Configuration

### Before Installation

1. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env` and configure:
   ```env
   RIPPLED_WS_URL=ws://localhost:6006
   RIPPLED_HTTP_URL=http://localhost:5005
   VALIDATOR_PUBLIC_KEY=your_validator_public_key
   RIPPLED_DOCKER_CONTAINER=rippled  # if using Docker rippled
   RIPPLED_DATA_PATH=/var/lib/rippled  # path to rippled data
   ```

### Email Notifications

The install script will prompt for your email address. To enable actual email delivery, configure SMTP settings in `docker-compose.yml`:

```yaml
environment:
  - GF_SMTP_ENABLED=true
  - GF_SMTP_HOST=smtp.gmail.com:587
  - GF_SMTP_USER=your-email@gmail.com
  - GF_SMTP_PASSWORD=your-app-password
  - GF_SMTP_FROM_ADDRESS=your-email@gmail.com
```

**Note:** For Gmail, use an [App Password](https://support.google.com/accounts/answer/185833), not your regular password.

### Adding Slack/Discord Notifications

Edit `config/grafana/provisioning/alerting/contact-points.yaml` and uncomment the Slack or Discord sections. Add your webhook URL and restart Grafana:

```bash
docker compose restart grafana
```

## Post-Installation

### Access Grafana

1. Open http://localhost:3003
2. Login with:
   - Username: `admin`
   - Password: `admin`
3. Change password when prompted

### Verify Alerts

1. Navigate to **Alerting** > **Alert rules**
2. You should see 10 alert rules in 3 folders:
   - Critical Monitoring (3 rules)
   - Performance Monitoring (4 rules)
   - Network Monitoring (3 rules)

3. Navigate to **Alerting** > **Contact points**
4. Verify your email is configured in `grafana-default-email`

### Test Email Notifications

To test email delivery, you can manually trigger an alert or use Grafana's test notification feature:

1. Go to **Alerting** > **Contact points**
2. Click **Test** next to `grafana-default-email`
3. Check your inbox for the test email

## Management

### View Logs
```bash
docker compose logs -f
docker compose logs -f collector  # collector only
docker compose logs -f grafana    # grafana only
```

### Stop Services
```bash
docker compose stop
```

### Restart Services
```bash
docker compose restart
```

### Update Configuration
After modifying provisioning files:
```bash
docker compose restart grafana
```

### Complete Removal
```bash
docker compose down -v  # WARNING: Deletes all data
```

## Troubleshooting

### Grafana Not Starting
```bash
docker compose logs grafana
```
Check for provisioning errors in the logs.

### Alerts Not Firing
1. Verify datasource is connected: **Connections** > **Data sources** > **VictoriaMetrics**
2. Check metrics are being collected: http://localhost:8428/vmui
3. Verify alert queries in **Alerting** > **Alert rules**

### Email Not Delivering
1. Check SMTP configuration in `docker-compose.yml`
2. Verify SMTP credentials are correct
3. Check Grafana logs: `docker compose logs grafana | grep -i smtp`
4. Test with Gmail App Password (not regular password)

### Collector Not Collecting Metrics
1. Verify `.env` configuration
2. Check rippled is accessible: `curl http://localhost:5005`
3. Check collector logs: `docker compose logs collector`

## Directory Structure

```
xrpl-validator-dashboard-v3/
├── install.sh                          # Automated installation script
├── docker-compose.yml                  # Service definitions
├── .env                                # Configuration (create from .env.example)
├── config/
│   ├── grafana/
│   │   └── provisioning/
│   │       ├── datasources/            # VictoriaMetrics datasource
│   │       ├── dashboards/             # Dashboard configs and JSON
│   │       └── alerting/               # Alert rules and contact points
│   └── vmagent/                        # Metrics scraping config
├── src/                                # Collector application
└── logs/                               # Application logs
```

## Security Notes

1. **Change Grafana password** immediately after first login
2. **Restrict access** to port 3003 (Grafana) in production
3. **Use HTTPS** in production with a reverse proxy
4. **Secure SMTP credentials** - use environment variables, not hardcoded values
5. **Review alert thresholds** - adjust based on your validator's normal operating parameters

## Next Steps

After installation:
1. Monitor dashboard for 24-48 hours to establish baseline
2. Adjust alert thresholds if needed in `config/grafana/provisioning/alerting/alert-rules.yaml`
3. Add additional notification channels (Slack, Discord, PagerDuty)
4. Set up SMTP for email delivery
5. Configure notification policies for different severity levels

## Support

- Documentation: `config/grafana/provisioning/README.md`
- Grafana Docs: https://grafana.com/docs/grafana/latest/
- VictoriaMetrics Docs: https://docs.victoriametrics.com/
- XRPL Docs: https://xrpl.org/docs.html

## License

See LICENSE file for details.
