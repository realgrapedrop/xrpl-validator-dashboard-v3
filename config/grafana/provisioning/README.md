# Grafana Provisioning Configuration

This directory contains Grafana provisioning files that automatically configure Grafana on startup.

## Directory Structure

```
config/grafana/provisioning/
├── datasources/
│   └── victoriametrics.yaml      # VictoriaMetrics datasource configuration
├── dashboards/
│   ├── dashboards.yaml            # Dashboard provider configuration
│   └── xrpl-validator-main.json   # Main XRPL validator dashboard
└── alerting/
    ├── alert-rules.yaml           # All 10 alert rules (P0, P1, P2)
    └── contact-points.yaml        # Email notification configuration
```

## What Gets Provisioned

### 1. Data Sources
- **VictoriaMetrics** - Time-series database
  - URL: `http://victoriametrics:8428`
  - Default datasource for all queries

### 2. Dashboards
- **XRPL Validator Main Dashboard**
  - All metrics and visualizations
  - Trendlines for performance tracking
  - Real-time monitoring panels

### 3. Alert Rules

**Critical Alerts (P0) - 3 rules:**
- Validator Not Proposing (5m)
- Validation Agreement Below 90% (15m)
- State Transitions - Stuck Syncing (30m)

**Performance Alerts (P1) - 4 rules:**
- High IO Latency (Trending Up) (30m)
- High Load Factor (15m)
- Peer Latency Degradation (20m)
- Memory Usage Critical (10m)

**Network Alerts (P2) - 3 rules:**
- Peer Count Low (20m)
- Peer Disconnections High (15m)
- Network Connectivity Issues (10m)

### 4. Contact Points
- **grafana-default-email** - Email notifications to `captain@grapedrop.xyz`
- Examples for Slack/Discord (commented out)

## How It Works

When Grafana starts, it automatically:
1. Creates the VictoriaMetrics datasource
2. Imports the XRPL validator dashboard
3. Creates all 10 alert rules in their respective folders
4. Configures email notifications

## Modifying Configuration

### Changing Email Address

Edit `alerting/contact-points.yaml`:
```yaml
settings:
  addresses: your-email@example.com
```

### Adding Slack Notifications

1. Uncomment the Slack section in `contact-points.yaml`
2. Add your Slack webhook URL
3. Restart Grafana container

### Updating Alert Thresholds

Edit `alerting/alert-rules.yaml` and modify the threshold values in the alert conditions.

### Customizing Dashboards

1. Make changes in Grafana UI
2. Export the updated dashboard JSON
3. Replace `dashboards/xrpl-validator-main.json`
4. Restart Grafana to apply changes

## Docker Compose Integration

The provisioning directory is mounted in `docker-compose.yml`:

```yaml
grafana:
  volumes:
    - ./config/grafana/provisioning:/etc/grafana/provisioning
```

## Benefits of Provisioning

- **Zero-Touch Setup**: No manual configuration required
- **Version Controlled**: All config in Git
- **Reproducible**: Identical setup on every installation
- **Portable**: Easy to deploy across environments
- **Maintainable**: Update config files instead of clicking through UI

## References

- [Grafana Provisioning Docs](https://grafana.com/docs/grafana/latest/administration/provisioning/)
- [Alert Provisioning](https://grafana.com/docs/grafana/latest/alerting/set-up/provision-alerting-resources/)
- [Datasource Provisioning](https://grafana.com/docs/grafana/latest/administration/provisioning/#data-sources)
