# Claude Code Project Context - XRPL Validator Dashboard v3.0

## ⛔ #1 HARD RULE: NEVER PUSH TO GA REPO

**THIS IS THE PRIMARY RULE - NEVER FORGET IT!**

**NEVER commit or push from this dev repo to the public GA repo.**

| Action | Allowed? |
|--------|----------|
| Pull FROM GA repo → v3 dev repo | ✅ YES |
| Push TO GA repo from v3 dev repo | ❌ **NEVER** |

**Why?**
- The GA repo has clean history (no Claude attribution, no dev artifacts)
- Updates to GA repo happen ONLY through the controlled release process
- This dev repo contains `.claude/`, credentials, and full dev history

**Sync command (pull FROM GA only):**
```bash
git fetch ga && git merge ga/main
```

**The `ga` remote points to:** `https://github.com/realgrapedrop/xrpl-validator-dashboard.git`

---

## ⛔ #2 HARD RULE: NO CLAUDE ATTRIBUTION IN PUBLIC REPO

**The public repo `realgrapedrop/xrpl-validator-dashboard` must NEVER contain Claude attribution.**

For ALL commits to the public GA repo (during release process):
- ❌ NO `Co-Authored-By: Claude <noreply@anthropic.com>`
- ❌ NO `🤖 Generated with Claude Code` footer
- ❌ NO references to Claude in commit messages
- ✅ Clean, professional commit messages only

**Example commit for public repo:**
```bash
git commit -m "Add feature X for Y"
```

**Repos:**
- `xrpl-validator-dashboard` (PUBLIC) - **NO Claude attribution EVER, NO direct pushes from dev**
- `xrpl-validator-dashboard-v3` (PRIVATE) - Claude attribution OK, active development here

**BEFORE EVERY COMMIT: Check which repo you're in!**

---

## ⛔ CRITICAL: CONTAINER SAFETY RULES

**v3 XRPL Validator Monitor dashboard containers are ALL prefixed with `xrpl-monitor-`**

Examples of SAFE containers (OK to modify/restart):
- `xrpl-monitor-collector`
- `xrpl-monitor-grafana`
- `xrpl-monitor-victoria`
- `xrpl-monitor-vmagent`
- `xrpl-monitor-state-exporter`
- `xrpl-monitor-uptime-exporter`
- `xrpl-monitor-node-exporter`
- `xrpl-monitor-autoheal`

**DO NOT touch ANY other containers** - they may be PRODUCTION systems:
- `rippledvalidator` - PRODUCTION validator node
- Any container without `xrpl-monitor-` prefix

**Before ANY docker command, verify you are targeting the correct container!**

---

## 🏷️ GIT TAGS FOR STABLE BACKUPS (CRITICAL RULE)

**Use git tags to create "last known good" snapshots instead of file-based backups.**

Since we work on TWO machines (Ubuntu local and OCI Compute), git tags ensure both machines have access to stable recovery points through GitHub.

### Creating a Stable Tag (Do this after major milestones):
```bash
# Create annotated tag with description
git tag -a v3.0-stable-YYYYMMDD -m "Description of what's stable"
git push origin v3.0-stable-YYYYMMDD

# Example:
git tag -a v3.0-stable-20251130 -m "Stable install/uninstall with port conflict detection"
git push origin v3.0-stable-20251130
```

### Recovery Commands:
```bash
# List all tags
git tag -l

# See what changed since a tag
git diff v3.0-stable-20251130..main

# Restore a single file from a tag
git checkout v3.0-stable-20251130 -- install.sh

# Restore multiple files
git checkout v3.0-stable-20251130 -- install.sh uninstall.sh docker-compose.yml

# Restore entire directory from a tag
git checkout v3.0-stable-20251130 -- docs/

# View a file from tag without restoring
git show v3.0-stable-20251130:install.sh
```

### When to Create Tags:
- ✅ After install/uninstall scripts are tested and working
- ✅ After major feature completion
- ✅ Before risky refactoring
- ✅ When user says "this is stable, let's backup"

### Current Stable Tags:
| Tag | Date | Description |
|-----|------|-------------|
| `v3.0-stable-20251130` | 2025-11-30 | Stable install/uninstall with port conflict detection, all docs updated |
| `v3.0-stable-alerts-tested` | 2025-11-30 | All 14 alert rules tested with email notifications (firing + resolved) |

**ALWAYS create a tag when the user requests a "last known good backup"!**

---

## 📂 WHY `.claude/` IS COMMITTED TO GITHUB

**This `.claude/` directory is intentionally committed to the private GitHub repo.**

**Reasons:**
1. **Private repo** - This GitHub repo is private and will remain private. When GA (General Availability), a NEW public repo will be created with only relevant files (no history, no credentials, no `.claude/`).

2. **Multi-machine development** - We work on TWO machines:
   - **Ubuntu (local)** - Has PRODUCTION `rippledvalidator` - NEVER restart/test here
   - **OCI Compute (ubuntu@64.181.206.190)** - Test environment - safe to bounce rippled

3. **Context sync** - By committing `.claude/`, Claude maintains full context on BOTH machines when pulling from GitHub. This prevents losing important project history, known fixes, and critical rules.

**ALWAYS commit `.claude/` changes** when making significant updates to project context.

---

## 🚀 GA RELEASE PROCESS (CRITICAL)

**When ready for General Availability, follow this EXACT process:**

> **IMPORTANT:** The public repo will be named `xrpl-validator-dashboard` (NOT `xrpl-validator-dashboard-v3`).
> All docs referencing the repo URL must be updated before GA release.

### Step 1: Nuke Current Private Repo
```bash
# Local machine
rm -rf /home/grapedrop/projects/xrpl-validator-dashboard

# GitHub - delete repo via web UI or:
gh repo delete realgrapedrop/xrpl-validator-dashboard --yes
```

### Step 2: Create Fresh Public Repo
```bash
# Create new public repo (same name, NO history)
gh repo create realgrapedrop/xrpl-validator-dashboard --public --description "Real-time monitoring dashboard for XRPL validator nodes"

# Clone fresh
cd /home/grapedrop/projects
git clone https://github.com/realgrapedrop/xrpl-validator-dashboard.git
```

### Step 3: Copy GA Files Only
Copy from v3 dev repo, EXCLUDING:
- `.claude/` - Claude context (credentials, dev notes)
- `docs/dev/` - Internal research/dev docs
- `_backup-dashboards/` - Backup files
- `.baseline` - Dev baseline
- `prepare-ga-release.sh` - Internal script
- `*.backup*` - All backup files
- `venv/` - Python virtual environment
- `logs/` - Runtime logs
- `data/` - Runtime data
- `.env` - User config (only `.env.example` ships)

### Step 4: Update .gitignore for Public Repo
Add to `.gitignore`:
```
# Development files (not for public repo)
.claude/
docs/dev/
_backup-dashboards/
.baseline
prepare-ga-release.sh
```

### Step 5: ⛔ HARD RULE - No Claude Attribution
**Claude must NOT appear as a contributor in the public repo.**

For ALL commits to the public repo:
- ❌ NO `Co-Authored-By: Claude <noreply@anthropic.com>`
- ❌ NO `🤖 Generated with Claude Code` footer
- ✅ Clean commit messages only

Example commit format for public repo:
```bash
git commit -m "Add real-time WebSocket monitoring for validator state"
```

### Step 6: Push and Announce
```bash
git add .
git commit -m "Initial release v3.0.0 - Real-time XRPL validator monitoring"
git push origin main
git tag -a v3.0.0 -m "XRPL Monitor v3.0.0 - GA Release"
git push origin v3.0.0
```

Announce on X (Twitter) that v3.0 XRPL Monitor Dashboard is LIVE.

### GA Checklist
- [ ] All tests passing on OCI Compute
- [ ] Documentation complete and reviewed
- [ ] **Update all repo URLs** from `xrpl-validator-dashboard-v3` to `xrpl-validator-dashboard`
- [ ] Private repo nuked (local + GitHub)
- [ ] Fresh public repo created (`xrpl-validator-dashboard`)
- [ ] Only GA files copied (no dev artifacts)
- [ ] `.gitignore` updated for public repo
- [ ] **NO Claude attribution in any commits**
- [ ] v3.0.0 tag created
- [ ] Announced on X

---

## 📚 DOCUMENTATION STRUCTURE

**Start here** for quick context, then dive deeper as needed:

### Claude Context Files (`.claude/`)
1. **`.claude/README.md`** (this file) - Quick start guide
   - Essential context for immediate work
   - GitHub credentials
   - Critical rules and guidelines

2. **`.claude/PROJECT.md`** (64KB) - Detailed project tracker
   - Complete development history
   - **Known fixes and solutions (WHAT WORKED)**
   - **Failed approaches (WHAT DIDN'T WORK)** - Prevent repeating mistakes!
   - Extensive technical documentation

3. **`.claude/PRODUCTION-DEPLOYMENT-PLAN.md`** (29KB) - Deployment planning
   - Production deployment procedures
   - Rollout strategies

### Developer/Research Documentation (`docs/dev/`)
**IMPORTANT:** For any research or development work, check `docs/dev/` first!

This directory contains 37 internal documents including:
- **Research notes** - V3 planning, architecture analysis, API research
- **Metrics analysis** - Gap analysis, comparison tables
- **Development notes** - Status tracking, test plans, installer requirements
- **Historical docs** - Changelogs, performance reports, validation tracking

Key files to check before implementing new features:
- `docs/dev/V3_PLANNING_PROJECT.md` - Original v3 architecture decisions
- `docs/dev/METRICS_GAP_ANALYSIS.md` - Metrics coverage analysis
- `docs/dev/WEBSOCKET_VS_HTTP_ANALYSIS.md` - API design decisions
- `docs/dev/XRPL_API_COMPLETE_REFERENCE.md` - rippled API reference

### User-Facing Documentation (`docs/`)
- 15 GA end-user documents (installation, alerts, metrics, FAQ, etc.)
- These will be copied to the public repo at GA

---

## 🔐 SENSITIVE INFORMATION - DO NOT COMMIT
This file is gitignored and contains sensitive credentials and project context.

---

# GitHub Credentials

**Username:** realgrapedrop
**PAT:** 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

**Usage Examples:**
```bash
# Clone with authentication
git clone https://realgrapedrop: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@github.com/realgrapedrop/repo-name.git

# Set remote URL with authentication
git remote set-url origin https://realgrapedrop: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@github.com/realgrapedrop/xrpl-validator-dashboard-v3.git

# Use with gh CLI
gh auth login --with-token <<< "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"

# Pull changes with authentication (if needed)
git pull https://realgrapedrop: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@github.com/realgrapedrop/xrpl-validator-dashboard-v3.git main
```

# Grafana Credentials

**IMPORTANT - Try passwords in this order:**
1. **First try:** admin/admin (fresh install)
2. **Second try:** admin/admin2 (after password change)

These are the ONLY passwords used in development. Do not use any other passwords.

**URLs:**
- Local: http://localhost:3000 (default) or http://localhost:3003
- OCI Compute: http://64.181.206.190:3000

**API Access Examples:**
```bash
# Try admin/admin first, then admin/admin2
curl -s -u admin:admin http://localhost:3000/api/search?type=dash-db
curl -s -u admin:admin2 http://localhost:3000/api/search?type=dash-db
```

---

# CRITICAL: Reference Documentation

**For detailed history and solutions, see `.claude/PROJECT.md`**

The PROJECT.md file contains:
- Known issues and their solutions (prevent repeated mistakes)
- Architecture decisions and constraints
- Recent fixes and why they were needed
- Critical development rules
- Testing procedures
- Common pitfalls and gotchas

---

# Quick Reference

## Project Overview
- **Name:** XRPL Validator Dashboard v3.0
- **Code Name:** XRPL Monitor
- **Directory:** `/home/grapedrop/projects/xrpl-validator-dashboard-v3/`
- **Status:** Production-ready, optimizing restart monitoring

## Recent Work (2025-12-04)
**GA Readiness - Final Testing on OCI Compute**

### Session Summary
All core GA items complete. Tested on OCI Compute with Docker rippled (`rippled-docker-test`).

### Completed Today:
1. **Webhook Alerts Tested**
   - Tested with Pipedream (free webhook service)
   - Firing + resolved notifications verified
   - ALERTS.md restructured with "How Grafana Alerts Work" section
   - Pipedream tutorial added for new users

2. **Data Collection Panel Fix**
   - Fixed `noValue` to show "Data Collection: Waiting" (was just "Waiting")
   - Label now always visible regardless of state

3. **Docker Volume Path Detection**
   - Installer now auto-detects Docker volume path for rippled data
   - Ledger DB and NuDB panels work with Docker rippled
   - Path: `/var/lib/docker/volumes/<volume-name>/_data`

4. **Install/Uninstall Verified**
   - Clean uninstall and reinstall tested
   - Docker volume detection confirmed working

### GA Status:
- ✅ All core functionality tested and working
- ✅ Email alerts (Gmail SMTP)
- ✅ Webhook alerts (Pipedream tested)
- ✅ Docker rippled support (volume detection)
- 📝 Only remaining: Documentation cleanup (prepare-ga-release.sh)

### Test Environment:
- **Machine:** OCI Compute (ubuntu@64.181.206.190)
- **rippled:** Docker container `rippled-docker-test`
- **Volume:** `/var/lib/docker/volumes/rippled-docker_rippled-data/_data`

## Key Files
- `.claude/PROJECT.md` - **Detailed documentation** - Complete project tracker
- `src/monitor/http_poller.py` - HTTP polling with optimized retry logic
- `src/handlers/server_handler.py` - Server state tracking
- `docker-compose.yml` - Service configuration
- `Dockerfile` - Python monitor container

## Critical Rules (from PROJECT.md)
1. ⛔ **NEVER TOUCH `rippledvalidator` CONTAINER ON LOCAL MACHINE - THIS IS PRODUCTION!**
2. ⛔ NEVER restart, stop, or modify the `rippledvalidator` container
3. ⛔ NEVER touch v2.0 production
4. ✅ Safe to modify: dashboard containers (collector, grafana, victoria-metrics, etc.)
5. ✅ Test environment: OCI compute (ubuntu@64.181.206.190) - safe to restart rippled here
6. ⚠️ **ASK BEFORE ANY MAJOR OPERATION** (most important!)
7. 💾 **ALWAYS backup before destructive operations**
8. 📦 Regular GitHub backups
9. 📝 Maintain PROJECT.md after each milestone

## Common Issues (See PROJECT.md for Full List)
- **Pubkey Panel showing "1"**: See Fix 1 in PROJECT.md
- **CPU clipped at 100%**: See Fix 2 in PROJECT.md
- **vmagent DNS failures**: See Fix 4 in PROJECT.md
- **Validation counts reset**: See Fix 6 in PROJECT.md
- **Dashboard state delays during restart**: Recent fix (2025-11-25)

## Development Workflow
1. **Check `.claude/PROJECT.md`** for known issues/solutions and failed approaches
2. **Check `docs/dev/`** for related research, analysis, or prior work
3. Plan task, use TodoWrite for multi-step tasks
4. Ask questions if unclear (AskUserQuestion)
5. Implement changes
6. Test thoroughly
7. **Document in PROJECT.md** if new issue/solution (include what DIDN'T work!)
8. Commit with descriptive message
9. Push to GitHub

## Testing Restart Monitoring
```bash
# On OCI compute:
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190

# Monitor in real-time (2s intervals)
# See monitoring scripts in previous conversations

# Expected behavior after fix:
# - rippled goes OFFLINE
# - Dashboard updates to "connected" within 10-15 seconds (was 52s)
# - Dashboard updates to "syncing" within normal polling interval
```

## Environment

### OCI Compute (Test Environment) ✅ SAFE FOR TESTING
- **Host:** ubuntu@64.181.206.190
- **Path:** `/home/ubuntu/xrpl-validator-dashboard-v3/`
- **rippled:** Native installation (NOT Docker)
  - WebSocket: ws://localhost:6006
  - HTTP: http://localhost:5005
- **rippled Control:** ✅ **OK to stop, restart, start** - this is a test environment
  ```bash
  sudo systemctl stop rippled
  sudo systemctl start rippled
  sudo systemctl restart rippled
  sudo systemctl status rippled
  ```
- **Dashboard containers:** Safe to modify/rebuild
  - Collector: `xrpl-monitor-collector`
  - Grafana: `xrpl-monitor-grafana` (Port 3000)
  - VictoriaMetrics: `xrpl-monitor-victoria` (localhost:8428)

### Ubuntu Local Machine (Development + Production Validator) ⛔ PRODUCTION
- **Path:** `/home/grapedrop/projects/xrpl-validator-dashboard-v3/`
- **rippled:** Docker container `rippledvalidator` ⛔ **PRODUCTION - DO NOT TOUCH**
  - ⛔ **DO NOT stop, restart, or start unless explicitly asked by user**
  - WebSocket: ws://localhost:6006
  - HTTP: http://localhost:5005
- **Dashboard containers:** Safe to modify/rebuild
  - Collector: `xrpl-monitor-collector`
  - Grafana: `xrpl-monitor-grafana` (Port 3003)
  - VictoriaMetrics: `xrpl-monitor-victoria` (localhost:8428)

### GitHub
- **Repo:** https://github.com/realgrapedrop/xrpl-validator-dashboard-v3
- **Latest commit:** `ffe149e` - HTTP polling retry optimization
- **Credentials:** See section above

---

# CRITICAL DISASTER RECOVERY GUIDELINES

## ⚠️ STOP AND READ THIS BEFORE MAKING ANY CHANGES

This section exists because of a disaster on Nov 24, 2025 where a simple fix cascaded into breaking the entire dashboard due to:
- Not checking for shell environment variable overrides
- Not understanding the original working configuration
- Making changes without user approval
- No rollback plan

---

## MANDATORY PRE-CHANGE CHECKLIST

### 1. Check Shell Environment Variables FIRST
```bash
# ALWAYS run this before any docker compose commands
env | grep -E "VICTORIA|DOCKER_GID|RIPPLED|LOG_LEVEL"
```
If ANY variables are set, they will OVERRIDE the .env file. Either:
- `unset` them before running docker commands
- Or be aware they will take precedence

### 2. Understand Current Working State
Before changing ANYTHING:
```bash
# Document current container status
docker ps --filter name=xrpl-monitor --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Document current config
head -40 docker-compose.yml
cat .env
cat config/grafana/provisioning/datasources/victoriametrics.yaml
cat config/vmagent/scrape.yml
```

### 3. Check Last Known Good Backup
```bash
ls -la /home/grapedrop/backups/
# Compare current config with backup before making changes
diff docker-compose.yml /home/grapedrop/backups/counter-fix-complete-20251118-192030/docker-compose.yml
```

### 4. GET USER APPROVAL
- Summarize what you plan to change
- Explain WHY
- List potential impacts
- Wait for explicit approval before proceeding

---

## NETWORK ARCHITECTURE (DO NOT CHANGE WITHOUT APPROVAL)

```
┌─────────────────────────────────────────────────────────────────┐
│                        HOST NETWORK                              │
│                                                                  │
│  node-exporter:9103  uptime-exporter:9102  collector:8090       │
│         │                    │                   │               │
│         └────────────────────┼───────────────────┘               │
│                              │                                   │
│                         vmagent ──── localhost:8428 ────┐        │
│                                                         │        │
└─────────────────────────────────────────────────────────┼────────┘
                                                          │
                              Port mapping 8428:8428      │
                                                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                 BRIDGE NETWORK (xrpl-monitor-network)            │
│                                                                  │
│   VictoriaMetrics:8428 ◄──── Grafana (victoria-metrics:8428)    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### Why This Design:
- **Bridge network**: VictoriaMetrics + Grafana (isolated, use container DNS)
- **Host network**: node-exporter, uptime-exporter, collector, vmagent (need host/rippled access)
- **Port mapping 8428:8428**: Allows host-network services to reach Victoria via localhost

### NEVER:
- Change VictoriaMetrics to host network mode
- Use hardcoded IPs like 172.17.0.1 in Grafana datasource
- Change ports without updating ALL dependent configs

---

## CRITICAL CONFIGURATION VALUES

| Config File | Setting | Correct Value | Why |
|-------------|---------|---------------|-----|
| docker-compose.yml | Victoria ports | `8428:8428` | Consistent port, no confusion |
| docker-compose.yml | Victoria network | `xrpl-monitor-network` | Bridge for Grafana DNS |
| docker-compose.yml | node-exporter port | `:9103` | Must match scrape.yml |
| .env | VICTORIA_METRICS_URL | `http://localhost:8428` | Host network services |
| .env | DOCKER_GID | `984` (check with `stat -c '%g' /var/run/docker.sock`) | Docker socket access |
| victoriametrics.yaml | url | `http://victoria-metrics:8428` | Container DNS name |
| scrape.yml | node-exporter target | `localhost:9103` | Match node-exporter port |

---

## ROLLBACK PROCEDURE

If something breaks:

### 1. Don't Panic - Don't Make More Changes
Stop and assess before making additional "fixes"

### 2. Check Backup
```bash
ls /home/grapedrop/backups/counter-fix-complete-20251118-192030/
```

### 3. Restore Specific Files (NOT entire backup)
```bash
# Only restore config files, NOT src/ (contains code fixes)
cp /home/grapedrop/backups/counter-fix-complete-20251118-192030/docker-compose.yml .
cp /home/grapedrop/backups/counter-fix-complete-20251118-192030/config/grafana/provisioning/datasources/victoriametrics.yaml config/grafana/provisioning/datasources/
cp /home/grapedrop/backups/counter-fix-complete-20251118-192030/config/vmagent/scrape.yml config/vmagent/
```

### 4. Recreate Containers
```bash
unset VICTORIA_METRICS_URL DOCKER_GID  # Clear shell overrides
docker compose up -d --force-recreate
```

---

## COMMON PITFALLS

### Shell Environment Overrides
```bash
# BAD: Shell variable overrides .env
export VICTORIA_METRICS_URL=http://localhost:8428
docker compose up -d  # Uses shell value, ignores .env

# GOOD: Unset first or use explicit env file
unset VICTORIA_METRICS_URL
docker compose up -d
```

### docker compose restart vs recreate
```bash
# BAD: Doesn't pick up config/image changes
docker compose restart collector

# GOOD: Picks up all changes
docker compose up -d collector --force-recreate
```

### Grafana Volume Reset
- NEVER delete grafana volume unless absolutely necessary
- It contains dashboard customizations, alert rules, etc.
- If datasource needs fixing, update the provisioning file and restart

---

## GRAFANA DASHBOARD BEST PRACTICES

### Datasource UID Requirements (CRITICAL)

**For PROVISIONED dashboards (our setup), use hardcoded UIDs that match datasource.yml:**

| Datasource | UID in dashboard | Defined in datasource.yml |
|------------|------------------|---------------------------|
| VictoriaMetrics | `victoria` | `uid: victoria` |
| StateExporter | `state-exporter` | `uid: state-exporter` |

**WHY NOT `${DS_VICTORIAMETRICS}`?**
- `${DS_VICTORIAMETRICS}` is a Grafana template variable that only works for **imported** dashboards
- For **provisioned** dashboards, Grafana doesn't resolve these variables
- Using `${DS_VICTORIAMETRICS}` in provisioned dashboards causes "No data" errors

### Check Dashboard Datasource UIDs
```bash
# Verify datasource UIDs match what's in datasource.yml
curl -s -u 'admin:admin2' 'http://localhost:3000/api/dashboards/uid/xrpl-validator-monitor-full' | \
  jq '[.dashboard.panels[].targets[]?.datasource.uid // empty] | unique'

# Expected output: ["victoria", "state-exporter"] (hardcoded UIDs, NOT ${DS_...} variables)
```

### When Modifying Dashboard Panels
1. Use `victoria` for VictoriaMetrics datasource UID
2. Use `state-exporter` for StateExporter datasource UID
3. Use `$node`, `$job`, `$nodename` variables in queries (these ARE resolved)
4. After changes, verify UIDs are correct (not template variables)

### Common Mistake: Monitor Component Health Broken
If "Monitor Component Health" panels show "No data":
- **Cause**: Datasource UID is `${DS_VICTORIAMETRICS}` instead of `victoria`
- **Fix**: Replace all `${DS_VICTORIAMETRICS}` with `victoria` in dashboard JSON

---

## BEFORE COMMITTING CHANGES

1. Verify all containers are healthy:
   ```bash
   docker ps --filter name=xrpl-monitor
   ```

2. Verify metrics are flowing:
   ```bash
   curl -s "http://localhost:8428/api/v1/query?query=up" | jq '.data.result'
   curl -s "http://localhost:8428/api/v1/query?query=xrpl_validation_agreements_24h" | jq '.data.result[0].value[1]'
   curl -s "http://localhost:8428/api/v1/query?query=node_load1" | jq '.data.result[0].value[1]'
   ```

3. Verify Grafana datasource works:
   ```bash
   curl -s -u 'admin:PASSWORD' "http://localhost:3004/api/datasources/proxy/uid/victoria/api/v1/query?query=up"
   ```

4. Get user confirmation that dashboard looks correct

---

## EMERGENCY CONTACTS / RESOURCES

- Backup location: `/home/grapedrop/backups/`
- Last known good backup: `counter-fix-complete-20251118-192030`
- Git history: `git log --oneline -20`
- Revert to commit: `git checkout <commit> -- <file>`

---

## Notes for Claude Code Sessions

### On Session Start
1. Read `.claude/PROJECT.md` to understand current project state
2. Review recent commits: `git log --oneline -5`
3. Check for running background processes
4. Ask user for current task if unclear

### Before Any Code Change
1. **Check `.claude/PROJECT.md`** - Look for similar issues in "Known Fixes" section
2. **Check `docs/dev/`** - Search for related research or prior analysis
3. Understand why previous solution was chosen
4. **Don't repeat known mistakes** - Check "Attempted Fixes (What DIDN'T Work)" sections

### When Adding New Fixes
1. Update PROJECT.md "Known Fixes & Solutions" section
2. Include root cause analysis
3. **Document what DIDN'T work** - Save future sessions from repeating failures
4. Provide verification commands
5. Document why this approach was chosen over alternatives

### Deployment Process
1. Test locally first
2. Use scp to copy to OCI compute
3. Rebuild Docker container: `docker compose up -d --build collector`
4. Verify logs: `docker compose logs -f collector`
5. Monitor metrics in Grafana

### Update Process (for users)
Users update their installation in two steps:
```bash
# Step 1: Pull latest code (user can see what changed)
git pull

# Step 2: Run management console and select option 10
./manage.sh
# → Select "10) Update Dashboard (after git pull)"
```

The update (option 10) will:
1. Ask user to confirm they ran `git pull`
2. Regenerate `scrape.yml` from template using their `.env` port settings
3. Regenerate `datasource.yml` from template using their `.env` port settings
4. Rebuild containers with code changes
5. Restart all services
6. Verify health

**Why menu-driven?** Technical users prefer to run `git pull` manually so they can see what files changed before applying updates.

**Key files for updates:**
- `docs/INSTALL_GUIDE.md` - User guide for installation, operations, and updates
- `.claude/CHANGE-CHECKLIST.md` - Developer checklist (includes port architecture)
- `config/vmagent/scrape.yml.template` - Template for scrape config (ports are placeholders)
- `config/vmagent/scrape.yml` - Generated file (gitignored, never edit directly)
- `config/grafana/provisioning/datasources/datasource.yml.template` - Template for datasources
- `config/grafana/provisioning/datasources/datasource.yml` - Generated file (gitignored)

---

**Last Updated:** 2025-12-04
**Current Focus:**
- ✅ **GA READY** - All core functionality tested and working
- ✅ Webhook alerts tested (Pipedream) + ALERTS.md documentation
- ✅ Docker rippled support with volume path auto-detection
- ✅ Data Collection panel label fix
- 📝 Only remaining: Documentation cleanup (`prepare-ga-release.sh`)
- Remember: ⛔ NEVER touch `rippledvalidator` container on local machine

**Recent Session (2025-12-04) - OCI Compute:**
1. Tested webhook alerts with Pipedream (free service)
2. Restructured ALERTS.md with "How Grafana Alerts Work" section
3. Fixed Data Collection panel noValue to include label
4. Added Docker volume path detection to installer
5. Verified install/uninstall cycle with Docker rippled
6. All 14 alert rules + email + webhook working

**Next Steps for GA:**
1. Run `prepare-ga-release.sh` to clean dev artifacts
2. Final README review
3. Create public repo (without `.claude/`, credentials, history)
