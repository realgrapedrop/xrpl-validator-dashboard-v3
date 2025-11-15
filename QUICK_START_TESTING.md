# Quick Start: Testing the Improved Installer

**Status:** ✅ Ready to Test
**Time Required:** 5-10 minutes for basic test
**Created:** 2025-11-15

---

## What Changed?

The new installer (`install.sh.new`) adds critical validation that was missing:

| Feature | Before | After |
|---------|--------|-------|
| System requirements check | ❌ None | ✅ CPU/RAM/Disk validated |
| Config verification | ❌ None | ✅ VictoriaMetrics flags checked |
| .env validation | ⚠️ Basic | ✅ Format + connectivity tests |
| Email UX | ⚠️ Unclear | ✅ SMTP requirement stated upfront |
| Health checks | ⚠️ Basic | ✅ Comprehensive API tests |
| Installation log | ❌ None | ✅ /tmp/xrpl-monitor-install-*.log |
| Rollback on error | ❌ None | ✅ Automatic backup/restore |

**File sizes:**
- Old: 13KB (366 lines)
- New: 29KB (773 lines)
- Growth: +407 lines (111% increase)

---

## Quick Test (5 minutes)

Test the new installer on your current system:

```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3

# Test run (will perform actual installation)
sudo ./install.sh.new
```

**What to expect:**

1. **System Requirements Check**
   - Shows your CPU cores, RAM, and disk space
   - Validates against minimums
   - Displays summary

2. **Configuration Verification**
   - Checks VictoriaMetrics optimized flags
   - Verifies Grafana resource limits

3. **Port Configuration**
   - Detects port conflicts
   - Suggests alternatives if needed

4. **Email Configuration**
   - Clear SMTP requirement notice
   - Optional configuration

5. **Environment Validation**
   - Validates .env format
   - Tests rippled connectivity

6. **Deployment**
   - Builds images
   - Starts containers
   - Runs health checks

7. **Success Message**
   - Dashboard URL
   - Credentials
   - Installation log location

---

## View What It Does (No Installation)

Read through the new installer to see the logic:

```bash
# View system requirements section
sed -n '90,290p' install.sh.new

# View configuration verification
sed -n '290,370p' install.sh.new

# View environment validation
sed -n '550,650p' install.sh.new

# View health checks
sed -n '690,750p' install.sh.new
```

---

## Compare with Old Installer

Side-by-side comparison:

```bash
# Show differences
diff -u install.sh install.sh.new | less

# Count new lines
echo "Old installer: $(wc -l < install.sh) lines"
echo "New installer: $(wc -l < install.sh.new) lines"
echo "Added: $(($(wc -l < install.sh.new) - $(wc -l < install.sh))) lines"
```

---

## Check Installation Results

After running the new installer:

```bash
# View installation log
ls -lah /tmp/xrpl-monitor-install-*.log
tail -100 /tmp/xrpl-monitor-install-*.log

# Check container status
docker compose ps

# Test endpoints
curl http://localhost:3000/api/health
curl http://localhost:8428/metrics

# Check dashboard
curl -s -u admin:admin http://localhost:3000/api/dashboards/uid/xrpl-validator-monitor-full | jq .dashboard.title
```

---

## Rollback If Needed

If you want to revert to the old installer:

```bash
# The new installer creates backups automatically
# But to switch back to the old installer:

mv install.sh install.sh.new-tested
mv install.sh.old install.sh  # (if you renamed it)

# Or just use the original install.sh (it's still there)
```

---

## Full Test Suite

For comprehensive testing, see: `docs/INSTALLATION_TEST_PLAN.md`

10 test scenarios covering:
- Fresh installation
- Below minimum requirements
- Port conflicts
- Invalid .env
- Successful deployment
- And more...

---

## Files Created

All located in: `/home/grapedrop/projects/xrpl-validator-dashboard-v3/`

1. **install.sh.new** - Improved installer (ready to use)
2. **INSTALLATION_IMPROVEMENTS_SUMMARY.md** - Detailed analysis and comparison
3. **docs/INSTALLATION_TEST_PLAN.md** - Comprehensive test plan with 10 scenarios
4. **QUICK_START_TESTING.md** - This document

---

## Next Steps

1. **Test:** Run `sudo ./install.sh.new`
2. **Review:** Check `/tmp/xrpl-monitor-install-*.log`
3. **Verify:** Confirm dashboard is accessible
4. **Deploy:** Replace old installer if test succeeds
5. **Commit:** Git commit the improved version

---

## Questions?

- **Detailed analysis:** See `INSTALLATION_IMPROVEMENTS_SUMMARY.md`
- **Test procedures:** See `docs/INSTALLATION_TEST_PLAN.md`
- **Installation guide:** See `docs/FULL_INSTALL_GUIDE.md`

---

**Ready to test!** 🚀
