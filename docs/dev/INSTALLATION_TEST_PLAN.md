# XRPL Monitor v3.0 - Installation Testing Plan

**Version:** 3.0.1
**Date:** 2025-11-15
**Status:** Ready for Testing

---

## Purpose

This document outlines the comprehensive testing plan for the improved `install.sh` script. The installer now includes critical validations and checks that were previously missing.

---

## New Features in install.sh v3.0.1

### 1. System Requirements Checking
- ✅ CPU cores validation (min: 2, recommended: 4+)
- ✅ RAM availability validation (min: 2GB, recommended: 4GB+)
- ✅ Disk space validation (min: 500MB, recommended: 5GB+)
- ✅ Requirements summary display
- ✅ Warning prompts when below recommended thresholds

### 2. Configuration Verification
- ✅ VictoriaMetrics optimized flags verification
- ✅ Grafana resource limits verification
- ✅ Abort if configuration is not optimized

### 3. Environment Validation
- ✅ `.env` file validation
- ✅ RIPPLED_WS_URL format check (must start with `ws://`)
- ✅ RIPPLED_HTTP_URL format check (must start with `http://`)
- ✅ VALIDATOR_PUBLIC_KEY format check (must start with `nH`, 53 chars)
- ✅ rippled connectivity test

### 4. Improved UX
- ✅ Email configuration clarifies SMTP requirement
- ✅ Installation logging to `/tmp/xrpl-monitor-install-YYYYMMDD-HHMMSS.log`
- ✅ Backup and rollback on error
- ✅ Port update verification
- ✅ Comprehensive health checks

### 5. Post-Installation Health Checks
- ✅ Container status verification
- ✅ VictoriaMetrics API responding
- ✅ Grafana API responding
- ✅ Collector logs check for errors
- ✅ Dashboard provisioning verification

---

## Test Scenarios

### Test 1: Fresh Ubuntu 22.04/24.04 with Sufficient Resources

**System Configuration:**
- OS: Ubuntu 22.04 or 24.04 LTS
- CPU: 4+ cores
- RAM: 8+ GB available
- Disk: 10+ GB available
- Docker: Not installed

**Expected Behavior:**
1. All requirements checks pass with green checkmarks
2. Offers to install Docker Compose (if missing)
3. Prompts for ports (defaults: 3000, 8428, 9103)
4. Prompts for email configuration (optional)
5. Validates .env configuration
6. Tests rippled connectivity
7. Builds and starts containers
8. All health checks pass
9. Displays success message with URLs

**Test Commands:**
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
sudo ./install.sh.new

# After installation
docker compose ps
curl http://localhost:3000/api/health
curl http://localhost:8428/metrics
```

**Success Criteria:**
- ✅ No errors during installation
- ✅ All containers running
- ✅ Grafana accessible at http://localhost:3000
- ✅ Dashboard shows metrics (if rippled is running)

---

### Test 2: System Below Minimum Requirements

**System Configuration:**
- OS: Ubuntu 22.04
- CPU: 1 core
- RAM: 1 GB available
- Disk: 200 MB available

**Expected Behavior:**
1. Requirements check displays errors:
   - ❌ CPU cores: 1 (minimum: 2)
   - ❌ RAM: 1 GB (minimum: 2 GB)
   - ❌ Disk: 200 MB (minimum: 500 MB)
2. Requirements summary shows "System does not meet minimum requirements"
3. Installation exits with error code 1
4. Log file created with details

**Test Commands:**
```bash
# Simulate low resources (if testing on capable hardware)
# Skip this test if you can't simulate constrained environment

cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
sudo ./install.sh.new
```

**Success Criteria:**
- ✅ Installation aborts gracefully
- ✅ Clear error messages displayed
- ✅ Links to documentation provided
- ✅ No partial installation left behind

---

### Test 3: System at Minimum Threshold (Warnings)

**System Configuration:**
- OS: Ubuntu 22.04
- CPU: 2 cores (minimum)
- RAM: 2 GB available (minimum)
- Disk: 1 GB available (meets minimum)

**Expected Behavior:**
1. Requirements check displays warnings:
   - ⚠️  CPU cores: 2 (minimum met, recommended: 4+)
   - ⚠️  RAM: 2 GB (minimum met, recommended: 4+ GB)
   - ✅ Disk: 1 GB (minimum met, recommended: 5+ GB)
2. Requirements summary shows "X requirement(s) below recommended threshold"
3. Prompts: "Continue installation anyway? [y/N]"
4. User selects 'y' → installation proceeds
5. User selects 'n' → installation exits gracefully

**Test Commands:**
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
sudo ./install.sh.new
# When prompted: type 'y' and press Enter
```

**Success Criteria:**
- ✅ Warnings displayed correctly
- ✅ User given choice to continue
- ✅ Installation completes if user chooses 'y'
- ✅ Installation exits cleanly if user chooses 'n'

---

### Test 4: Modified docker-compose.yml (Non-Optimized)

**System Configuration:**
- Normal system (meets requirements)
- docker-compose.yml modified to remove optimized VictoriaMetrics flags

**Pre-Test Setup:**
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
# Backup original
cp docker-compose.yml docker-compose.yml.original

# Remove optimized flags
sed -i '/memory.allowedBytes=512MB/d' docker-compose.yml
```

**Expected Behavior:**
1. Prerequisites check passes
2. Configuration verification detects missing optimized flags
3. Displays error:
   ```
   ✗ Missing optimized flag: --memory.allowedBytes=512MB
   ✗ docker-compose.yml does not contain optimized VictoriaMetrics settings
   ```
4. Shows performance benefits of optimized config
5. Installation exits with error code 1

**Test Commands:**
```bash
sudo ./install.sh.new
```

**Post-Test Cleanup:**
```bash
# Restore original
mv docker-compose.yml.original docker-compose.yml
```

**Success Criteria:**
- ✅ Configuration verification catches missing flags
- ✅ Installation aborts with clear error message
- ✅ Points user to docs/PERFORMANCE_REPORT.md
- ✅ Instructs to restore docker-compose.yml

---

### Test 5: Port Conflicts

**System Configuration:**
- Normal system
- Port 3000 already in use

**Pre-Test Setup:**
```bash
# Start a simple HTTP server on port 3000
python3 -m http.server 3000 &
HTTP_PID=$!
echo "HTTP server PID: $HTTP_PID"
```

**Expected Behavior:**
1. Port configuration detects conflict on port 3000
2. Displays: "⚠  Port 3000 is in use. Next available: 3001"
3. Suggests port 3001 in prompt: `Grafana port [3001]:`
4. User presses Enter → accepts 3001
5. docker-compose.yml updated with port 3001
6. Installation completes successfully
7. Grafana accessible at http://localhost:3001

**Test Commands:**
```bash
sudo ./install.sh.new
# When prompted for Grafana port, just press Enter to accept 3001

# After installation
curl http://localhost:3001/api/health
```

**Post-Test Cleanup:**
```bash
# Kill HTTP server
kill $HTTP_PID
```

**Success Criteria:**
- ✅ Port conflict detected correctly
- ✅ Next available port suggested
- ✅ docker-compose.yml updated correctly
- ✅ Grafana starts on new port

---

### Test 6: Invalid .env Configuration

**System Configuration:**
- Normal system
- .env file with invalid settings

**Pre-Test Setup:**
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
# Backup original .env
cp .env .env.original

# Create invalid .env
cat > .env << 'EOF'
RIPPLED_WS_URL=http://localhost:6006
RIPPLED_HTTP_URL=ws://localhost:5005
VALIDATOR_PUBLIC_KEY=invalid_key_format
LOG_LEVEL=INFO
EOF
```

**Expected Behavior:**
1. Prerequisites check passes
2. Environment validation detects errors:
   - ❌ RIPPLED_WS_URL must start with ws:// (got: http://localhost:6006)
   - ❌ RIPPLED_HTTP_URL must start with http:// (got: ws://localhost:5005)
   - ❌ VALIDATOR_PUBLIC_KEY must start with 'nH' (got: invalid_key_format)
3. Installation exits with error code 1
4. Instructs user to edit .env

**Test Commands:**
```bash
sudo ./install.sh.new
```

**Post-Test Cleanup:**
```bash
# Restore original .env
mv .env.original .env
```

**Success Criteria:**
- ✅ All format errors detected
- ✅ Clear error messages for each issue
- ✅ Installation aborts gracefully
- ✅ Provides guidance on correct format

---

### Test 7: Missing .env File

**System Configuration:**
- Normal system
- No .env file present

**Pre-Test Setup:**
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
# Backup and remove .env
mv .env .env.original
```

**Expected Behavior:**
1. Environment configuration phase detects missing .env
2. Displays: "⚠  .env file not found. Creating from template..."
3. Creates .env from .env.example
4. Validates the template .env
5. Likely shows errors (template has empty VALIDATOR_PUBLIC_KEY)
6. Prompts user to edit .env
7. Installation exits

**Test Commands:**
```bash
sudo ./install.sh.new
```

**Post-Test Cleanup:**
```bash
# Restore original .env
rm .env
mv .env.original .env
```

**Success Criteria:**
- ✅ Missing .env detected
- ✅ Template copied automatically
- ✅ Validation runs on new .env
- ✅ User instructed to configure before proceeding

---

### Test 8: Email Configuration (SMTP Clarification)

**System Configuration:**
- Normal system
- Valid .env

**Expected Behavior:**
1. Email configuration phase displays clear SMTP notice:
   ```
   IMPORTANT: Email alerts require SMTP server configuration in docker-compose.yml
              SMTP setup is separate from providing your email address here.

   Alternative options (no SMTP required):
     - Discord, Slack, Microsoft Teams, Telegram webhooks
   ```
2. Prompts: "Configure email? [y/N]:"
3. If user types 'y':
   - Prompts for email address
   - Validates format
   - Configures contact-points.yaml
   - Displays reminder about SMTP setup
4. If user types 'n':
   - Skips email configuration
   - Sets placeholder "changeme@example.com"

**Test Commands:**
```bash
sudo ./install.sh.new

# Test both paths:
# 1. Type 'y', enter valid email
# 2. Re-run and type 'n'
```

**Success Criteria:**
- ✅ SMTP requirement clearly stated upfront
- ✅ Alternative webhook options mentioned
- ✅ User can skip email configuration
- ✅ Email validation works correctly
- ✅ Reminder about SMTP displayed if email configured

---

### Test 9: Successful Installation with All Features

**System Configuration:**
- Ubuntu 22.04/24.04
- 4+ cores, 8+ GB RAM, 10+ GB disk
- Docker installed
- rippled running on ws://localhost:6006
- Valid .env with correct validator public key

**Expected Behavior:**
1. ✅ All requirements checks pass
2. ✅ Configuration verification passes
3. ✅ Ports configured (defaults or custom)
4. ✅ Email configured (optional)
5. ✅ .env validated successfully
6. ✅ rippled connectivity test passes
7. ✅ Docker images build successfully
8. ✅ All containers start
9. ✅ Health checks pass:
   - Containers running
   - VictoriaMetrics responding
   - Grafana responding
   - Collector started
   - Dashboard provisioned
10. ✅ Success message displayed with URLs
11. ✅ Installation log saved to /tmp

**Test Commands:**
```bash
# Ensure rippled is running
docker ps | grep rippled  # or: systemctl status rippled

cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
sudo ./install.sh.new

# After installation
docker compose ps
curl http://localhost:3000/api/health
curl http://localhost:8428/metrics
curl -s -u admin:admin http://localhost:3000/api/dashboards/uid/xrpl-validator-monitor-full | jq .dashboard.title

# Check installation log
ls -lah /tmp/xrpl-monitor-install-*.log
tail -50 /tmp/xrpl-monitor-install-*.log
```

**Success Criteria:**
- ✅ No errors during installation
- ✅ All health checks pass
- ✅ Dashboard accessible and shows metrics
- ✅ Installation log contains all steps
- ✅ Backup files cleaned up on success

---

### Test 10: Installation Failure and Rollback

**System Configuration:**
- Normal system
- Simulate failure during deployment

**Pre-Test Setup:**
```bash
# Modify docker-compose.yml to cause build failure
# (e.g., reference non-existent image)
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
cp docker-compose.yml docker-compose.yml.backup-test

# Break the collector image
sed -i 's/image: xrpl-validator-dashboard-v3/image: nonexistent-broken-image:latest/' docker-compose.yml
```

**Expected Behavior:**
1. Installation proceeds normally until build phase
2. Docker build fails
3. Error trap catches failure
4. Displays: "✗ Installation failed. See /tmp/xrpl-monitor-install-*.log for details."
5. Restores docker-compose.yml from backup
6. Restores contact-points.yaml from backup
7. Exits with error code 1

**Test Commands:**
```bash
sudo ./install.sh.new
```

**Post-Test Cleanup:**
```bash
# Restore original docker-compose.yml
mv docker-compose.yml.backup-test docker-compose.yml

# Remove any partial containers
docker compose down -v
```

**Success Criteria:**
- ✅ Error trapped and handled gracefully
- ✅ Backup files restored
- ✅ Clear error message displayed
- ✅ Installation log shows failure point
- ✅ No corrupted configuration files left behind

---

## Test Execution Checklist

Before marking testing complete, verify:

- [ ] Test 1: Fresh installation on Ubuntu 22.04 - PASS
- [ ] Test 1: Fresh installation on Ubuntu 24.04 - PASS
- [ ] Test 2: Below minimum requirements - PASS (aborts correctly)
- [ ] Test 3: At minimum threshold - PASS (warns and allows)
- [ ] Test 4: Modified docker-compose.yml - PASS (detects and aborts)
- [ ] Test 5: Port conflicts - PASS (detects and suggests)
- [ ] Test 6: Invalid .env - PASS (validates and aborts)
- [ ] Test 7: Missing .env - PASS (creates from template)
- [ ] Test 8: Email config with 'y' - PASS (configures correctly)
- [ ] Test 8: Email config with 'n' - PASS (skips correctly)
- [ ] Test 9: Successful full installation - PASS
- [ ] Test 10: Failure and rollback - PASS (restores backups)

---

## Known Limitations

### 1. rippled Connectivity Test
- Current implementation uses `curl` with timeout
- Limited to HTTP endpoint test
- WebSocket test requires additional tools (wscat, websocat)
- **Recommendation:** Install basic connectivity check, warn if unavailable

### 2. Dashboard Provisioning Check
- 5-second sleep may not be enough on slow systems
- Could implement retry logic with exponential backoff
- **Recommendation:** Increase sleep to 10 seconds or add retry

### 3. OS Support
- Currently Ubuntu-only (20.04+)
- Debian, RHEL, Arch not supported by auto-installer
- **Recommendation:** Document manual installation for other distros

---

## Post-Testing Actions

After all tests pass:

1. **Replace old installer:**
   ```bash
   mv install.sh install.sh.old
   mv install.sh.new install.sh
   chmod +x install.sh
   ```

2. **Update documentation:**
   - Update README.md with new validation features
   - Update FULL_INSTALL_GUIDE.md with new prompts
   - Add INSTALLATION_TEST_PLAN.md to docs/

3. **Git commit:**
   ```bash
   git add install.sh docs/INSTALLATION_TEST_PLAN.md
   git commit -m "Improve installer with comprehensive validation

   - Add system requirements checks (CPU/RAM/Disk)
   - Add .env validation (rippled connectivity, key format)
   - Add optimized config verification (VictoriaMetrics flags)
   - Improve email UX (clarify SMTP requirement)
   - Add comprehensive health checks
   - Add installation logging to /tmp
   - Add backup/rollback on error

   Fixes installation issues identified in testing.
   See docs/INSTALLATION_TEST_PLAN.md for test results."
   ```

4. **Create GitHub release notes**

---

## Troubleshooting Test Failures

### If Test 1 (Fresh Install) Fails:

**Check:**
```bash
# View installation log
tail -100 /tmp/xrpl-monitor-install-*.log

# Check Docker status
docker compose ps
docker compose logs

# Check system resources
free -h
df -h
nproc
```

**Common Issues:**
- Docker daemon not running: `sudo systemctl start docker`
- Insufficient permissions: User not in docker group
- Port conflicts: Another service using ports 3000/8428/9103
- Network issues: Cannot pull Docker images

### If Health Checks Fail:

**Check:**
```bash
# Individual container status
docker compose ps

# Container logs
docker compose logs victoria-metrics
docker compose logs grafana
docker compose logs collector

# Test endpoints manually
curl -v http://localhost:8428/metrics
curl -v http://localhost:3000/api/health
```

**Common Issues:**
- Containers still starting (wait 60 seconds)
- Resource constraints (check `docker stats`)
- Configuration errors (check docker-compose.yml)
- Network issues (check `docker network ls`)

---

## Success Metrics

Installation testing is considered successful when:

1. ✅ All 10 test scenarios pass
2. ✅ Installation log captures all steps
3. ✅ Error handling works correctly (rollback)
4. ✅ Health checks reliably detect issues
5. ✅ User experience is clear and helpful
6. ✅ Documentation matches actual behavior

---

**Last Updated:** 2025-11-15
**Tested By:** [To be filled during testing]
**Test Results:** [To be filled during testing]
