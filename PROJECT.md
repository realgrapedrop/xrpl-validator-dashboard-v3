# XRPL Validator Dashboard v3.0 - Project Notes

## Critical Design Decisions

### Dashboard Provisioning Architecture (Nov 15, 2025)

**Problem:** Grafana dashboard provisioning was causing persistent lock-out issues preventing users from saving dashboard changes.

**Root Cause:**
- Grafana provisioning continuously syncs dashboards from JSON files
- When `allowUiUpdates: false`, users cannot save changes
- Even with `allowUiUpdates: true`, provisioning can interfere with saves
- This created frustration during development and customization

**Solution Implemented:**
1. **Disabled file-based provisioning entirely**
   - `config/grafana/provisioning/dashboards/dashboards.yaml` now contains only comments
   - No active provisioning configuration

2. **API-based one-time import**
   - Installer imports dashboard via Grafana API during initial setup
   - Dashboard lives in Grafana's database only
   - File: `xrpl-validator-main.json.template` (source template for fresh installs)

3. **User workflow:**
   - Edit dashboard directly in Grafana UI
   - Save changes freely - no restrictions
   - Export when ready to update template: Share → Export → Save to file
   - Replace `.template` file and commit to git

**Benefits:**
- ✅ Users have full control during development
- ✅ No provisioning interference
- ✅ Dashboard still version-controlled (via .template file)
- ✅ Fresh installs get the latest template

**Files:**
- `config/grafana/provisioning/dashboards/dashboards.yaml` - Disabled (comments only)
- `config/grafana/provisioning/dashboards/xrpl-validator-main.json.template` - Source template
- `install.sh.new` - Imports dashboard via API (lines 769-786)

### Dashboard Fixes Applied (Nov 15, 2025)

**Pubkey Panel Configuration:**
- **Issue:** Value aligned to left instead of centered on top
- **Fix:**
  - `textMode: "value"` (shows centered value)
  - `orientation: "vertical"` (stacks title above value)
  - Transformation filters: Only `["pubkey_validator"]` (removed time/value fields)
- **Panel ID:** 400
- **Location:** xrpl-validator-main.json.template:1552-1572

**Dashboard Title:**
- **Issue:** Title showing "XRPL Validator Dashboard - opaque"
- **Fix:** Changed to "XRPL Validator Dashboard"
- **Location:** xrpl-validator-main.json.template:~20757

### Collector Rebuild Required

**Issue:** After code changes, metrics stopped appearing in production dashboard

**Root Cause:** Docker image was using cached layers with old code

**Solution:** Always rebuild collector after code changes:
```bash
docker compose down collector
docker compose build collector
docker compose up -d collector
```

**Prevention:** Install process should always build fresh images, not rely on cache

## Important Reminders

### Never Use Provisioning for Development
- Provisioning = production deployment only
- Development = direct Grafana UI editing
- Lock-outs waste massive amounts of time

### Dashboard Export Process
1. Make changes in Grafana UI
2. Export: Share → Export → Save to file
3. Replace: `config/grafana/provisioning/dashboards/xrpl-validator-main.json.template`
4. Commit to git

### Collector Code Changes
- Always rebuild container after modifying Python code
- Don't rely on Docker layer caching
- Verify metrics after rebuild: `curl http://localhost:8428/api/v1/label/__name__/values`
