# v2.0 XRPL Validator Monitor - Complete Stack Inventory

**Date Created:** 2025-11-14
**Purpose:** Complete inventory before deprecating v2.0 in favor of v3.0
**Status:** Services currently running (will be stopped and removed)

---

## Resource Usage Summary

| Component | RAM | Disk | Status |
|-----------|-----|------|--------|
| **rippled-metrics.service** | 6.7 GB | 61 GB (logs!) | Running |
| **xrpl-monitor.service** | 42 MB | 278 MB | Running |
| **xrpl-txn-exporter.service** | 26 MB | 17 MB | Running |
| **TOTAL** | **~6.8 GB** | **~61.3 GB** | Running |

---

## Systemd Services

### 1. xrpl-monitor.service
**File:** `/etc/systemd/system/xrpl-monitor.service`
**Description:** XRPL Validator Monitor (State + Validation + Alerts)
**Memory:** 42.3 MB (max: 512 MB, peak: 54.8 MB)
**Uptime:** 4 days (since 2025-11-10)
**Status:** enabled (auto-start on boot)

**Executes:**
```
/usr/bin/python3 -u /home/grapedrop/monitoring/xrpl-monitor/src/collectors/fast_poller.py
```

**Working Directory:** `/home/grapedrop/monitoring/xrpl-monitor`

**Logs:**
- `/home/grapedrop/monitoring/xrpl-monitor/logs/monitor.log`
- `/home/grapedrop/monitoring/xrpl-monitor/logs/error.log`

---

### 2. rippled-metrics.service
**File:** `/etc/systemd/system/rippled-metrics.service`
**Description:** XRPL Metrics Collector Service
**Memory:** 6.7 GB (peak: 6.7 GB) ⚠️ **HUGE MEMORY HOG**
**Uptime:** 4 days (since 2025-11-10)
**Status:** enabled (auto-start on boot)

**Executes:**
```
/usr/bin/python3 /home/grapedrop/monitoring/rippledvalidator/scripts/collect_rippled_metrics.py
```

**Working Directory:** `/home/grapedrop/monitoring/rippledvalidator/scripts`

**Logs:**
- `/home/grapedrop/monitoring/rippledvalidator/logs/collect.log` ⚠️ **61 GB LOG FILE!**
- `/home/grapedrop/monitoring/rippledvalidator/logs/collect_debug.log` (606 KB)
- `/home/grapedrop/monitoring/rippledvalidator/logs/raw_api.log` (1.1 MB)
- `/home/grapedrop/monitoring/rippledvalidator/logs/test_db_sizes.log` (149 bytes)

---

### 3. xrpl-txn-exporter.service
**File:** `/etc/systemd/system/xrpl-txn-exporter.service`
**Description:** XRPL Transaction Prometheus Exporter
**Memory:** 25.9 MB (peak: 27.4 MB)
**Uptime:** 4 days (since 2025-11-10)
**Status:** enabled (auto-start on boot)

**Executes:**
```
/home/grapedrop/xrpl-pulse/exporter/.venv/bin/python /home/grapedrop/xrpl-pulse/exporter/xrpl_txn_exporter.py
```

**Working Directory:** `/home/grapedrop/xrpl-pulse/exporter`

**Environment:**
- `RIPPLED_WS=ws://127.0.0.1:6006`
- `EXPORTER_PORT=9101`

---

## Directory Structure

### 1. /home/grapedrop/monitoring/xrpl-monitor (278 MB)
```
xrpl-monitor/
├── ALERTS.md
├── backups/
├── bin/
├── .claude/
├── config/
├── config.yaml
├── dashboards/
├── data/
├── github-package/
├── .gitignore
├── grafana-dashboard.json
├── INSTALLATION_TRACKING.md
├── list_metrics.sh
├── logs/
│   ├── monitor.log
│   └── error.log
├── package-python-source.sh
├── .project/
├── query_validator.py
├── README.md
├── restart_xrpl-monitor.sh
├── src/
│   ├── alerts/
│   │   ├── __init__.py
│   │   └── alerter.py
│   ├── collectors/
│   │   ├── __init__.py
│   │   ├── fast_poller.py ← Main entry point
│   │   └── validation_tracker.py
│   ├── exporters/
│   │   ├── __init__.py
│   │   └── prometheus_exporter.py
│   ├── outputs/
│   ├── processors/
│   ├── storage/
│   │   ├── __init__.py
│   │   └── database.py
│   ├── utils/
│   │   ├── __init__.py
│   │   ├── config.py
│   │   └── rippled_api.py
│   └── __init__.py
├── tests/
└── xrpl-monitor-python-src-20251015_172105.tar.gz
```

---

### 2. /home/grapedrop/monitoring/rippledvalidator (61 GB!)
```
rippledvalidator/
├── compose/
├── data/ (164 KB)
├── logs/ (61 GB) ← ⚠️ HUGE LOG FILES
│   ├── collect.log (61 GB!) ← Single file consuming all space
│   ├── collect_debug.log (606 KB)
│   ├── raw_api.log (1.1 MB)
│   └── test_db_sizes.log (149 bytes)
├── prometheus/
└── scripts/
    └── collect_rippled_metrics.py ← Main script
```

---

### 3. /home/grapedrop/xrpl-pulse/exporter (17 MB)
```
exporter/
├── 20250825_184213_xrpl_txn_exporter.py (backup)
├── requirements.txt
├── .venv/ (Python virtual environment)
└── xrpl_txn_exporter.py ← Main script
```

---

## Prometheus Metrics Exposed

From Prometheus port 9090, these v2.0 jobs are being scraped:

| Job | Instance | Port | Health | Description |
|-----|----------|------|--------|-------------|
| `xrpl-monitor` | xrpl-validator | - | UP | Main validator monitor |
| `xrpl-validator` | 127.0.0.1:9100 | 9100 | UP | Node exporter (system metrics) |
| `xrpl-txn-exporter` | 127.0.0.1:9101 | 9101 | UP | Transaction exporter |

**Metrics scraped:**
- `xrpl_*` metrics (validator, ledger, consensus, validation, etc.)
- Node exporter system metrics
- Transaction rate metrics

---

## Grafana Dashboards (Port 3000)

**Note:** Port 3000 (grafana-dev) is **SHARED** with:
- v2.0 XRPL Validator Monitor dashboards (uses Prometheus)
- XRP Watchdog development dashboards (uses ClickHouse)

**After stopping v2.0 services:**
- ✅ XRP Watchdog dashboards will continue working (ClickHouse-based)
- ❌ v2.0 XRPL Validator dashboards will show "No data" (Prometheus-based)

---

## Dependencies (Keep Running)

These are **NOT** part of v2.0 and must stay running:

### Services to Keep
- ✅ **xrpl-live.service** - MQTT publisher (14.5 MB RAM)
- ✅ **Prometheus** (port 9090) - Also monitors cadvisor, grafana-prod
- ✅ **grafana-dev** (port 3000) - Shared with XRP Watchdog
- ✅ **grafana-prod** (port 3001) - Production Grafana
- ✅ **grafana-prod-watchdog** (port 3002) - XRP Watchdog production
- ✅ **cadvisor** (port 8081) - Container monitoring
- ✅ **xrp-watchdog-clickhouse** - XRP Watchdog database

---

## Deprecation Plan

### Step 1: Stop Services (Saves 6.8 GB RAM)
```bash
sudo systemctl stop xrpl-monitor.service
sudo systemctl stop rippled-metrics.service
sudo systemctl stop xrpl-txn-exporter.service
```

### Step 2: Disable from Boot
```bash
sudo systemctl disable xrpl-monitor.service
sudo systemctl disable rippled-metrics.service
sudo systemctl disable xrpl-txn-exporter.service
```

### Step 3: Clean Up Logs (Saves 61 GB Disk)
```bash
# Archive or delete the massive log file
rm /home/grapedrop/monitoring/rippledvalidator/logs/collect.log
# Or compress it:
# gzip /home/grapedrop/monitoring/rippledvalidator/logs/collect.log
```

### Step 4: Remove Systemd Service Files
```bash
sudo rm /etc/systemd/system/xrpl-monitor.service
sudo rm /etc/systemd/system/rippled-metrics.service
sudo rm /etc/systemd/system/xrpl-txn-exporter.service
sudo systemctl daemon-reload
```

### Step 5: Archive or Remove Directories
```bash
# Option A: Archive for reference
tar -czf /home/grapedrop/backups/v2.0-xrpl-monitor-$(date +%Y%m%d).tar.gz \
  /home/grapedrop/monitoring/xrpl-monitor \
  /home/grapedrop/monitoring/rippledvalidator \
  /home/grapedrop/xrpl-pulse/exporter

# Option B: Remove entirely (after archive)
# rm -rf /home/grapedrop/monitoring/xrpl-monitor
# rm -rf /home/grapedrop/monitoring/rippledvalidator
# rm -rf /home/grapedrop/xrpl-pulse/exporter
```

### Step 6: Remove Prometheus Scrape Configs
Edit Prometheus config to remove v2.0 job scrape configs:
- `xrpl-monitor`
- `xrpl-validator` (if only used by v2.0)
- `xrpl-txn-exporter`

Location: `/etc/prometheus/prometheus.yml` (or Docker config)

### Step 7: Remove Grafana Dashboards (Optional)
Remove v2.0 XRPL Validator dashboards from grafana-dev (port 3000) if no longer needed.

---

## Migration to v3.0

v3.0 is already running and provides:
- ✅ Same metrics as v2.0 (full parity)
- ✅ Better performance (606 MB RAM vs 6.8 GB)
- ✅ Better disk usage (94 MB vs 61 GB)
- ✅ Real-time WebSocket streams
- ✅ State persistence with recovery
- ✅ Modern containerized architecture

**v3.0 Location:** `/home/grapedrop/projects/xrpl-validator-dashboard-v3/`
**v3.0 Grafana:** Port 3003
**v3.0 Database:** VictoriaMetrics (port 8428)

---

## Verification After Deprecation

### Check Services Stopped
```bash
systemctl status xrpl-monitor.service
systemctl status rippled-metrics.service
systemctl status xrpl-txn-exporter.service
# All should show: "inactive (dead)"
```

### Check RAM Freed
```bash
free -h
# Should show ~6.8 GB more available
```

### Check Disk Freed
```bash
df -h
# Should show ~61 GB more available after log cleanup
```

### Verify XRP Watchdog Still Works
```bash
curl https://xrp-watchdog.grapedrop.xyz/api/health
# Should return: {"database": "ok", ...}
```

### Verify v3.0 Still Running
```bash
docker compose -f /home/grapedrop/projects/xrpl-validator-dashboard-v3/docker-compose.yml ps
# All containers should be "Up"
```

---

## Notes

- ⚠️ **61 GB log file** in rippled-metrics is the biggest issue
- 🎯 **Primary goal:** Free 6.8 GB RAM + 61 GB disk
- ✅ **No impact** on XRP Watchdog (completely separate stack)
- ✅ **v3.0 ready** to fully replace v2.0
- 📦 **Archive recommended** before final deletion

---

**Last Updated:** 2025-11-14
**Created By:** Claude Code (investigation)
**Status:** Ready for deprecation
