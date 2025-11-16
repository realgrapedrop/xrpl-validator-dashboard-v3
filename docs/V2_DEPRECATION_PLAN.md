# v2.0 XRPL Validator Monitor - Safe Deprecation Plan

**Date:** 2025-11-14
**Goal:** Retire v2.0 monitoring stack and make v3.0 the golden standard
**Strategy:** Archive everything first, then surgically remove v2.0 components

---

## Pre-Flight Checklist

### Verify v3.0 is Working
```bash
# Check v3.0 containers are running
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
docker compose ps

# Expected output: All containers "Up" and healthy
# - collector
# - victoria-metrics
# - grafana
# - vmagent
# - uptime-exporter
# - node-exporter

# Check v3.0 Grafana dashboard
curl -s http://localhost:3003/api/health | jq

# Check v3.0 is receiving metrics
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_ledger_index' | jq '.data.result[0].value'
```

**✅ All checks must pass before proceeding**

---

## Phase 1: Create Complete Backup Archive

**Estimated Time:** 5-10 minutes
**Disk Space Required:** ~62 GB (temporary, for archive creation)

### Step 1.1: Create Backup Directory
```bash
# Create backup directory with timestamp
BACKUP_DATE=$(date +%Y%m%d-%H%M%S)
BACKUP_DIR="/home/grapedrop/backups/v2.0-deprecation-${BACKUP_DATE}"
mkdir -p "${BACKUP_DIR}"

echo "Backup directory: ${BACKUP_DIR}"
```

### Step 1.2: Archive xrpl-monitor (278 MB + 132 MB DB)
```bash
# Archive the entire xrpl-monitor directory
tar -czf "${BACKUP_DIR}/xrpl-monitor-${BACKUP_DATE}.tar.gz" \
  -C /home/grapedrop/monitoring \
  xrpl-monitor

# Verify archive was created
ls -lh "${BACKUP_DIR}/xrpl-monitor-${BACKUP_DATE}.tar.gz"

# Calculate checksum for integrity verification
sha256sum "${BACKUP_DIR}/xrpl-monitor-${BACKUP_DATE}.tar.gz" > "${BACKUP_DIR}/xrpl-monitor.sha256"
```

**Expected archive size:** ~400 MB

### Step 1.3: Archive rippledvalidator (EXCLUDING 61GB logs)
```bash
# Archive everything EXCEPT the huge log file
tar -czf "${BACKUP_DIR}/rippledvalidator-${BACKUP_DATE}.tar.gz" \
  -C /home/grapedrop/monitoring \
  --exclude='rippledvalidator/logs/collect.log' \
  rippledvalidator

# Verify archive
ls -lh "${BACKUP_DIR}/rippledvalidator-${BACKUP_DATE}.tar.gz"

# Calculate checksum
sha256sum "${BACKUP_DIR}/rippledvalidator-${BACKUP_DATE}.tar.gz" > "${BACKUP_DIR}/rippledvalidator.sha256"
```

**Expected archive size:** ~10 MB (without the 61GB log)

**Note:** We're intentionally NOT archiving the 61GB `collect.log` file. If you need it:
```bash
# Optional: Archive the massive log file separately (will take time!)
# tar -czf "${BACKUP_DIR}/collect-log-${BACKUP_DATE}.tar.gz" \
#   /home/grapedrop/monitoring/rippledvalidator/logs/collect.log
```

### Step 1.4: Archive xrpl-pulse/exporter (17 MB)
```bash
# Archive the transaction exporter
tar -czf "${BACKUP_DIR}/xrpl-pulse-exporter-${BACKUP_DATE}.tar.gz" \
  -C /home/grapedrop/xrpl-pulse \
  exporter

# Verify archive
ls -lh "${BACKUP_DIR}/xrpl-pulse-exporter-${BACKUP_DATE}.tar.gz"

# Calculate checksum
sha256sum "${BACKUP_DIR}/xrpl-pulse-exporter-${BACKUP_DATE}.tar.gz" > "${BACKUP_DIR}/xrpl-pulse-exporter.sha256"
```

### Step 1.5: Backup Systemd Service Files
```bash
# Copy systemd service files to backup
cp /etc/systemd/system/xrpl-monitor.service "${BACKUP_DIR}/"
cp /etc/systemd/system/rippled-metrics.service "${BACKUP_DIR}/"
cp /etc/systemd/system/xrpl-txn-exporter.service "${BACKUP_DIR}/"

# Create a manifest of what was backed up
cat > "${BACKUP_DIR}/BACKUP_MANIFEST.txt" <<EOF
v2.0 XRPL Validator Monitor - Backup Manifest
Created: ${BACKUP_DATE}
Host: $(hostname)

Archives Created:
- xrpl-monitor-${BACKUP_DATE}.tar.gz (xrpl-monitor directory)
- rippledvalidator-${BACKUP_DATE}.tar.gz (rippledvalidator, excluding 61GB log)
- xrpl-pulse-exporter-${BACKUP_DATE}.tar.gz (transaction exporter)

Systemd Service Files:
- xrpl-monitor.service
- rippled-metrics.service
- xrpl-txn-exporter.service

Original Locations:
- /home/grapedrop/monitoring/xrpl-monitor/
- /home/grapedrop/monitoring/rippledvalidator/
- /home/grapedrop/xrpl-pulse/exporter/

Total Disk Usage (original):
- xrpl-monitor: 278 MB + 132 MB database
- rippledvalidator: 61 GB (logs) + 164 KB (data)
- xrpl-pulse-exporter: 17 MB

Services to be stopped:
- xrpl-monitor.service (42 MB RAM)
- rippled-metrics.service (6.7 GB RAM)
- xrpl-txn-exporter.service (26 MB RAM)

Total Resources to be Freed:
- RAM: 6.74 GB
- Disk: 61.1 GB (after cleanup)

Restoration Instructions:
See V2_DEPRECATION_PLAN.md - "Emergency Rollback" section
EOF

# List all backup contents
ls -lh "${BACKUP_DIR}/"
```

### Step 1.6: Verify Backups
```bash
# Test that archives can be extracted (dry run)
echo "Testing xrpl-monitor archive..."
tar -tzf "${BACKUP_DIR}/xrpl-monitor-${BACKUP_DATE}.tar.gz" | head -5

echo "Testing rippledvalidator archive..."
tar -tzf "${BACKUP_DIR}/rippledvalidator-${BACKUP_DATE}.tar.gz" | head -5

echo "Testing xrpl-pulse-exporter archive..."
tar -tzf "${BACKUP_DIR}/xrpl-pulse-exporter-${BACKUP_DATE}.tar.gz" | head -5

# Verify checksums are created
cat "${BACKUP_DIR}"/*.sha256

echo "✅ Backup verification complete!"
```

---

## Phase 2: Stop Services

**Estimated Time:** 30 seconds
**Impact:** v2.0 dashboards will stop updating, RAM freed immediately

### Step 2.1: Check Current Status
```bash
# Check service status before stopping
systemctl status xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service --no-pager | grep -E "Active:|Memory:"
```

### Step 2.2: Stop All v2.0 Services
```bash
# Stop all three services at once
sudo systemctl stop xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service

# Verify all are stopped
systemctl status xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service --no-pager | grep "Active:"

# Expected: All show "inactive (dead)"
```

### Step 2.3: Verify RAM Freed
```bash
# Check free memory before/after
free -h

# You should see ~6.7 GB more available RAM
```

### Step 2.4: Verify v3.0 Still Running
```bash
# Ensure v3.0 is unaffected
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
docker compose ps

# Check metrics still flowing to v3.0
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_ledger_index' | jq '.data.result[0].value'

# Check v3.0 Grafana
curl -s http://localhost:3003/api/health
```

### Step 2.5: Verify Validator Still Running
```bash
# Your actual validator must still be running!
docker ps | grep rippledvalidator

# Check validator health
docker exec rippledvalidator rippled server_info | jq '.result.info.server_state'

# Expected: "full" or "proposing" or "validating"
```

**✅ CHECKPOINT: Do NOT proceed unless:**
- All v2.0 services are stopped
- v3.0 is still running and collecting metrics
- Validator (rippledvalidator container) is still healthy

---

## Phase 3: Disable Auto-Start on Boot

**Estimated Time:** 10 seconds
**Impact:** Services won't restart on reboot

```bash
# Disable all v2.0 services from auto-starting
sudo systemctl disable xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service

# Verify they're disabled
systemctl is-enabled xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service

# Expected: All show "disabled"
```

---

## Phase 4: Wait & Monitor (IMPORTANT!)

**Estimated Time:** 24-48 hours
**Purpose:** Verify v3.0 handles everything, ensure nothing breaks

### What to Monitor:

```bash
# Monitor v3.0 continuously
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3

# Check logs for errors
docker compose logs collector --tail=50 --follow

# Monitor v3.0 metrics collection
watch -n 5 'curl -s "http://localhost:8428/api/v1/query?query=xrpl_validations_total" | jq'

# Check validator health
watch -n 10 'docker exec rippledvalidator rippled server_info | jq ".result.info.server_state"'
```

### Check v3.0 Dashboard
- Open http://localhost:3003
- Verify all panels are updating
- Check validation agreement percentages
- Verify no "No data" panels

### Things to Verify:
- ✅ All v3.0 metrics still collecting
- ✅ Validator still healthy and validating
- ✅ No memory leaks in v3.0
- ✅ XRP Watchdog still working (https://xrp-watchdog.grapedrop.xyz)
- ✅ No alerts firing unexpectedly

**⚠️ If ANY issues arise, see "Emergency Rollback" section below**

---

## Phase 5: Clean Up Disk Space

**Estimated Time:** 2 minutes
**Disk Space Freed:** ~61.1 GB

**⚠️ ONLY proceed after 24-48 hour monitoring period!**

### Step 5.1: Delete the Huge Log File
```bash
# Remove the 61 GB log file
rm /home/grapedrop/monitoring/rippledvalidator/logs/collect.log

# Verify it's gone
ls -lh /home/grapedrop/monitoring/rippledvalidator/logs/

# Check disk space freed
df -h
```

### Step 5.2: Clean Up Other Logs (Optional)
```bash
# Remove other small log files
rm /home/grapedrop/monitoring/rippledvalidator/logs/*.log
rm /home/grapedrop/monitoring/xrpl-monitor/logs/*.log

# Clear alerts log
> /home/grapedrop/monitoring/xrpl-monitor/data/alerts.log
```

---

## Phase 6: Remove Systemd Service Files

**Estimated Time:** 30 seconds

```bash
# Remove systemd service files
sudo rm /etc/systemd/system/xrpl-monitor.service
sudo rm /etc/systemd/system/rippled-metrics.service
sudo rm /etc/systemd/system/xrpl-txn-exporter.service

# Reload systemd to pick up changes
sudo systemctl daemon-reload

# Verify services are gone
systemctl list-units --all | grep -E "xrpl-monitor|rippled-metrics|xrpl-txn-exporter"

# Expected: No output (services removed)
```

---

## Phase 7: Clean Up Prometheus Configuration (Optional)

If Prometheus is scraping v2.0 metrics, remove those job configs:

```bash
# Find your Prometheus config
# Common locations:
# - /etc/prometheus/prometheus.yml
# - Docker volume mount config

# Edit prometheus.yml and remove these job entries:
# - job_name: 'xrpl-monitor'
# - job_name: 'xrpl-validator' (if only used by v2.0)
# - job_name: 'xrpl-txn-exporter'

# After editing, reload Prometheus
# (method depends on how Prometheus is running)
```

---

## Phase 8: Remove Directories (FINAL STEP)

**⚠️ ONLY after successful monitoring period (7+ days recommended)**

### Option A: Keep Archives Only (Recommended)
```bash
# Remove the directories entirely
rm -rf /home/grapedrop/monitoring/xrpl-monitor
rm -rf /home/grapedrop/monitoring/rippledvalidator
rm -rf /home/grapedrop/xrpl-pulse/exporter

# Verify removal
ls -la /home/grapedrop/monitoring/
ls -la /home/grapedrop/xrpl-pulse/

# Check disk space reclaimed
df -h
```

### Option B: Move to Archive Location
```bash
# Move instead of delete (extra safety)
mkdir -p /home/grapedrop/deprecated/v2.0-archived-${BACKUP_DATE}

mv /home/grapedrop/monitoring/xrpl-monitor /home/grapedrop/deprecated/v2.0-archived-${BACKUP_DATE}/
mv /home/grapedrop/monitoring/rippledvalidator /home/grapedrop/deprecated/v2.0-archived-${BACKUP_DATE}/
mv /home/grapedrop/xrpl-pulse/exporter /home/grapedrop/deprecated/v2.0-archived-${BACKUP_DATE}/

# Can delete later after extended testing
```

---

## Emergency Rollback Procedure

**If something goes wrong and you need to restore v2.0:**

### Quick Service Restart (if directories still exist)
```bash
# Start the services back up
sudo systemctl start xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service

# Re-enable auto-start
sudo systemctl enable xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service

# Check status
systemctl status xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service
```

### Full Restoration from Backup
```bash
# Find your backup
BACKUP_DIR="/home/grapedrop/backups/v2.0-deprecation-YYYYMMDD-HHMMSS"
cd "${BACKUP_DIR}"

# Verify checksums
sha256sum -c xrpl-monitor.sha256
sha256sum -c rippledvalidator.sha256
sha256sum -c xrpl-pulse-exporter.sha256

# Restore xrpl-monitor
tar -xzf xrpl-monitor-*.tar.gz -C /home/grapedrop/monitoring/

# Restore rippledvalidator
tar -xzf rippledvalidator-*.tar.gz -C /home/grapedrop/monitoring/

# Restore xrpl-pulse-exporter
tar -xzf xrpl-pulse-exporter-*.tar.gz -C /home/grapedrop/xrpl-pulse/

# Restore systemd service files
sudo cp xrpl-monitor.service /etc/systemd/system/
sudo cp rippled-metrics.service /etc/systemd/system/
sudo cp xrpl-txn-exporter.service /etc/systemd/system/

# Reload systemd and start services
sudo systemctl daemon-reload
sudo systemctl enable xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service
sudo systemctl start xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service

# Verify restoration
systemctl status xrpl-monitor.service rippled-metrics.service xrpl-txn-exporter.service
```

---

## Post-Deprecation Verification

### Final Checks
```bash
# 1. Verify v3.0 is the golden standard
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
docker compose ps

# 2. Check v3.0 Grafana dashboard
open http://localhost:3003

# 3. Verify all metrics flowing
curl -s 'http://localhost:8428/api/v1/label/__name__/values' | jq '.data[]' | grep xrpl | wc -l
# Should show 40+ metrics

# 4. Verify validator healthy
docker exec rippledvalidator rippled server_info | jq '.result.info.server_state'

# 5. Check resource usage
free -h  # Should show ~6.7 GB more free RAM
df -h    # Should show ~61 GB more free disk

# 6. Verify XRP Watchdog unaffected
curl https://xrp-watchdog.grapedrop.xyz/api/health

# 7. Check no v2.0 services running
systemctl list-units --type=service --state=running | grep -E "xrpl-monitor|rippled-metrics|xrpl-txn"
# Expected: No output
```

---

## Success Criteria

✅ All v2.0 services stopped and disabled
✅ 6.7 GB RAM freed
✅ 61 GB disk space freed
✅ v3.0 running smoothly for 7+ days
✅ Validator (rippledvalidator) still healthy
✅ XRP Watchdog unaffected
✅ Complete backups created and verified
✅ v3.0 is now the golden standard

---

## Timeline Summary

| Phase | Duration | When to Execute |
|-------|----------|-----------------|
| **Phase 1:** Backup | 10 min | NOW |
| **Phase 2:** Stop Services | 30 sec | After backups verified |
| **Phase 3:** Disable Auto-Start | 10 sec | Immediately after Phase 2 |
| **Phase 4:** Monitor | 24-48 hours | Wait period |
| **Phase 5:** Clean Logs | 2 min | After monitoring period |
| **Phase 6:** Remove Systemd Files | 30 sec | After Phase 5 |
| **Phase 7:** Prometheus Cleanup | 5 min | After Phase 6 |
| **Phase 8:** Remove Directories | 1 min | After 7+ days success |

**Total Active Time:** ~20 minutes
**Total Waiting Time:** 7+ days (monitoring)

---

## Notes

- **Backups location:** `/home/grapedrop/backups/v2.0-deprecation-*/`
- **Keep backups for:** 30+ days after successful v3.0 operation
- **The 61GB log:** Not archived (too large), deleted in Phase 5
- **Validator:** Never touched (rippledvalidator container stays running)
- **v3.0:** Already running and ready to be golden standard

---

**Created:** 2025-11-14
**Last Updated:** 2025-11-14
**Status:** Ready to execute
