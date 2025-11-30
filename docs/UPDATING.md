# Updating XRPL Monitor

This guide explains how to safely update your XRPL Monitor installation to the latest version.

## Quick Update (Recommended)

The update process is designed for technical users who want visibility into what's changing:

```bash
cd /path/to/xrpl-validator-dashboard-v3

# Step 1: Pull latest code (see what changed)
git pull

# Step 2: Run management console
./manage.sh

# Step 3: Select option 10 "Update Dashboard (after git pull)"
```

The update will:
1. Regenerate configuration files using your custom ports (from `.env`)
2. Regenerate datasource configuration for Grafana
3. Rebuild containers that have code changes
4. Restart all services
5. Verify everything is healthy

## What Gets Updated

| Component | Update Method | Your Customizations |
|-----------|--------------|---------------------|
| Python code (collector, exporters) | Container rebuild | N/A |
| Dashboard JSON | File update + Grafana restart | Preserved in Grafana volume |
| Alert rules | File update + Grafana restart | Preserved in Grafana volume |
| docker-compose.yml | File update | Ports read from `.env` |
| scrape.yml | Regenerated from template | Ports read from `.env` |
| datasource.yml | Regenerated from template | Ports read from `.env` |

## Your Customizations Are Safe

The update process preserves your customizations:

- **Ports**: Stored in `.env` (gitignored), applied during update
- **Grafana dashboards**: Stored in Docker volume, not affected by file updates
- **Alert rules**: Stored in Docker volume
- **Metrics data**: Stored in VictoriaMetrics volume
- **Grafana settings**: Stored in Grafana volume (including password changes)

## Template-Based Configuration

XRPL Monitor uses templates for configuration files that contain port numbers:

| Template | Generated File | Purpose |
|----------|----------------|---------|
| `config/vmagent/scrape.yml.template` | `config/vmagent/scrape.yml` | vmagent scrape targets |
| `config/grafana/provisioning/datasources/datasource.yml.template` | `datasource.yml` | Grafana datasources |

**Generated files are in `.gitignore`** - this means `git pull` will never conflict with your local port settings.

## Manual Update Steps

If you prefer manual control, here's what the update process does:

```bash
# 1. Pull latest code
git pull origin main

# 2. Load your environment variables
source .env

# 3. Export variables for envsubst (required!)
export NODE_EXPORTER_PORT=${NODE_EXPORTER_PORT:-9100}
export UPTIME_EXPORTER_PORT=${UPTIME_EXPORTER_PORT:-9101}
export STATE_EXPORTER_PORT=${STATE_EXPORTER_PORT:-9102}
export VICTORIA_METRICS_PORT=${VICTORIA_METRICS_PORT:-8428}
export GRAFANA_PORT=${GRAFANA_PORT:-3000}
export COLLECTOR_PORT=${COLLECTOR_PORT:-8090}
export VMAGENT_PORT=${VMAGENT_PORT:-8427}

# 4. Regenerate config files from templates
envsubst < config/vmagent/scrape.yml.template > config/vmagent/scrape.yml
envsubst < config/grafana/provisioning/datasources/datasource.yml.template > config/grafana/provisioning/datasources/datasource.yml

# 5. Rebuild containers with code changes
docker compose build collector state-exporter uptime-exporter

# 6. Restart all services
docker compose up -d --force-recreate

# 7. Verify health
./manage.sh status
```

## Customizing Ports

If you need to change default ports (e.g., port 3000 conflicts with another service):

1. Edit `.env` and set the port variables:
   ```bash
   # Example: Change Grafana to port 3003
   GRAFANA_PORT=3003

   # Example: Change exporters to avoid conflicts
   NODE_EXPORTER_PORT=9104
   UPTIME_EXPORTER_PORT=9102
   STATE_EXPORTER_PORT=9103
   ```

2. Run the update to apply changes:
   ```bash
   ./manage.sh   # Select option 10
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
git pull
./manage.sh   # Select option 10
git stash pop  # Reapply your changes

# Option 2: Reset to upstream (CAUTION: loses local changes)
git fetch origin
git reset --hard origin/main
./manage.sh   # Select option 10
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

4. Check if scrape.yml has correct ports:
   ```bash
   cat config/vmagent/scrape.yml
   # Ports should match your .env settings, not be empty
   ```

### Rollback to previous version

If an update causes issues:

```bash
# List available stable tags
git tag -l | grep stable

# Restore to a specific version
git checkout v3.0-stable-20251130 -- .

# Regenerate configs and restart
./manage.sh   # Select option 10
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

Check the [RELEASE_NOTES](./RELEASE_NOTES.md) for release notes and breaking changes.

---

**Need help?** Open an issue on [GitHub](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues)
