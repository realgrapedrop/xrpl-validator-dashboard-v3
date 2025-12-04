# XRPL Monitor - Component Upgrade Guide

**Current Version:** v3.0

This guide explains how to upgrade individual system stack components (Grafana, VictoriaMetrics, vmagent, Node Exporter) to newer versions.

---

## Current Component Versions

XRPL Monitor v3.0 uses the following tested component versions:

| Component | Version | Purpose |
|-----------|---------|---------|
| **Grafana** | v12.1.1 | Dashboard and visualization platform |
| **VictoriaMetrics** | v1.129.1 | Time-series database |
| **vmagent** | v1.129.1 | Metrics collection agent |
| **Node Exporter** | v1.10.2 | System metrics exporter |
| **Collector** | Python | XRPL validator metrics collector |

These versions are pulled from Docker Hub and have been tested together for stability and compatibility.

---

## Why Pinned Versions?

The `docker-compose.yml` currently uses `:latest` tags, which automatically pull the newest versions. While this ensures you always get the latest features and security updates, it can occasionally introduce breaking changes.

**Pros of `:latest` tags:**
- ✅ Automatic security updates
- ✅ Latest features and improvements
- ✅ No manual intervention needed

**Cons of `:latest` tags:**
- ⚠️ Potential breaking changes from upstream
- ⚠️ Harder to reproduce specific environments
- ⚠️ Less control over update timing

**Future Enhancement:** A future release will provide pinned versions in `docker-compose.yml` for production stability, with a documented upgrade path for testing newer versions.

---

## How to Upgrade Components

### Option 1: Pull Latest Images (Current Behavior)

The current setup uses `:latest` tags, so components are automatically updated when you rebuild:

```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3

# Pull latest images from Docker Hub
docker compose pull

# Recreate containers with new images
docker compose up -d

# Verify versions
docker exec xrpl-monitor-grafana grafana-cli --version
curl -s http://localhost:8428/metrics | grep 'vm_app_version'
```

### Option 2: Pin Specific Versions (Manual Edit)

To lock to specific tested versions, edit `docker-compose.yml`:

**Before (automatic updates):**
```yaml
grafana:
  image: grafana/grafana:latest
```

**After (pinned version):**
```yaml
grafana:
  image: grafana/grafana:12.1.1
```

**Example: Pin all components to tested versions:**
```yaml
services:
  victoria-metrics:
    image: victoriametrics/victoria-metrics:v1.129.1  # Changed from :latest

  grafana:
    image: grafana/grafana:12.1.1  # Changed from :latest

  node-exporter:
    image: prom/node-exporter:v1.10.2  # Already pinned

  vmagent:
    image: victoriametrics/vmagent:v1.129.1  # Changed from :latest
```

Then restart:
```bash
docker compose down
docker compose up -d
```

---

## Testing New Versions

Before upgrading production, test new versions in a safe environment:

### 1. Check Current Versions

```bash
# Grafana version
docker exec xrpl-monitor-grafana grafana-cli --version

# VictoriaMetrics version
curl -s http://localhost:8428/metrics | grep 'vm_app_version'

# Node Exporter version
curl -s http://localhost:9100/metrics | grep 'node_exporter_build_info'
```

### 2. Create Backup

```bash
# Backup VictoriaMetrics data
docker compose exec victoria-metrics tar czf /victoria-metrics-data/backup-$(date +%Y%m%d).tar.gz /victoria-metrics-data

# Backup Grafana dashboards
docker compose exec grafana tar czf /var/lib/grafana/backup-$(date +%Y%m%d).tar.gz /var/lib/grafana
```

### 3. Test Upgrade

```bash
# Pull latest images
docker compose pull

# Recreate containers
docker compose up -d

# Check logs for errors
docker compose logs -f --tail=50

# Verify dashboard still works
# Open http://localhost:3000 in browser
```

### 4. Rollback if Needed

If issues occur, rollback to previous versions:

```bash
# Stop containers
docker compose down

# Edit docker-compose.yml to use previous versions
# Then restart
docker compose up -d
```

---

## Known Compatibility Issues

### Grafana

- **v12.x**: No known issues with v3.0
- **v11.x**: Compatible with VictoriaMetrics datasource
- **v10.x**: Tested and stable with v3.0

### VictoriaMetrics

- **v1.129.x**: Current tested version
- **v1.100+**: Generally compatible with existing queries
- **Breaking changes**: Check [VictoriaMetrics changelog](https://github.com/VictoriaMetrics/VictoriaMetrics/releases) before upgrading

### Node Exporter

- **v1.8.x**: Current tested version
- **v1.7.x**: Compatible, no breaking changes
- **v1.6.x**: Compatible with minimal differences

---

## Upgrade Schedule Recommendations

**Conservative Approach (Recommended for Production):**
- Review component changelogs quarterly
- Test upgrades in non-production environment first
- Schedule upgrades during low-traffic maintenance windows
- Keep backups before any upgrade

**Aggressive Approach (Latest Features):**
- Use `:latest` tags for automatic updates
- Monitor logs closely after updates
- Have rollback plan ready

---

## Getting Help

If you encounter issues after upgrading:

1. **Check logs:**
   ```bash
   docker compose logs -f --tail=100
   ```

2. **Verify services are healthy:**
   ```bash
   docker compose ps
   curl -s http://localhost:3000/api/health  # Grafana
   curl -s http://localhost:8428/health      # VictoriaMetrics
   ```

3. **Report issues:**
   - GitHub Issues: https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues
   - Include: component versions, error logs, steps to reproduce

---

## Version Matrix

Tested and verified component combinations:

| XRPL Monitor | Grafana | VictoriaMetrics | vmagent | Node Exporter |
|--------------|---------|-----------------|---------|---------------|
| v3.0 (current) | v12.1.1 | v1.129.1 | v1.129.1 | v1.10.2 |

*Future versions will be added as they are tested and verified.*

---

## Future Enhancements

**Planned for future releases:**
- Default pinned versions in `docker-compose.yml`
- Automated upgrade testing in CI/CD
- Version compatibility matrix
- One-command upgrade script
- Automated rollback on failure

---

**Last Updated:** 2025-11-12
**Applies to:** XRPL Monitor v3.0
