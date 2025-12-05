# Updating XRPL Monitor

This guide covers daily operations, updating the XRPL Monitor code, and upgrading system components.

---

## Table of Contents

- [Daily Operations](#daily-operations)
- [Updating XRPL Monitor Code](#updating-xrpl-monitor-code)
- [Upgrading System Components](#upgrading-system-components)
- [Customizing Ports](#customizing-ports)
- [Troubleshooting](#troubleshooting)
- [Rollback](#rollback)

---

## Daily Operations

### Check Status

```bash
./manage.sh status
```

### View Logs

```bash
docker compose logs -f              # All services
docker compose logs -f collector    # Collector only
docker compose logs --tail=100 grafana  # Last 100 lines
```

### Start / Stop / Restart

```bash
docker compose stop                 # Stop all
docker compose start                # Start all
docker compose restart              # Restart all
docker compose restart grafana      # Restart specific service
```

### Quick Health Check

```bash
# Verify metrics are flowing
curl -s "http://localhost:8428/api/v1/query?query=up" | jq '.data.result | length'
```

---

## Updating XRPL Monitor Code

### Quick Update (Recommended)

```bash
cd /path/to/xrpl-validator-dashboard-v3

# Step 1: Pull latest code
git pull

# Step 2: Run management console
./manage.sh

# Step 3: Select option 10 "Update Dashboard (after git pull)"
```

The update will:
1. Regenerate config files using your `.env` port settings
2. Rebuild containers with code changes
3. Restart all services
4. Verify health

### What Gets Updated

| Component | Update Method | Your Customizations |
|-----------|--------------|---------------------|
| Python code | Container rebuild | N/A |
| Dashboard JSON | File update + restart | Preserved in volume |
| Alert rules | File update + restart | Preserved in volume |
| scrape.yml | Regenerated from template | Ports from `.env` |
| datasource.yml | Regenerated from template | Ports from `.env` |

**Your customizations are safe:**
- Ports stored in `.env` (gitignored)
- Grafana dashboards stored in Docker volume
- Metrics data stored in VictoriaMetrics volume
- Password changes preserved

### Manual Update Steps

If you prefer manual control:

```bash
git pull origin main
source .env

# Export variables for envsubst
export NODE_EXPORTER_PORT=${NODE_EXPORTER_PORT:-9100}
export STATE_EXPORTER_PORT=${STATE_EXPORTER_PORT:-9102}
export VICTORIA_METRICS_PORT=${VICTORIA_METRICS_PORT:-8428}
export GRAFANA_PORT=${GRAFANA_PORT:-3000}

# Regenerate configs
envsubst < config/vmagent/scrape.yml.template > config/vmagent/scrape.yml
envsubst < config/grafana/provisioning/datasources/datasource.yml.template > config/grafana/provisioning/datasources/datasource.yml

# Rebuild and restart
docker compose build collector state-exporter uptime-exporter
docker compose up -d --force-recreate
./manage.sh status
```

### Checking for Updates

```bash
git fetch origin
git log HEAD..origin/main --oneline   # See new commits
git diff HEAD..origin/main --stat     # See changed files
```

---

## Upgrading System Components

XRPL Monitor uses these tested component versions:

| Component | Tested Version | Purpose |
|-----------|---------------|---------|
| Grafana | v12.1.1 | Dashboard platform |
| VictoriaMetrics | v1.129.1 | Time-series database |
| vmagent | v1.129.1 | Metrics agent |
| Node Exporter | v1.10.2 | System metrics |

### Pull Latest Images

The default setup uses `:latest` tags for automatic updates:

```bash
docker compose pull
docker compose up -d

# Verify versions
docker exec xrpl-monitor-grafana grafana-cli --version
curl -s http://localhost:8428/metrics | grep 'vm_app_version'
```

### Pin Specific Versions

For production stability, pin versions in `docker-compose.yml`:

```yaml
services:
  victoria-metrics:
    image: victoriametrics/victoria-metrics:v1.129.1

  grafana:
    image: grafana/grafana:12.1.1

  vmagent:
    image: victoriametrics/vmagent:v1.129.1

  node-exporter:
    image: prom/node-exporter:v1.10.2
```

Then restart:
```bash
docker compose down && docker compose up -d
```

### Compatibility Notes

- **Grafana v10-12**: Compatible with v3.0
- **VictoriaMetrics v1.100+**: Generally compatible
- **Node Exporter v1.6+**: Compatible

Check component changelogs before major upgrades.

---

## Customizing Ports

Edit `.env` to change ports:

```bash
GRAFANA_PORT=3003
NODE_EXPORTER_PORT=9104
STATE_EXPORTER_PORT=9103
VICTORIA_METRICS_PORT=8428
```

Apply changes:
```bash
./manage.sh   # Select option 10
```

---

## Troubleshooting

### Merge conflicts on git pull

```bash
# Option 1: Stash changes
git stash
git pull
./manage.sh   # Select option 10
git stash pop

# Option 2: Reset to upstream
git fetch origin
git reset --hard origin/main
./manage.sh   # Select option 10
```

### Services unhealthy after update

```bash
docker compose logs -f collector
docker compose logs -f grafana
./manage.sh rebuild collector
```

### Dashboard shows "No Data"

1. Check VictoriaMetrics: `curl http://localhost:8428/api/v1/query?query=up`
2. Check datasource: Grafana → Settings → Data Sources → Test
3. Check scrape.yml has correct ports: `cat config/vmagent/scrape.yml`
4. Restart collector: `docker compose restart collector`

---

## Rollback

### Rollback Code Changes

```bash
# List stable tags
git tag -l | grep stable

# Restore to a tag
git checkout v3.0-stable-20251130 -- .
./manage.sh   # Select option 10
```

### Rollback Component Versions

Edit `docker-compose.yml` to use previous image versions, then:

```bash
docker compose down
docker compose up -d
```

---

## Version History

See [RELEASE_NOTES.md](RELEASE_NOTES.md) for release notes and breaking changes.

---

**Need help?** [GitHub Issues](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues)
