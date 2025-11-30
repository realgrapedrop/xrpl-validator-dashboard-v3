# Updating XRPL Monitor

This guide explains how to safely update your XRPL Monitor installation to the latest version.

## Quick Update (Recommended)

The easiest way to update is using the built-in update command:

```bash
cd /path/to/xrpl-validator-dashboard-v3
./manage.sh update
```

This command will:
1. Check for local changes and warn you
2. Pull the latest code from GitHub
3. Regenerate configuration files using your custom ports (from `.env`)
4. Rebuild containers that have code changes
5. Restart all services
6. Verify everything is healthy

## What Gets Updated

| Component | Update Method | Your Customizations |
|-----------|--------------|---------------------|
| Python code (collector, exporters) | Container rebuild | N/A |
| Dashboard JSON | File update + Grafana restart | Preserved in Grafana volume |
| Alert rules | File update + Grafana restart | Preserved in Grafana volume |
| docker-compose.yml | File update | Ports read from `.env` |
| scrape.yml | Regenerated from template | Ports read from `.env` |

## Your Customizations Are Safe

The update process preserves your customizations:

- **Ports**: Stored in `.env` (gitignored), applied during update
- **Grafana dashboards**: Stored in Docker volume, not affected by file updates
- **Alert rules**: Stored in Docker volume
- **Metrics data**: Stored in VictoriaMetrics volume
- **Grafana settings**: Stored in Grafana volume (including password changes)

## Manual Update Steps

If you prefer manual control, here's what `./manage.sh update` does:

```bash
# 1. Pull latest code
git pull origin main

# 2. Load your environment variables
source .env

# 3. Set defaults for any unset variables
export NODE_EXPORTER_PORT=${NODE_EXPORTER_PORT:-9100}
export UPTIME_EXPORTER_PORT=${UPTIME_EXPORTER_PORT:-9101}
export STATE_EXPORTER_PORT=${STATE_EXPORTER_PORT:-9102}
export VICTORIA_METRICS_PORT=${VICTORIA_METRICS_PORT:-8428}
export GRAFANA_PORT=${GRAFANA_PORT:-3000}
export COLLECTOR_PORT=${COLLECTOR_PORT:-8090}
export VMAGENT_PORT=${VMAGENT_PORT:-8427}

# 4. Regenerate scrape.yml from template
envsubst < config/vmagent/scrape.yml.template > config/vmagent/scrape.yml

# 5. Rebuild containers with code changes
docker compose build collector state-exporter uptime-exporter

# 6. Restart all services
docker compose up -d --force-recreate

# 7. Verify health
./manage.sh status
```

## Customizing Ports

If you need to change default ports (e.g., port 3000 conflicts with another service):

1. Edit `.env` and uncomment/set the port variables:
   ```bash
   # Example: Change Grafana to port 3003
   GRAFANA_PORT=3003
   ```

2. Run the update to apply changes:
   ```bash
   ./manage.sh update
   ```

Available port variables:
- `GRAFANA_PORT` (default: 3000)
- `VICTORIA_METRICS_PORT` (default: 8428)
- `COLLECTOR_PORT` (default: 8090)
- `VMAGENT_PORT` (default: 8427)
- `NODE_EXPORTER_PORT` (default: 9100)
- `UPTIME_EXPORTER_PORT` (default: 9101)
- `STATE_EXPORTER_PORT` (default: 9102)

## Troubleshooting Updates

### Update fails with merge conflicts

If `git pull` fails due to local changes:

```bash
# Option 1: Stash your changes
git stash
./manage.sh update
git stash pop  # Reapply your changes

# Option 2: Reset to upstream (CAUTION: loses local changes)
git fetch origin
git reset --hard origin/main
./manage.sh update
```

### Services unhealthy after update

```bash
# Check logs for the unhealthy service
./manage.sh logs collector
./manage.sh logs grafana

# Force rebuild of a specific service
./manage.sh rebuild collector
```

### Dashboard shows "No Data" after update

1. Check if VictoriaMetrics is receiving data:
   ```bash
   curl -s "http://localhost:8428/api/v1/query?query=up" | jq '.data.result'
   ```

2. Check datasource connection in Grafana:
   - Go to Settings → Data Sources → VictoriaMetrics → Test

3. Verify collector is running:
   ```bash
   docker logs xrpl-monitor-collector --tail 20
   ```

### Rollback to previous version

If an update causes issues:

```bash
# List available stable tags
git tag -l | grep stable

# Restore to a specific version
git checkout v3.0-stable-20251130 -- .

# Restart services
docker compose up -d --force-recreate
```

## Checking for Updates

See what's new before updating:

```bash
# Fetch latest without merging
git fetch origin

# See commits since your version
git log HEAD..origin/main --oneline

# See file changes
git diff HEAD..origin/main --stat
```

## Version History

Check the [CHANGELOG](./CHANGELOG.md) for release notes and breaking changes.

---

**Need help?** Open an issue on [GitHub](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues)
