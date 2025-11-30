# Change Checklist - MANDATORY Before Committing

**PURPOSE:** Ensure every change results in a working install/update for users who run `git clone` or `git pull`.

## The Golden Rule

> **If a user clones this repo and runs `./install.sh`, everything MUST work.**
> **If a user pulls updates and restarts containers, everything MUST work.**

---

## Pre-Commit Checklist

Before EVERY commit, verify ALL applicable items:

### 1. Dashboard Changes

When modifying dashboard panels, queries, or settings:

- [ ] **Main dashboard updated:** `config/grafana/provisioning/dashboards/xrpl-validator-main.json`
- [ ] **Template updated:** `config/grafana/provisioning/dashboards/xrpl-validator-main.json.template`
- [ ] **Both files are identical** (or template has correct placeholders)
- [ ] Datasource UIDs are hardcoded (`victoria`, `state-exporter`) - NOT template variables like `${DS_VICTORIAMETRICS}`
- [ ] All `noValue` settings use consistent values (typically `-` for missing data)

**Verification command:**
```bash
# Check files are in sync (should show no diff or only expected placeholder differences)
diff config/grafana/provisioning/dashboards/xrpl-validator-main.json \
     config/grafana/provisioning/dashboards/xrpl-validator-main.json.template

# After dashboard changes, ALWAYS sync template:
cp config/grafana/provisioning/dashboards/xrpl-validator-main.json \
   config/grafana/provisioning/dashboards/xrpl-validator-main.json.template
```

### 2. Alert Rule Changes

When modifying alert rules:

- [ ] **Alert rules file updated:** `config/grafana/provisioning/alerting/alert-rules.yaml`
- [ ] Alert expressions use correct datasource UIDs
- [ ] Thresholds are appropriate for production use
- [ ] Documentation updated if alert behavior changes: `docs/ALERTS.md`

### 3. Docker/Container Changes

When modifying container configuration:

- [ ] **docker-compose.yml** updated
- [ ] **docker-compose.yml.template** updated (if exists)
- [ ] **.env.example** updated with any new environment variables
- [ ] **install.sh** handles new configuration
- [ ] **uninstall.sh** cleans up new resources

### 4. Python Code Changes

When modifying collector, exporters, or other Python code:

- [ ] **Source files updated:** `src/`
- [ ] **Dockerfile** updated if dependencies change
- [ ] **requirements.txt** updated if new packages added
- [ ] Container rebuild tested: `docker compose up -d --build <service>`

### 5. Configuration File Changes

When modifying any config files:

- [ ] **Config file updated:** `config/...`
- [ ] **Template version updated** (if template exists)
- [ ] **install.sh** copies/processes the config correctly
- [ ] Existing installations can update without breaking

### 6. Documentation Changes

When behavior changes:

- [ ] **User docs updated:** `docs/`
- [ ] **Claude context updated:** `.claude/` (if affects development process)
- [ ] **README.md** updated (if user-facing)

---

## File Pairs That Must Stay In Sync

| Active File | Template/Example | Notes |
|-------------|------------------|-------|
| `config/grafana/provisioning/dashboards/xrpl-validator-main.json` | `xrpl-validator-main.json.template` | Dashboard definition |
| `.env` | `.env.example` | Environment variables |
| `config/vmagent/scrape.yml` | `scrape.yml.template` | Generated from template - DO NOT edit scrape.yml directly |
| `config/grafana/provisioning/datasources/victoriametrics.yaml` | Template in install.sh | Datasource config |

## Port Configuration Architecture

**IMPORTANT:** All ports are now configurable via `.env` file.

### How It Works:
1. `docker-compose.yml` uses environment variables with defaults: `${GRAFANA_PORT:-3000}`
2. `config/vmagent/scrape.yml.template` uses placeholders: `${NODE_EXPORTER_PORT}`
3. `./manage.sh update` regenerates `scrape.yml` from template using `envsubst`
4. User's `.env` file is gitignored - their port customizations are never overwritten

### Port Variables:
| Variable | Default | Used By |
|----------|---------|---------|
| `GRAFANA_PORT` | 3000 | Grafana web UI |
| `VICTORIA_METRICS_PORT` | 8428 | VictoriaMetrics, collector, vmagent |
| `COLLECTOR_PORT` | 8090 | Collector health endpoint |
| `VMAGENT_PORT` | 8427 | vmagent |
| `NODE_EXPORTER_PORT` | 9100 | Node exporter, scrape.yml |
| `UPTIME_EXPORTER_PORT` | 9101 | Uptime exporter, scrape.yml |
| `STATE_EXPORTER_PORT` | 9102 | State exporter, scrape.yml |

### When Changing Port-Related Code:
- [ ] Update `docker-compose.yml` to use `${VAR:-default}` syntax
- [ ] Update `config/vmagent/scrape.yml.template` (NOT scrape.yml!)
- [ ] Update `.env.example` with the new variable and documentation
- [ ] Update `manage.sh update_services()` to export the variable with default
- [ ] Test that `./manage.sh update` regenerates scrape.yml correctly

---

## Common Mistakes to Avoid

### 1. Forgetting the Template
**WRONG:** Edit `xrpl-validator-main.json` only
**RIGHT:** Edit both `.json` and `.json.template`, or copy after editing

### 2. Using Grafana Template Variables in Provisioned Dashboards
**WRONG:** `"uid": "${DS_VICTORIAMETRICS}"`
**RIGHT:** `"uid": "victoria"`

### 3. Testing Only on Running System
**WRONG:** Make changes, restart Grafana, see it works, commit
**RIGHT:** Also verify a fresh install would work (check templates, install.sh)

### 4. Inconsistent noValue Settings
**WRONG:** Mix of "Unknown", "N/A", "-", "waiting" without reason
**RIGHT:** Use "-" for most panels, "waiting" only for accumulating metrics

### 5. Hardcoding Environment-Specific Values
**WRONG:** Hardcode `localhost:5005` in committed files
**RIGHT:** Use environment variables or template placeholders

---

## Quick Sync Commands

```bash
# Sync dashboard to template
cp config/grafana/provisioning/dashboards/xrpl-validator-main.json \
   config/grafana/provisioning/dashboards/xrpl-validator-main.json.template

# Verify no "Unknown" or "N/A" leaked in
grep -c '"noValue": "Unknown"' config/grafana/provisioning/dashboards/*.json*
grep -c '"noValue": "N/A"' config/grafana/provisioning/dashboards/*.json*

# Check datasource UIDs are correct (should show victoria and state-exporter only)
grep -o '"uid": "[^"]*"' config/grafana/provisioning/dashboards/xrpl-validator-main.json | sort -u

# Full pre-commit check
./scripts/pre-commit-check.sh  # TODO: Create this script
```

---

## Post-Commit Verification

After pushing changes, verify on a clean system or mentally trace:

1. User runs `git clone <repo>`
2. User runs `./install.sh`
3. All containers start successfully
4. Dashboard loads with no errors
5. All panels show data (or appropriate "waiting"/"-" messages)
6. Alerts are configured correctly

---

## Recovery from Bad Commits

If a bad commit is pushed:

1. **Don't panic** - identify what's broken
2. **Check templates** - are they in sync with active files?
3. **Use git tags** to restore known-good state:
   ```bash
   # List stable tags
   git tag -l | grep stable

   # Restore specific file from tag
   git checkout v3.0-stable-20251130 -- config/grafana/provisioning/dashboards/
   ```
4. **Fix and commit** with clear message about what was corrected
5. **Update this checklist** if new failure mode discovered

---

## For Claude Code Sessions

**BEFORE making any dashboard/config changes:**
1. Read this checklist
2. Identify which file pairs need updating
3. Make changes to ALL required files
4. Verify with sync commands above

**BEFORE committing:**
1. Run through applicable checklist items
2. Explicitly verify templates are updated
3. State in commit message what was updated

---

**Last Updated:** 2025-11-30
**Created After:** Dashboard template sync failure incident
