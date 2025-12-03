# XRPL Validator Dashboard v3.0 - Project Tracker

**Project Code Name:** XRPL Monitor

**Tagline:** *"Your no-frills validator monitoring solution. XRPL Monitor provides real-time monitoring through WebSocket streams and HTTP API, giving you instant visibility into your validator's health and performance."*


**Directory:** `/home/grapedrop/projects/xrpl-validator-dashboard-v3/`

**Started:** 2025-11-09

---

## 🎯 Project Mission

Build a next-generation XRPL validator monitoring system with:
- Real-time WebSocket event streams (0s latency)
- Type-safe Python with xrpl-py official library
- Single VictoriaMetrics database (simplified architecture)
- 92% reduction in HTTP requests
- 100% metric parity with v2.0 + new capabilities
- Unified support for Docker and native rippled

---

## 📋 Critical Rules

1. ⛔ **NEVER touch v2.0 production** (/home/grapedrop/projects/xrpl-validator-dashboard/)
   - No Grafana (port 3000), Prometheus (9090), SQLite, systemd interaction
   - v2.0 must continue running undisturbed

2. ✅ **Test with Docker rippled** (local development)
   - WebSocket: ws://localhost:6006
   - HTTP: http://localhost:5005

3. 🎯 **Unified dashboard design**
   - Single codebase works with both Docker and native rippled
   - Configuration-driven, not code-driven

4. 🔨 **Methodical development**
   - Build → Test → Verify → Debug → Fix → Re-verify → Document → Commit → Next
   - No skipping steps, no "fix it later"

5. ⚠️ **ASK BEFORE ANY MAJOR OPERATION** (MOST IMPORTANT)
   - ALWAYS ask user before: deleting data, clearing databases, modifying production configs, destructive operations
   - Explain: what will be done, why, what could go wrong, what will be lost
   - Wait for explicit approval before proceeding
   - If in doubt, ASK - never assume permission

6. 💾 **ALWAYS backup before destructive operations**
   - Backup databases, configs, and state before any deletion or major change
   - Test backups can be restored
   - Document backup locations

7. 📦 **Regular GitHub backups**
   - Commit working states before risky changes
   - Sync after each component completion
   - Private repo: xrpl-validator-dashboard-v3-dev

8. 📝 **Maintain this document**
   - Update after each milestone
   - Track decisions, blockers, learnings

9. ✨ **Best practices always**
   - Type hints, docstrings, tests
   - Clean code, proper error handling
   - Security-first mindset

10. 👤 **Only realgrapedrop as contributor**
   - All git commits authored by realgrapedrop only
   - AI assistant (Claude) not listed as contributor
   - Keeps project legal/licensing clean and safe

11. 📋 **Document all non-trivial fixes in Issue & Fix Log**
   - When you solve a problem that took >30 minutes to debug
   - ALWAYS document what DIDN'T work (prevent repeating failures)
   - Include root cause analysis (understand WHY it failed)
   - Provide verification commands (prove it works)
   - Reference commit hash and file locations
   - See "Issue & Fix Log" section below for template

---

## 📚 Documentation Methodology

### Public Documentation Structure

Follow this proven three-tier organization for all user-facing documentation:

**Tier 1: Essential Guides** (Most frequently accessed)
- FAQ - Common questions and troubleshooting
- Quick Start - Get up and running fast
- Comparison Guides - vs alternatives/previous versions
- User-focused customization guides

**Tier 2: Configuration & Deployment** (Setup and installation)
- Complete installation guides
- Configuration references
- Deployment scenarios (Docker, native, cloud, etc.)
- Architecture overview
- Integration guides

**Tier 3: Operations & Maintenance** (Day-to-day tasks)
- Backup and restore procedures
- Upgrade guides
- Alert/monitoring configuration
- Performance tuning
- Troubleshooting workflows

**Tier 4: Reference** (Deep technical documentation)
- API/metrics complete reference
- Changelog and release notes
- Technical specifications
- Developer guides (if open for contributions)

### Anti-Redundancy Principles

1. **README.md as Hub** - Keep README concise with highlights, reference deeper docs
2. **Single Source of Truth** - Each topic gets ONE authoritative document
3. **No Duplicate Content** - Cross-reference instead of copying
4. **Flat Structure** - Avoid nested folders (use `/docs/` root, not `/docs/category/subcategory/`)
5. **Every Doc Referenced** - If it's public-facing, link it from README.md
6. **Archive Planning Docs** - Move research/planning docs to `/docs/research/` or `/docs/dev/`

### Documentation Checklist

- [ ] README.md references every public doc in logical sections
- [ ] No redundant content between docs
- [ ] All docs in flat `/docs/` structure (no subfolders except `/docs/dev/` and `/docs/research/`)
- [ ] FAQ summarizes and cross-references (doesn't duplicate)
- [ ] Installation guides don't duplicate prerequisites
- [ ] Comparison docs don't duplicate feature descriptions
- [ ] Each doc has clear, unique purpose

### Example README.md Structure

```markdown
## Documentation

### Essential Guides
- [FAQ](docs/FAQ.md) - Frequently asked questions
- [Quick Start](docs/QUICK_START.md) - 5-minute setup

### Configuration & Deployment
- [Installation Guide](docs/INSTALLATION.md) - Complete setup
- [Configuration Reference](docs/CONFIG.md) - All options
- [Architecture](docs/ARCHITECTURE.md) - System design

### Operations & Maintenance
- [Backup & Restore](docs/BACKUP.md) - Data protection
- [Upgrades](docs/UPGRADE.md) - Version updates
- [Monitoring](docs/MONITORING.md) - Health checks

### Reference
- [API Reference](docs/API.md) - Complete API docs
- [Changelog](docs/CHANGELOG.md) - Version history
```

---

## 🏗️ Current Status

**Phase:** ALL PHASES COMPLETE - Production Validated ✅
**Next Task:** Webhook notification testing, then final release prep
**Last Updated:** 2025-11-30

### Completed ✅

- [x] Project directory structure created
- [x] Git repository initialized (main branch)
- [x] README.md (comprehensive project overview)
- [x] Docker Compose configuration (VictoriaMetrics + Grafana)
- [x] Dockerfile (Python 3.11 monitor container)
- [x] Requirements files (production + dev dependencies)
- [x] Architecture documentation (docs/architecture/OVERVIEW.md)
- [x] Getting started guide (GETTING_STARTED.md)
- [x] Project structure documentation (PROJECT_STRUCTURE.md)
- [x] License (MIT)
- [x] .gitignore (Python + Docker)
- [x] CHANGELOG.md
- [x] Configuration templates (config/config.example.yaml)
- [x] Grafana datasource provisioning (config/grafana/datasources.yaml)
- [x] Package structure (src/ with proper __init__.py files)
- [x] GitHub backup strategy documented
- [x] Claude restart prompt created
- [x] This PROJECT.md file created
- [x] Project code name finalized: XRPL Monitor
- [x] STATUS.md created with comprehensive status

**All Development Phases Complete:**
- [x] Phase 1: VictoriaMetrics Integration (Complete)
- [x] Phase 2: WebSocket Stream Handlers (Complete - 5 streams: ledger, server, peer_status, validations, consensus)
- [x] Phase 3: HTTP Polling & Filesystem Monitoring (Complete - server_info, peers, server_state, db size)
- [x] Phase 4: Multi-Channel Alert Notifications (Complete - 10 rules, 6 notification channels)
- [x] Performance Validation & Optimization (Complete - actual resource usage measured and optimized)

**Dashboard & User Experience Enhancements:**
- [x] Uptime panel format implementation (custom "1d:18h:10m" formatting)
- [x] Dashboard theme system (transparent/opaque variants)
- [x] Cross-platform theme switcher script (Python)
- [x] Backup & restore system (comprehensive scripts + documentation)
- [x] Dashboard naming standardization ("XRPL Validator Dashboard")
- [x] Alert folder organization (consistent naming with "XRPL Validator" prefix)
- [x] Dashboard variable cleanup (removed unused variables)
- [x] Theme documentation with screenshots (DASHBOARD_THEMES.md)
- [x] Backup/restore documentation (BACKUP_RESTORE.md)

**Recent Git commits:**
- `7caeb2a` - Update active dashboard to opaque theme
- `02b30fc` - Clarify browser refresh required after theme switch
- `6a93a7c` - Add cross-platform theme switcher script
- `25207ce` - Rename alert folders and dashboard for consistency
- `fd7b09b` - Fix Uptime panel - show only formatted string
- `274ecec` - Optimize VictoriaMetrics memory usage with resource limits (49% RAM reduction)
- `ac2b71a` - Update docs: Phase 4 complete, multi-channel alerting deployed
- `31f6598` - Add comprehensive webhook notification support

**GitHub Repository:**
- [x] Private repository created: https://github.com/realgrapedrop/xrpl-validator-dashboard-v3
- [x] Remote configured: `origin` → git@github.com:realgrapedrop/xrpl-validator-dashboard-v3.git
- [x] All phases pushed to production

### In Progress 🚧

Nothing currently in progress.

### Remaining v3.0 Tasks ⏭️

**Focus: Making v3.0 "Rock Solid"**

#### Pre-GA Testing Checklist

**1. Alert Testing** ✅ (Priority: HIGH) - COMPLETED 2025-11-30
   - [x] Test all 14 alert rules fire correctly
   - [x] Verify alert notifications reach configured channels (email tested)
   - [x] Test alert resolution (alerts clear when condition resolves)
   - [x] Document alert trigger thresholds and expected behavior
   - **Email Notifications Fully Tested:**
     - [x] All 14 FIRING alerts received via Gmail
     - [x] All 14 RESOLVED alerts received via Gmail
     - [x] SMTP setup documented in docs/ALERTS.md
   - **Alert Rules Tested (all 14 verified on OCI test environment):**
     - [x] Validation Agreement Below 90% (Critical)
     - [x] Validator Not Proposing (Critical)
     - [x] Validator State Unhealthy (Critical)
     - [x] WebSocket Unhealthy (Critical)
     - [x] HTTP RPC Unhealthy (Critical)
     - [x] Peer Count Dropping (Network)
     - [x] Peer Count Critical Drop (Network)
     - [x] Network Connectivity Issues (Network)
     - [x] High IO Latency (Performance)
     - [x] High Load Factor (Performance)
     - [x] Peer Latency Degradation (Performance)
     - [x] Memory Usage Critical (Performance)
     - [x] Disk Space Warning (Performance)
     - [x] Validator CPU High (Performance)
   - **Testing Methodology:**
     - Temporarily lowered thresholds to trigger all alerts
     - Verified emails received for both firing and resolved states
     - Restored production thresholds after testing
     - SMTP credentials NOT committed to git (security)

**1b. Webhook Testing** ⬜ (Priority: HIGH) - NEXT UP
   - [ ] Set up requestbin.com endpoint for testing
   - [ ] Configure Grafana webhook contact point
   - [ ] Test webhook payload delivery
   - [ ] Verify JSON payload structure
   - [ ] Document webhook setup in ALERTS.md
   - **Testing Approach:**
     - Use requestbin.com (free) to capture webhook payloads
     - Temporarily lower alert thresholds to trigger
     - Verify payload received at requestbin
     - Document payload format for users integrating with custom systems

**2. Restart Monitoring Test** ⬜ (Priority: HIGH)
   - [ ] Test rippled restart detection on OCI compute
   - [ ] Verify dashboard updates within 10-15 seconds (was 52s before fix)
   - [ ] Confirm state transitions: proposing → down → connected → syncing → proposing
   - [ ] Document actual timing results
   - Reference: Issue #7 fix in `src/monitor/http_poller.py`

**3. Dashboard Panel Verification** ⬜ (Priority: MEDIUM)
   - [ ] All panels show data (no "No data" errors)
   - [ ] State panel updates in real-time (~1s latency)
   - [ ] Uptime panel format correct ("Xd:Xh:Xm")
   - [ ] Validation agreement percentages accurate
   - [ ] Peer metrics updating (count, latency, disconnects)
   - [ ] System metrics working (CPU, RAM, Disk, Network)

**3b. Docker vs Native Metrics Verification** ⬜ (Priority: MEDIUM)
   - [ ] Verify on OCI compute (native rippled):
     - [ ] CPU metrics show non-zero values (`xrpl_rippled_cpu_percent`)
     - [ ] CPU cores reflects system cores (`xrpl_rippled_cpu_cores`)
     - [ ] NuDB file size detected correctly
     - [ ] Peer count metrics working (inbound/outbound/total)
   - [ ] Verify on local (Docker rippled):
     - [ ] CPU metrics use docker stats (already verified ✅)
     - [ ] CPU cores reflects container limit or system cores
     - [ ] Outbound peers fixed (was 0, now correct ✅)
   - **Note:** CPU collection differs between Docker (`docker stats`) and native (`/proc/<pid>/stat`)

**4. Installation Validation** ⬜ (Priority: MEDIUM)
   - [ ] Test install.sh on clean Ubuntu system
   - [ ] Verify all dependencies captured
   - [ ] Test detect-rippled.sh finds both Docker and native rippled
   - [ ] Confirm .env auto-configuration works

**5. Long-running Stability Test** ✅ (Priority: LOW) - COMPLETED 2025-12-03
   - [x] Monitor for 7+ days for memory leaks
   - [x] Verify no data loss or corruption
   - [x] Check VictoriaMetrics disk usage growth rate
   - **Result:** v3 dashboard running 7+ days with no stability issues

**6. Documentation Accuracy** ⬜ (Priority: LOW)
   - [x] Updated resource usage claims with actual measurements (~650 MiB total)
   - [x] PROJECT.md updated with recent work (uptime, themes, backup system)
   - [ ] Verify all setup instructions work on clean system
   - [ ] Confirm metric descriptions accurate in dashboards

**7. Migration script from v2.0** ✅ (Priority: LOW) - NOT NEEDED
   - Clean install recommended: `uninstall v2 → git clone v3 → install v3`
   - v3 is complete rewrite (VictoriaMetrics vs InfluxDB, different metrics schema)
   - No value in migrating v2 data/config to v3

**8. Pre-GA Cleanup** ⬜ (Priority: HIGH - Do before public release)
   - [ ] Scrub personal email from contact-points.yaml (ensure placeholder `your-email@example.com`)
   - [ ] Verify no personal emails in any config files: `grep -r "tmelander\|@gmail" config/`
   - [ ] Remove `.claude/` directory from public repo (contains credentials)
   - [ ] Remove `docs/dev/` from public repo (internal development docs)
   - [ ] Review all committed files for sensitive data
   - [ ] Create fresh public repo with clean history (no credentials in git history)

---

## 📚 Historical Context - v2.0 Deprecation

This section provides quick reference to the v2.0 architecture that v3.0 replaced.

### v2.0 Architecture Overview

**System Deprecation Date:** 2025-11-14 (backed up and stopped)

**Resource Usage (v2.0 vs v3.0):**
| Metric | v2.0 | v3.0 | Improvement |
|--------|------|------|-------------|
| RAM Usage | 6.8 GB | 650 MB | 91% reduction |
| Disk Usage (30d) | 61 GB | 94 MB | 99.8% reduction |
| HTTP Requests/min | 42 | 3.2 | 92% reduction |

**v2.0 Technology Stack:**
- 3 systemd services: `xrpl-monitor.service`, `rippled-metrics.service`, `xrpl-txn-exporter.service`
- Databases: SQLite (6 GB), Prometheus (55 GB)
- Directories: `/home/grapedrop/monitoring/xrpl-monitor/`, `/home/grapedrop/monitoring/rippledvalidator/`
- Primary issue: Massive log file (xrpl-monitor.log: 60 GB) and disk usage

**v2.0 Components:**
1. **xrpl-monitor** - Main Python monitoring service (polling-based)
2. **rippled-metrics** - Rippled process metrics exporter
3. **xrpl-txn-exporter** - Transaction monitoring service
4. **Prometheus** - Time-series database (55 GB)
5. **SQLite** - Validation tracking database (6 GB)
6. **Grafana** - Dashboard visualization (port 3000)

### Why v3.0 Was Built

**Primary Drivers:**
1. **Disk Space Crisis** - v2.0 consumed 61 GB for 30 days of data
2. **Inefficient Polling** - 42 HTTP requests/minute, high latency
3. **No Real-Time Monitoring** - Polling-based, 1-30s delays
4. **Complex Architecture** - Multiple databases, systemd services, fragmented code
5. **Maintenance Burden** - Log rotation failures, manual cleanup required

**v3.0 Key Improvements:**
1. **WebSocket Event Streams** - Real-time monitoring with 0s latency (51-63% of metrics)
2. **Single Database** - VictoriaMetrics replaces Prometheus + SQLite
3. **92% Fewer HTTP Requests** - WebSocket reduces polling needs
4. **Docker-Based** - Easier deployment, no systemd complexity
5. **99.8% Disk Reduction** - Better compression, efficient storage

### Deprecation Status

**Location of Full Documentation:**
- Complete inventory: `docs/V2_DEPRECATION_INVENTORY.md` (333 lines)
- Deprecation plan: `docs/V2_DEPRECATION_PLAN.md` (525 lines)
- Backup location: `/home/grapedrop/backups/v2.0-deprecation-20251114-235819/`

**Deprecation Phases (Completed):**
1. Phase 1: Pre-deprecation backup (Complete - 2025-11-14)
2. Phase 2: Service shutdown (Complete - all systemd services stopped)
3. Phase 3: Port reassignment (Complete - port 3001 reassigned to xrpl-monitor-grafana)
4. Phase 4: Archive creation (Complete - 43 MB backup with checksums)

**v2.0 Status:** Fully stopped, backed up, archived. All production traffic on v3.0.

**Emergency Rollback:** Available if needed. See `docs/V2_DEPRECATION_PLAN.md` Phase 7: Emergency Rollback Procedures.

### Key Learnings from v2.0

**What Worked Well:**
- Grafana dashboards (ported to v3.0 with enhancements)
- Alert notification system (expanded in v3.0)
- Metric definitions (100% parity maintained in v3.0)

**What Needed Improvement:**
- Log management (60 GB log file issue)
- Database efficiency (61 GB → 94 MB in v3.0)
- Real-time monitoring (polling → WebSocket in v3.0)
- Deployment complexity (systemd → Docker in v3.0)

**Design Decisions Influenced by v2.0:**
- Single database architecture (learned from Prometheus + SQLite complexity)
- WebSocket-first approach (learned from polling inefficiency)
- Docker-based deployment (learned from systemd maintenance burden)
- Aggressive log rotation (learned from 60 GB log file)
- Resource limits from day 1 (learned from unbounded growth)

---

## 🗺️ Development Roadmap

### Phase 1: VictoriaMetrics Integration ✅
**Status:** COMPLETE
**Deliverable:** Metrics written to VictoriaMetrics, Grafana datasource configured
**Actual:** Completed with memory optimization (252-404 MiB usage after tuning)

### Phase 2: WebSocket Stream Handlers ✅
**Status:** COMPLETE
**Deliverable:** 5 streams active (ledger, server, peer_status, validations, consensus)
**Actual:** Event-driven architecture, 0s latency for real-time metrics

### Phase 3: HTTP Polling & Filesystem Monitoring ✅
**Status:** COMPLETE
**Deliverable:** server_info, peers, server_state polling + db size monitoring
**Actual:** 92% fewer HTTP requests than v2.0 (3.2/min vs 42/min)

### Phase 4: Multi-Channel Alert Notifications ✅
**Status:** COMPLETE
**Deliverable:** 14 alert rules (5 Critical, 3 Network, 6 Performance), 6 notification channels (Email, Discord, Slack, Teams, Telegram, PagerDuty, Generic webhooks)
**Actual:** Auto-provisioned rules and contact points, no credential exposure for webhooks. All 14 alerts tested and verified on OCI test environment (2025-11-30)

### Phase 5: Grafana Dashboards ✅
**Status:** COMPLETE
**Deliverable:** All v2.0 dashboards ported + new panels for WebSocket streams
**Actual:** 100% metric parity with v2.0 + enhanced real-time monitoring

### Phase 6: Performance Validation & Optimization ✅
**Status:** COMPLETE
**Deliverable:** Actual resource usage measured on production rippled validator
**Results:**
- Total RAM: ~650 MiB (optimized from 744 MiB baseline)
- VictoriaMetrics RAM: 252-404 MiB (49% reduction from 496 MiB)
- Disk (30d): 370 MB projected
- CPU: <3% total
- No performance degradation

**All Phases Complete:** Production-validated on real rippled 2.6.1 validator

---

## 🎓 Key Learnings & Decisions

### Architecture Decisions

**Decision 1: xrpl-py for all XRPL communication**
- Date: 2025-11-09 (v3 planning phase)
- Rationale: Official library, type-safe, auto-validated, 60% less code
- Validation: All 43 metrics confirmed available via xrpl-py
- Reference: docs/research/XRPL_PY_VALIDATION_SUMMARY.md

**Decision 2: VictoriaMetrics single database**
- Date: 2025-11-09 (v3 planning phase)
- Rationale: Simpler than SQLite + Prometheus, better compression, PromQL compatible
- Benefits: 26-35% less RAM, 66-76% less disk, single backup
- Reference: docs/research/V3_ENHANCEMENTS_REVISED.md

**Decision 3: Hybrid WebSocket + HTTP architecture**
- Date: 2025-11-09 (v3 planning phase)
- Rationale: WebSocket provides 51-63% of metrics instantly, HTTP required for remainder
- Impact: 92% fewer HTTP requests (42/min → 3.2/min)
- Reference: docs/research/WEBSOCKET_VS_HTTP_ANALYSIS.md

**Decision 4: Complete rewrite (not incremental enhancement)**
- Date: 2025-11-09
- Rationale: Clean architecture better than retrofitting into v2.0 codebase
- Impact: Longer development time but better long-term maintainability
- Reference: docs/research/V3_REWRITE_ANALYSIS.md

**Decision 5: Use v3.0 directory name from start**
- Date: 2025-11-09
- Rationale: User-facing version progression v1 → v2 → v3 makes sense
- Implementation: Initially created as "v4" for planning separation, renamed to "v3" before development
- Directory: Developed in `/home/grapedrop/projects/xrpl-validator-dashboard-v3/`
- Status: ✅ Renamed on 2025-11-09

**Decision 6: Unified Docker + native rippled support**
- Date: 2025-11-09
- Rationale: xrpl-py works with both, config-driven approach
- Benefit: Single codebase, no special cases
- Goal: Make v3.0 more versatile than v2.0

**Decision 7: Use different ports than v2.0**
- Date: 2025-11-09
- Rationale: Allow side-by-side running during development/migration
- Ports:
  - **Grafana: 3003** (not 3000 - reserved for grafana-dev, 3001 for grafana-prod)
  - VictoriaMetrics: 8428 (different from Prometheus 9090)
- **Important:** Development environment uses port 3003, NOT 3000
  - Port 3000: grafana-dev (do not touch)
  - Port 3001: grafana-prod (do not touch)
  - Port 3003: xrpl-monitor-grafana (this project)

---

## 🚧 Current Blockers

None.

---

## 📊 Metrics Coverage

**Target:** All 43 v2.0 metrics + new capabilities

**Coverage Status:** 100% design validated (implementation pending)

Reference: docs/research/METRICS_COMPARISON_TABLE.md

### Metric Categories

| Category | Count | WebSocket | HTTP | Status |
|----------|-------|-----------|------|--------|
| State | 4 | 3 | 1 | Not implemented |
| Ledger | 5 | 5 | 0 | Not implemented |
| Peer | 7 | 0 | 7 | Not implemented |
| Performance | 4 | 0 | 4 | Not implemented |
| Transaction | 1 | 1 | 0 | Not implemented |
| Validation | 11 | 9 | 2 | Not implemented |
| State Accounting | 2 | 0 | 2 | Not implemented |
| System | 3 | 1 | 2 | Not implemented |
| Database | 2 | 0 | 2 | Not implemented |
| Counters | 3 | 3 | 0 | Not implemented |
| Info | 1 | 0 | 1 | Not implemented |
| **TOTAL** | **43** | **22** | **21** | **0/43 complete** |

---

## 🔐 Security Considerations

### Network Access & Firewall Requirements

#### Same-Host Deployment (Default Configuration)
When monitor and rippled run on the same host:
- ✅ **No firewall changes needed** - All traffic uses localhost (127.0.0.1)
- ✅ **Loopback traffic bypasses firewall** - Never hits iptables/ufw/firewalld rules
- ✅ **Most secure configuration** - No external network exposure

**Verification:**
```bash
# Monitor connects to localhost - no firewall concerns
RIPPLED_WS_URL=ws://localhost:6006
RIPPLED_HTTP_URL=http://localhost:5005
```

#### Remote Monitoring Deployment
If monitor runs on a different machine than rippled:

> **See also:** `docs/dev/HYBRID_DEPLOYMENT.md` for detailed hybrid architecture where
> dashboard runs on a separate server with vmagent/Alloy pushing metrics from validator.

**Required firewall rules (on rippled host):**
```bash
# Allow from monitor IP only
iptables -A INPUT -p tcp -s <MONITOR_IP> --dport 5005 -j ACCEPT  # HTTP admin API
iptables -A INPUT -p tcp -s <MONITOR_IP> --dport 6006 -j ACCEPT  # WebSocket admin API

# Or using ufw:
ufw allow from <MONITOR_IP> to any port 5005 proto tcp
ufw allow from <MONITOR_IP> to any port 6006 proto tcp
```

**Public ports (required for XRPL network):**
```bash
# Must remain publicly accessible
51235/tcp  - XRPL peer protocol (validator-to-validator communication)
```

**Should be blocked from internet:**
```bash
# Block these ports from public access (only allow specific IPs)
5005/tcp   - rippled HTTP admin API
5006/tcp   - rippled WebSocket public API
6006/tcp   - rippled WebSocket admin API
3003/tcp   - Grafana dashboard (or use SSH tunnel)
8428/tcp   - VictoriaMetrics (or use SSH tunnel)
```

#### rippled Configuration Requirements

For monitor to access peer metrics, rippled must be configured with admin access:

```ini
# rippled.cfg - Required configuration
[port_rpc_admin_local]
port = 5005
ip = 0.0.0.0                    # Bind to all interfaces (required for Docker)
admin = 127.0.0.1, 172.17.0.1   # Allow admin commands from localhost + Docker bridge
protocol = http

[port_ws_admin_local]
port = 6006
ip = 0.0.0.0                    # Bind to all interfaces (required for Docker)
admin = 127.0.0.1, 172.17.0.1   # Allow admin commands from localhost + Docker bridge
protocol = ws
```

**Key points:**
- `ip = 0.0.0.0` allows Docker port forwarding while `admin` directive provides access control
- `admin` whitelist restricts who can execute admin commands like `/peers`
- Firewall provides defense-in-depth by blocking external access to these ports

#### Metrics Requiring Special Access

**1. Peer Metrics** (Total Peers, Inbound/Outbound, Latency, Disconnects)
- **Preferred method**: rippled HTTP/WebSocket API (`/peers` endpoint)
- **Requires**: IP address in rippled's `admin` whitelist
- **Fallback**: Docker exec (requires Docker socket mount)

**2. Database Size Metrics** (Ledger DB, NuDB)
- **Method**: Direct filesystem access
- **Requires**: Read-only mount of rippled data directory
- **Docker**: `${RIPPLED_DATA_PATH}:/rippled-data:ro`
- **Native**: `/var/lib/rippled:/rippled-data:ro`

#### Port Summary

| Port | Purpose | Access | Required |
|------|---------|--------|----------|
| 51235 | XRPL peer protocol | Public | Yes (validators) |
| 5005 | HTTP admin API | Localhost/Monitor IP | Yes (monitor) |
| 5006 | WebSocket public API | Localhost/Restricted | No |
| 6006 | WebSocket admin API | Localhost/Monitor IP | Yes (monitor) |
| 3003 | Grafana dashboard | Localhost/VPN/SSH tunnel | Yes (users) |
| 8428 | VictoriaMetrics | Localhost/Monitor | Yes (monitor) |

#### Security Best Practices

✅ **Do:**
- Use `admin` directive in rippled.cfg to restrict admin commands
- Block ports 5005, 5006, 6006, 3003, 8428 from public internet
- Use SSH tunnels for accessing Grafana remotely
- Change default Grafana password immediately
- Use read-only mounts for Docker socket and rippled data

❌ **Don't:**
- Expose admin APIs (5005, 6006) to public internet
- Run without firewall rules if remote monitoring
- Use Docker socket mount without understanding the security implications
- Store credentials in code or config files

### Current Implementation
- [ ] TODO: Implement secure config loading (no hardcoded credentials)
- [ ] TODO: Validate all input from rippled API
- [ ] TODO: Sanitize all data before writing to VictoriaMetrics
- [ ] TODO: Use environment variables for sensitive config
- [ ] TODO: Implement rate limiting for HTTP requests
- [ ] TODO: Add connection timeout handling
- [ ] TODO: Secure Grafana default password change documentation
- [x] Network access and firewall requirements documented

### Deployed System
- [x] Firewall requirements documented
- [ ] TODO: Document TLS/SSL setup for Grafana
- [ ] TODO: Document authentication best practices
- [ ] TODO: Security audit before release

---

## 📚 Reference Documentation

### v3 Planning & Research (Archived)
Location: `docs/research/`

**Planning documents:**
- `XRPL_PY_VALIDATION_SUMMARY.md` - xrpl-py validation results
- `METRICS_COMPARISON_TABLE.md` - All 43 metrics breakdown
- `WEBSOCKET_VS_HTTP_ANALYSIS.md` - Hybrid architecture rationale
- `V3_REWRITE_ANALYSIS.md` - Why complete rewrite
- `V3_ENHANCEMENTS_REVISED.md` - Technology comparison
- `README.md` - Complete index of research documents

**Validation tests:**
- `tests/research/` - xrpl-py validation test scripts

### v2.0 Reference Code
Location: `/home/grapedrop/projects/xrpl-validator-dashboard/`

⚠️ **READ-ONLY** - DO NOT MODIFY

Reference for:
- Metric names and Prometheus labels
- Grafana dashboard layouts
- Alert conditions
- Configuration patterns

### Current v3.0 Documentation
Location: `docs/`

- `architecture/OVERVIEW.md` - System architecture
- `research/` - Planning and validation documents (archived)
- `guides/` - User guides (to be written)
- `decisions/` - Architecture decision records (to be written)

---

## 🧪 Testing Strategy

### Unit Tests
- Location: `tests/unit/`
- Framework: pytest
- Coverage target: 80%+
- Run: `pytest tests/unit/`

### Integration Tests
- Location: `tests/integration/`
- Requires: Docker rippled, VictoriaMetrics, Grafana
- Run: `pytest tests/integration/`

### Manual Testing
- Local Docker rippled (ws://localhost:6006, http://localhost:5005)
- VictoriaMetrics UI (http://localhost:8428)
- Grafana UI (http://localhost:3003) **← Development environment port**

### Production Testing
- OCI compute instance with native rippled
- Full 24-hour stability test
- All 43 metrics verification

---

## 🐛 Known Issues

None yet.

---

## 💡 Future Enhancements (Post-v3.0)

Ideas for v3.1+:
- [ ] **Hybrid deployment** - Dashboard on remote server, lightweight exporters on validator
  - Documentation: `docs/dev/HYBRID_DEPLOYMENT.md`
  - Architecture diagram: `images/xrpl-monitor-architecture-hybrid.jpg`
  - Use case: Reduce validator resource usage, centralize monitoring
  - Components on validator: node-exporter, state-exporter, uptime-exporter, vmagent/Alloy
  - Components on dashboard server: VictoriaMetrics, Grafana, Collector
  - Status: Planning complete, implement after alert testing
- [ ] Multi-validator support (monitor multiple validators)
- [ ] Custom metric exporters
- [ ] Prometheus remote write support
- [ ] Mobile-responsive dashboards
- [ ] Historical data comparison
- [ ] Anomaly detection with alerts
- [ ] Performance regression detection
- [ ] API for external integrations

---

## 📝 Notes

### Development Environment
- OS: Linux 6.14.0-32-generic
- Python: 3.12 (using 3.11 in Docker)
- Docker Compose: Available
- Git: Initialized, main branch

### Team
- Developer: @realgrapedrop (sole contributor)
- AI Assistant: Claude Code (Sonnet 4.5) - not listed as contributor

### Git Configuration
Ensure all commits are properly attributed to realgrapedrop:

```bash
# Set git user for this repository
git config user.name "realgrapedrop"
git config user.email "grapedrop@grapedrop.xyz"

# Verify configuration
git config user.name
git config user.email
```

**Important:** AI assistant should never be listed as co-author or contributor in commits.

### Communication
- Session restarts: Use CLAUDE_RESTART_PROMPT.md
- Questions: Review docs/architecture/OVERVIEW.md first

---

## 🔄 Change Log

### 2025-11-29 - Hybrid Deployment Architecture Documentation
- **Purpose:** Document hybrid deployment approach for future implementation
- **Use Case:** Run dashboard on remote server, minimize validator resource usage
- **Created Files:**
  - `docs/dev/HYBRID_DEPLOYMENT.md` - Complete implementation guide
  - `images/xrpl-monitor-architecture-hybrid.jpg` - Architecture diagram
- **Architecture:**
  - Validator server: rippled + node-exporter + state-exporter + uptime-exporter + vmagent/Alloy (~115MB RAM)
  - Dashboard server: VictoriaMetrics + Grafana + Collector (~800MB RAM)
  - vmagent pushes metrics via HTTPS :8428 remote write
  - Collector connects remotely to rippled WebSocket/HTTP APIs
- **Status:** Planning complete, awaiting alert testing before implementation
- **Next Steps:** Test alerts first, then implement hybrid deployment if needed

### 2025-11-25 - Dashboard Restart Monitoring Optimization
- **Issue:** Dashboard took 52+ seconds to update state after rippled restart instead of target 5-10 seconds
- **Root Cause Analysis:**
  - HTTP polling configured to run every 5 seconds
  - During restart, HTTP requests were failing with retry logic
  - Original retry logic: 3 retries with 5s timeout, exponential backoff (0.5s, 1s, 2s)
  - Total time per failed poll: ~10.5 seconds
  - This caused 35+ second gaps between successful polls during restart window
  - Example: Last success at 07:30:26, next success at 07:31:01 (35 second gap!)
- **Fix Implemented:**
  - Optimized retry logic in `src/monitor/http_poller.py`:
    - Reduced retries from 3 to 2
    - Reduced timeout from 5s to 2s (localhost should respond instantly)
    - Changed retry delay from exponential backoff to fixed 0.2s
    - Changed logging from WARNING to DEBUG (expected failures during restart)
  - Total time per failed attempt: ~4.4s instead of ~10.5s
  - Added `httpx` dependency for direct HTTP polling (bypasses WebSocket)
  - Also added `PYTHONDONTWRITEBYTECODE=1` to Dockerfile (prevents bytecode cache issues)
- **Expected Improvement:** Dashboard updates within 10-15 seconds instead of 52+ seconds
- **Testing:** Deployed to OCI compute, awaiting next rippled restart for verification
- **Git Commits:**
  - `ffe149e` - "Optimize HTTP polling retry logic for faster state updates during rippled restarts"
- **Documentation Updates:**
  - Created `.CLAUDE` file with project context and reference to PROJECT.md
  - Added `.CLAUDE` and `.project/` to `.gitignore`
  - Updated this PROJECT.md with restart monitoring fix details

### 2025-11-12 - Dashboard Enhancements & Backup System Complete
- **Uptime Panel Format Fixed:**
  - Implemented dedicated uptime exporter with custom formatting ("1d:18h:10m")
  - Fixed minute bouncing issue using floor division instead of rounding
  - Resolved multiple time series issue by clearing old labels on value changes
  - Created `src/exporters/uptime_exporter.py` with formatted metric export
- **Dashboard Theme System:**
  - Created two theme variants: transparent and opaque panel backgrounds
  - Implemented cross-platform Python theme switcher (`scripts/switch_theme.py`)
  - Auto-reload within 10 seconds, no Grafana restart required
  - Documentation with screenshots: `docs/DASHBOARD_THEMES.md`
  - Templates: `dashboards/xrpl-validator-dark-transparent.json` and `dashboards/xrpl-validator-dark-opaque.json`
- **Backup & Restore System:**
  - Created comprehensive backup script (`scripts/backup-grafana.sh`)
  - Created safe restore script with confirmation prompts (`scripts/restore-grafana.sh`)
  - Backs up: Grafana volume, provisioning configs, dashboards, API exports
  - Auto-cleanup keeps last 5 backups (~20 MB each)
  - Complete documentation: `docs/BACKUP_RESTORE.md`
- **Dashboard Improvements:**
  - Renamed to "XRPL Validator Dashboard" (from "XRPL Monitor - v3.0")
  - Alert folders renamed with "XRPL Validator" prefix for consistency
  - Cleaned up unused dashboard variables (removed containergroup, server)
  - Alert rules properly associated with renamed folders
- **Critical Rules Added:**
  - Rule #5: ASK BEFORE ANY MAJOR OPERATION (added after database incident)
  - Rule #6: ALWAYS backup before destructive operations
- **Port Configuration Fixed:**
  - Corrected to use port 3003 consistently (not 3000)
  - Fixed VictoriaMetrics hostname (victoria-metrics not victoriametrics)
  - Updated all docker-compose.yml and provisioning configs
- Git commits: `7caeb2a`, `02b30fc`, `6a93a7c`, `25207ce`, `fd7b09b`, `2f13521`, `e744b89`, `8f7cfeb`, `a84a22e`

### 2025-11-12 - Performance Validation & v2.0 Comparison Complete
- ✅ ALL 6 PHASES COMPLETE - Production deployment validated on real rippled 2.6.1 validator
- Performance validation with actual measurements:
  - Total system RAM: ~650 MiB (optimized from 744 MiB baseline)
  - VictoriaMetrics baseline: 496 MiB RAM usage
- VictoriaMetrics memory optimization implemented:
  - Added `--memory.allowedBytes=256MB` hard limit
  - Added cache size restrictions (32 MB each for index/data/TSID)
  - Result: 49% RAM reduction (496 MiB → 252-404 MiB)
  - No performance degradation, all dashboards working
- Multi-channel alert notifications complete:
  - 10 auto-provisioned alert rules
  - 6 notification channels (Email, Discord, Slack, Teams, Telegram, PagerDuty, Generic webhooks)
  - No credential exposure for webhook-based alerts
- **Side-by-side v2.0 vs v3.0 comparison** (both systems running simultaneously on same host):
  - v2.0: 609 MB RAM, 9.5 GB disk (30d)
  - v3.0: 729 MB RAM (+120 MB, negligible), 70 MB disk (30d)
  - **Key finding:** v3.0 uses 20% more RAM but delivers 99% disk savings (9.43 GB less)
  - Trade-off validated: Minor RAM increase for massive disk savings + real-time monitoring
  - README.md updated with real-world comparison data
- Architecture diagrams standardized across all docs
- Project status: Production-ready, awaiting final stability validation and release prep
- Git commits: `274ecec`, `ac2b71a`, `31f6598`, `14908dc`

### 2025-11-09 - Initial Setup & Code Name
- Created project structure
- Initialized git repository (3 commits)
- Created foundational documentation
- Established 8 critical development rules and workflow
- Finalized project code name: "XRPL Monitor" (from Latin *sentire* - "to feel, to perceive")
- Next immediate task: Create GitHub repository for backups

---

**This document is the source of truth for project status. Update after each milestone!**

## 🔧 Known Fixes & Solutions

This section documents common dashboard issues and their solutions for quick resolution.

### Dashboard Panel Issues

#### Fix 1: Pubkey Panel - Showing Wrong Value

**Panel Name:** Pubkey  
**Location:** Top row, right side  
**Symptom:** Panel shows "1" or "value" text instead of the validator public key

**Root Cause:**  
The Pubkey panel uses a stat visualization to display the validator public key from the `xrpl_validator_state_info` metric. The metric has labels including `pubkey_validator` (the actual key) and a numeric value of "1". Grafana stat panels use `reduceOptions.fields` to determine which field to display.

**Incorrect Configuration:**
```json
{
  "options": {
    "reduceOptions": {
      "fields": "/^Value$/"  // WRONG - shows the metric value (1)
    },
    "textMode": "value"
  }
}
```

**Correct Configuration:**
```json
{
  "options": {
    "reduceOptions": {
      "fields": "/^pubkey_validator$/"  // CORRECT - shows the pubkey label
    },
    "textMode": "value"
  },
  "transformations": [
    {
      "id": "filterFieldsByName",
      "options": {
        "include": {
          "names": ["Value", "pubkey_validator"]  // Must include both
        }
      }
    }
  ]
}
```

**Quick Fix Command:**
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3

jq '(.panels[] | select(.title == "Pubkey") | .options.reduceOptions.fields) = "/^pubkey_validator$/"' \
  config/grafana/provisioning/dashboards/xrpl-validator-main.json > /tmp/fix.json && \
  mv /tmp/fix.json config/grafana/provisioning/dashboards/xrpl-validator-main.json

docker compose restart grafana
```

**Expected Result:** Panel displays only `nHB6bPcp9jk8QbUZiGXoonERK9rcDvjZUJAoFsGVCs2ZgUdCtnSV`

**Verification:**
```bash
# Check configuration
jq '.panels[] | select(.title == "Pubkey") | {fields: .options.reduceOptions.fields, textMode: .options.textMode}' \
  config/grafana/provisioning/dashboards/xrpl-validator-main.json

# Expected output:
# {
#   "fields": "/^pubkey_validator$/",
#   "textMode": "value"
# }
```

---

#### Fix 2: CPU Panel - Values Clipped at 100%

**Panel Name:** Validator CPU Load  
**Location:** Middle section, left side  
**Symptom:** CPU usage hits ceiling at 100% even though rippled uses multiple cores

**Root Cause:**  
rippled can use multiple CPU cores (e.g., 173% = 1.73 cores). Panel had `max: 100` which clipped values, misleading users into thinking CPU is maxed out.

**Solution - Normalize to 0-100% Scale:**
```json
{
  "targets": [{
    "expr": "xrpl_rippled_cpu_percent/24"  // Divide by core count
  }],
  "fieldConfig": {
    "defaults": {
      "max": 100,
      "min": 0,
      "decimals": 1,
      "thresholds": {
        "steps": [
          {"color": "green", "value": 0},
          {"color": "yellow", "value": 60},
          {"color": "red", "value": 80}
        ]
      }
    }
  }
}
```

**Fix Command:**
```bash
# Update query to divide by core count (adjust 24 to your system's core count)
jq '(.panels[] | select(.title == "Validator CPU Load") | .targets[0].expr) = "xrpl_rippled_cpu_percent/24"' \
  config/grafana/provisioning/dashboards/xrpl-validator-main.json > /tmp/fix.json && \
  mv /tmp/fix.json config/grafana/provisioning/dashboards/xrpl-validator-main.json

docker compose restart grafana
```

**Expected Result:** Shows 0-100% average CPU utilization across all cores

**Note:** Adjust the divisor (24) to match your system's actual core count.

---

#### Fix 3: Dashboard Auto-Refresh Rate

**Symptom:** Dashboard auto-refresh set to wrong interval (e.g., 5s instead of 1s)  
**Root Cause:** Manual edits or commits changing the refresh setting

**Fix Command:**
```bash
jq '.refresh = "1s"' config/grafana/provisioning/dashboards/xrpl-validator-main.json > /tmp/fix.json && \
  mv /tmp/fix.json config/grafana/provisioning/dashboards/xrpl-validator-main.json

docker compose restart grafana
```

**Location in JSON:** Top-level `refresh` field

**Verification:**
```bash
jq -r '.refresh' config/grafana/provisioning/dashboards/xrpl-validator-main.json
# Expected: 1s
```

---

#### Fix 7: Dashboard State Delays During rippled Restart

**Symptom:** Dashboard takes 52+ seconds to update state after rippled restart instead of target 5-10 seconds
**Location:** HTTP polling in `src/monitor/http_poller.py`
**Reported:** 2025-11-25

**Root Cause:**
HTTP polling configured to run every 5 seconds, but retry logic was too slow:
- Original retry logic: 3 retries with 5s timeout, exponential backoff (0.5s, 1s, 2s)
- Total time per failed poll: ~10.5 seconds
- During restart window, this caused 35+ second gaps between successful polls
- Example timeline:
  - 07:30:26 - Last successful poll before restart
  - 07:30:29 - rippled goes OFFLINE
  - 07:30:33 - First failed poll attempt (~10.5s total)
  - 07:30:39 - Second failed poll attempt (~10.5s total)
  - 07:30:46 - Third failed poll attempt (~10.5s total)
  - 07:31:01 - First successful poll after restart (35 second gap!)

**The Fix:**
Optimized retry logic in `src/monitor/http_poller.py`:

```python
# BEFORE
max_retries = 3
retry_delay = 0.5  # Exponential backoff
timeout = 5.0

# AFTER
max_retries = 2
retry_delay = 0.2  # Fixed delay
timeout = 2.0  # Localhost should respond instantly
```

Also changed logging from WARNING to DEBUG for expected failures during restart.

**Result:**
- Total time per failed attempt: ~4.4s instead of ~10.5s
- Expected dashboard update time: 10-15 seconds instead of 52+ seconds

**Files Modified:**
- `src/monitor/http_poller.py` (lines 224-275) - Added `_get_server_info_direct_http()` method
- `Dockerfile` (line 55) - Added `PYTHONDONTWRITEBYTECODE=1`
- `requirements.txt` - Added `httpx` dependency

**Verification Command:**
```bash
# Monitor restart on OCI compute
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190 'bash -s' << 'EOF'
for i in {1..60}; do
    TS=$(date '+%H:%M:%S')
    RIPPLED=$(rippled server_info 2>/dev/null | jq -r '.result.info.server_state // "OFFLINE"')
    VM=$(curl -s "http://localhost:8428/api/v1/query?query=xrpl_validator_state_value" | jq -r '.data.result[0].value[1] // "N/A"')

    case $VM in
        0) VM_STATE="disconnected" ;;
        1) VM_STATE="connected" ;;
        2) VM_STATE="syncing" ;;
        3) VM_STATE="tracking" ;;
        4) VM_STATE="full" ;;
        5) VM_STATE="validating" ;;
        6) VM_STATE="proposing" ;;
        *) VM_STATE="N/A($VM)" ;;
    esac

    printf "[$TS] rippled: %-12s | dashboard: %-15s\n" "$RIPPLED" "$VM_STATE"
    sleep 2
done
EOF
```

**Expected Behavior After Fix:**
- rippled restart initiated
- rippled goes OFFLINE
- Dashboard shows "connected" within 10-15 seconds (was 52s)
- Dashboard shows "syncing" shortly after
- Dashboard shows "proposing" when validator fully recovered

**Fix Committed:** 2025-11-25 (commit `ffe149e`)
**Status:** Deployed to OCI, awaiting next rippled restart for verification

---

### Network & Infrastructure Issues

#### Fix 4: vmagent DNS Resolution Failure

**Symptom:** `lookup victoria-metrics on 127.0.0.53:53: server misbehaving`  
**Root Cause:** vmagent using host network mode cannot use Docker DNS

**The Issue:**  
Containers with `network_mode: "host"` cannot resolve Docker service names. vmagent was configured to send metrics to `http://victoria-metrics:8428` but must use `localhost` instead when on host network.

**Fix in docker-compose.yml:**
```yaml
vmagent:
  network_mode: "host"
  command:
    - '-remoteWrite.url=http://localhost:8428/api/v1/write'  # NOT victoria-metrics:8428
```

**Verification:**
```bash
docker compose logs vmagent | grep -i "error\|failed"
# Should show no DNS errors
```

---

#### Fix 5: Alert Folder UIDs vs Names

**Symptom:** Ugly UID folders (e.g., `af3s82tfr6ghsb`) appearing alongside friendly names  
**Root Cause:** alert-rules.yaml using folder UIDs instead of titles

**Fix in config/grafana/provisioning/alerting/alert-rules.yaml:**
```yaml
groups:
- name: Network Monitoring
  folder: XRPL Validator Network Alerts  # Use title, not UID

- name: Critical Monitoring
  folder: XRPL Validator Critical Alerts  # Use title, not UID

- name: Performance Monitoring
  folder: XRPL Validator Performance Alerts  # Use title, not UID
```

**Before (wrong):**
```yaml
folder: af3s82tfr6ghsb
```

**After (correct):**
```yaml
folder: XRPL Validator Network Alerts
```

**Apply Fix:**
```bash
# After editing alert-rules.yaml
docker compose down
docker volume rm xrpl-monitor-grafana-data
docker compose up -d
```

**Note:** This requires recreating the Grafana database to clear old folder references.

---

#### Fix 6: Validation Counts Reset to Zero After Restart

**Panel Names:** Validations (1h), Validations (24h), Agreement % (1h), Agreement % (24h)
**Symptom:** After restarting the collector container, validation counts and agreement percentages reset to zero instead of preserving historical values
**User Impact:** Extremely poor experience - users expect validation history to persist across restarts

**Root Cause:**
The validation recovery logic had two steps:
1. **Gauge Recovery** (Step 3): Successfully recovered aggregate counts from VictoriaMetrics ✅
2. **Event Recovery** (Step 4): Attempted to rebuild internal deques from individual `xrpl_validation_event` metrics ❌

The problem was that Step 4 expected `ledger_index` labels on validation events, but these labels were intentionally removed to prevent cardinality explosion (25k+ time series per day = 638M data points). Without `ledger_index` labels, event recovery found zero events and returned early, leaving internal deques empty. When new validations arrived, they started counting from zero, overwriting the successfully recovered gauge values.

**The Fix:**
Removed Step 4 (event recovery) entirely from `src/handlers/validations_handler.py`. The gauge recovery in Step 3 already provides accurate counts, and the internal deques rebuild naturally as new validations arrive.

**File Modified:** `src/handlers/validations_handler.py` (lines 121-132)

**Code Change:**
```python
# BEFORE: Step 4 tried to recover individual events (always failed)
# 100+ lines of event recovery code that couldn't work without ledger_index labels

# AFTER: Simple comment explaining why event recovery was removed
# Step 4: Validation event recovery removed
# NOTE: We removed individual validation event recovery because:
# 1. ledger_index label was removed from xrpl_validation_event to prevent cardinality explosion
# 2. Without ledger_index, event recovery cannot rebuild the validation deques
# 3. The gauge values recovered in Step 3 are accurate and sufficient
# 4. The deques will rebuild naturally as new validations arrive
# 5. The dashboard shows correct recovered values immediately from the gauges
logger.info("Validation recovery complete. Gauges restored from VictoriaMetrics.")
```

**Verification After Fix:**
```bash
# Check current values
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_validation_agreements_24h' | jq -r '.data.result[0].value[1]'

# Restart collector
docker compose restart collector

# Wait 5 seconds for recovery
sleep 5

# Check logs - should show successful recovery
docker compose logs collector --tail=30 | grep "Agreement gauge recovery"
# Expected: "Agreement gauge recovery complete: 6/6 metrics restored"

# Verify values persisted
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_validation_agreements_24h' | jq -r '.data.result[0].value[1]'
# Should show same or higher value (not reset to ~0-10)
```

**Expected Behavior:**
- Before restart: 9,340 agreements
- Recovered at restart: 9,340 agreements ✅
- After restart: Continues accumulating from 9,340+ ✅

**Fix Committed:** 2025-11-15 (part of validation persistence improvements)

---

### Architecture Constraints

#### Constraint 1: Network Mode Requirements

**Important:** rippled binds to `127.0.0.1` only, not `0.0.0.0`

**This means:**
- Containers needing rippled access MUST use `network_mode: "host"`
- Cannot use bridge network with `host.docker.internal`
- Attempted bridge network refactoring will fail

**Required host network containers:**
- collector
- vmagent
- uptime-exporter
- node-exporter

**Can use bridge network:**
- victoria-metrics
- grafana

**Why this matters:**
- Security: rippled intentionally only listens on localhost
- Design: Cannot change without modifying rippled container configuration
- Workaround: Use hybrid host/bridge network approach (current implementation)

**Verification:**
```bash
# Check rippled port bindings
docker ps | grep rippled
# Look for: 127.0.0.1:6006->6006/tcp (localhost only)
```

---

## 📊 Validation Metrics Recovery

### How It Works
The collector queries VictoriaMetrics on startup to recover previous gauge values.

**Metrics Recovered:**
- `xrpl_validation_agreements_1h`
- `xrpl_validation_missed_1h`
- `xrpl_validation_agreements_24h`
- `xrpl_validation_missed_24h`
- `xrpl_validation_agreement_pct_1h`
- `xrpl_validation_agreement_pct_24h`

**Recovery Log Example:**
```
Recovered 1h agreements: 229
Recovered 24h agreements: 229
Agreement gauge recovery complete: 6/6 metrics restored
```

**When Recovery Fails:**
- VictoriaMetrics has no historical data (first run)
- VictoriaMetrics memory limits exceeded
- Metrics were never written

**Testing Recovery:**
```bash
# Check current values
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_validation_agreements_24h' | jq -r '.data.result[0].value[1]'

# Restart collector
docker compose restart collector

# Check logs for recovery
docker compose logs collector | grep -i "recovered\|recovery"
# Expected: "Agreement gauge recovery complete: 6/6 metrics restored"
```

---

## 🛠️ Quick Reference Commands

### Dashboard Configuration

**Check Refresh Rate:**
```bash
jq -r '.refresh' config/grafana/provisioning/dashboards/xrpl-validator-main.json
```

**Check Pubkey Panel:**
```bash
jq '.panels[] | select(.title == "Pubkey") | {fields: .options.reduceOptions.fields, textMode: .options.textMode}' \
  config/grafana/provisioning/dashboards/xrpl-validator-main.json
```

**Check CPU Panel Query:**
```bash
jq '.panels[] | select(.title == "Validator CPU Load") | .targets[0].expr' \
  config/grafana/provisioning/dashboards/xrpl-validator-main.json
```

### Dashboard Best Practices

**Datasource UID Requirements (CRITICAL for Provisioned Dashboards):**

For PROVISIONED dashboards (our setup), use hardcoded UIDs that match datasource.yml:

| Datasource | UID in dashboard | Defined in datasource.yml |
|------------|------------------|---------------------------|
| VictoriaMetrics | `victoria` | `uid: victoria` |
| StateExporter | `state-exporter` | `uid: state-exporter` |

**WHY NOT `${DS_VICTORIAMETRICS}`?**
- `${DS_VICTORIAMETRICS}` only works for **imported** dashboards (user uploads JSON)
- For **provisioned** dashboards, Grafana doesn't resolve these variables
- Using `${DS_VICTORIAMETRICS}` causes "No data" errors in provisioned dashboards

**Check Dashboard Datasource UIDs:**
```bash
# Should return hardcoded UIDs like ["victoria", "state-exporter"], NOT ${DS_...} variables
curl -s -u 'admin:admin2' 'http://localhost:3000/api/dashboards/uid/xrpl-validator-monitor-full' | \
  jq '[.dashboard.panels[].targets[]?.datasource.uid // empty] | unique'
```

**Common Fix - Monitor Component Health Broken:**
If panels show "No data", replace `${DS_VICTORIAMETRICS}` with `victoria` in dashboard JSON

### System Health

**Verify All Containers:**
```bash
docker compose ps --format "table {{.Name}}\t{{.Status}}"
```

**Check Validation Metrics:**
```bash
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_validation_agreements_24h' | jq -r '.data.result[0].value[1]'
```

**Test VictoriaMetrics:**
```bash
curl -s http://localhost:8428/health
```

**Check Metric Count:**
```bash
curl -s 'http://localhost:8428/api/v1/label/__name__/values' | jq -r '.data | length'
```

---

## 🐛 Troubleshooting

### Panels Showing No Data

1. **Check VictoriaMetrics health:**
   ```bash
   curl http://localhost:8428/health
   ```

2. **Check if metric exists:**
   ```bash
   curl 'http://localhost:8428/api/v1/label/__name__/values' | jq -r '.data[]' | grep <metric_name>
   ```

3. **Check collector logs:**
   ```bash
   docker compose logs collector --tail=50
   ```

4. **Verify vmagent scraping:**
   ```bash
   docker compose logs vmagent --tail=20
   ```

### Container Won't Start

1. **Check logs:**
   ```bash
   docker compose logs <container_name>
   ```

2. **Verify environment variables:**
   ```bash
   docker compose config | grep -A 10 <container_name>
   ```

3. **Check port conflicts:**
   ```bash
   netstat -tulpn | grep <port>
   ```

4. **Verify volumes:**
   ```bash
   docker volume ls | grep xrpl-monitor
   ```

### Metrics Not Updating

1. **Check collector status:**
   ```bash
   docker compose ps collector
   ```

2. **Check for errors:**
   ```bash
   docker compose logs collector | grep -i error
   ```

3. **Verify rippled connection:**
   ```bash
   curl -s 'http://localhost:8428/api/v1/query?query=xrpl_validator_state_value' | jq
   ```

4. **Test rippled directly:**
   ```bash
   curl -s http://localhost:5005 -d '{"method":"server_info"}' | jq
   ```

---

**Last Updated:** 2025-11-25
**Baseline:** v3.0-baseline-20251115-111502

---

## 📊 Restart Monitoring Tools

This section documents the monitoring scripts used to verify Issue #7 (Dashboard State Delays During rippled Restart). These tools provide real-time visibility into how quickly the dashboard updates during restart scenarios.

### Purpose

These scripts were created to:
1. Measure actual dashboard update latency during rippled restarts
2. Verify the HTTP polling retry optimization from Issue #7
3. Compare rippled's actual state vs what the dashboard shows
4. Capture timing data for before/after analysis

### Monitoring Scripts

#### 1. Basic State Comparison (2-second intervals)

**Purpose:** Simple comparison of rippled state vs dashboard state

```bash
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190 'bash -s' << 'EOF'
echo "=== REAL-TIME STATE MONITORING (checking every 2 seconds) ==="
echo "Start time: $(date '+%H:%M:%S')"
echo ""

END_TIME=$(($(date +%s) + 180))

while [ $(date +%s) -lt $END_TIME ]; do
    TIMESTAMP=$(date '+%H:%M:%S')

    # Get rippled state
    RIPPLED_STATE=$(rippled server_info 2>/dev/null | jq -r '.result.info.server_state // "OFFLINE"')

    # Get dashboard state value
    VM_STATE_VALUE=$(curl -s "http://localhost:8428/api/v1/query?query=xrpl_validator_state_value" | jq -r '.data.result[0].value[1] // "N/A"')

    # Map value to state name
    case $VM_STATE_VALUE in
        0) VM_STATE="disconnected" ;;
        1) VM_STATE="connected" ;;
        2) VM_STATE="syncing" ;;
        3) VM_STATE="tracking" ;;
        4) VM_STATE="full" ;;
        5) VM_STATE="validating" ;;
        6) VM_STATE="proposing" ;;
        *) VM_STATE="unknown($VM_STATE_VALUE)" ;;
    esac

    # Show status with match indicator
    printf "[$TIMESTAMP] rippled: %-12s | dashboard: %-15s" "$RIPPLED_STATE" "$VM_STATE"

    if [ "$RIPPLED_STATE" = "${VM_STATE%%(*}" ]; then
        echo " ✓ MATCH"
    else
        echo " ✗ MISMATCH"
    fi

    sleep 2
done
EOF
```

**Output Example:**
```
[07:30:27] rippled: proposing    | dashboard: proposing       ✓ MATCH
[07:30:29] rippled: OFFLINE      | dashboard: proposing       ✗ MISMATCH
[07:30:31] rippled: OFFLINE      | dashboard: proposing       ✗ MISMATCH
[07:31:28] rippled: connected    | dashboard: connected       ✓ MATCH
```

**Use Case:** Quick visual check during restart to see when dashboard catches up

#### 2. Collector Log Monitoring

**Purpose:** Watch collector container logs for state transitions and reconnections

```bash
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190 \
  'docker logs -f --tail 0 xrpl-monitor-collector 2>&1 | \
   grep -E "State transition|Connected to rippled|Connection lost|Reconnect" --line-buffered | \
   while read line; do echo "[$(date +%H:%M:%S)] $line"; done'
```

**Output Example:**
```
[07:02:28] Connected to rippled WebSocket: ws://localhost:6006
[07:02:32] State transition: full → connected (total changes: 6)
[07:04:41] State transition: connected → syncing (total changes: 7)
```

**Use Case:** Understand collector's internal state management during restarts

#### 3. HTTP Polling Request Monitoring

**Purpose:** Track HTTP polling frequency and success/failure patterns

```bash
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190 \
  'docker logs -f --tail 0 xrpl-monitor-collector 2>&1 | \
   grep -E "HTTP Request: POST http://localhost:5005|State transition|Error getting server_info" --line-buffered | \
   while read line; do echo "[$(date +%H:%M:%S)] $line"; done'
```

**Output Example:**
```
[07:25:40] HTTP Request: POST http://localhost:5005 "HTTP/1.1 200 OK"
[07:25:45] HTTP Request: POST http://localhost:5005 "HTTP/1.1 200 OK"
[07:26:29] Connection appears stuck (3 heartbeat failures), forcing reconnection
[07:26:30] HTTP Request: POST http://localhost:5005 "HTTP/1.1 200 OK"
```

**Use Case:** Verify HTTP polling intervals and detect retry behavior

#### 4. Comprehensive State + Metrics Monitoring

**Purpose:** Monitor state, peers, disconnects, and metric cardinality simultaneously

```bash
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190 'bash -s' << 'EOF'
echo "=== Starting continuous monitoring (will run for 5 minutes) ==="
echo "Start time: $(date '+%H:%M:%S')"
echo ""

END_TIME=$(($(date +%s) + 300))

while [ $(date +%s) -lt $END_TIME ]; do
    TIMESTAMP=$(date '+%H:%M:%S')

    # Get rippled state
    RIPPLED_STATE=$(rippled server_info 2>/dev/null | jq -r '.result.info.server_state // "ERROR"')
    RIPPLED_PEERS=$(rippled server_info 2>/dev/null | jq -r '.result.info.peers // "ERROR"')

    # Get dashboard metrics
    VM_STATE=$(curl -s "http://localhost:8428/api/v1/query?query=xrpl_validator_state_info" | jq -r '.data.result[0].metric.state // "N/A"')
    VM_SERIES_COUNT=$(curl -s "http://localhost:8428/api/v1/query?query=xrpl_validator_state_info" | jq '.data.result | length')
    VM_PEERS=$(curl -s "http://localhost:8428/api/v1/query?query=xrpl_peer_count" | jq -r '.data.result[0].value[1] // "N/A"')
    VM_DISCONNECTS=$(curl -s "http://localhost:8428/api/v1/query?query=xrpl_peer_disconnects_total" | jq -r '.data.result[0].value[1] // "N/A"')

    echo "[$TIMESTAMP] rippled: $RIPPLED_STATE (peers=$RIPPLED_PEERS) | dashboard: $VM_STATE (peers=$VM_PEERS, disconnects=$VM_DISCONNECTS, series=$VM_SERIES_COUNT)"

    # Alert on issues
    if [ "$VM_SERIES_COUNT" != "1" ]; then
        echo "  ⚠️  WARNING: Pubkey metric has $VM_SERIES_COUNT series (expected 1)"
    fi

    sleep 5
done

echo ""
echo "=== Monitoring complete at $(date '+%H:%M:%S') ==="
EOF
```

**Use Case:** Comprehensive monitoring including peer tracking and cardinality issues (Fix #1)

### Interpreting Results

**Expected Behavior (AFTER Issue #7 fix deployed):**
1. rippled goes OFFLINE (restart initiated)
2. Dashboard updates to "disconnected" within 5-10 seconds ✅ TARGET
3. rippled comes back "connected" within 15-30 seconds
4. Dashboard updates to "connected" within 5-10 seconds of rippled ✅ TARGET
5. Total dashboard lag: 10-20 seconds

**Actual Behavior (BEFORE fix deployed - observed on 2025-11-25):**
1. rippled goes OFFLINE
2. Dashboard stays stuck on old state for 40-60 seconds ❌ ISSUE
3. Dashboard finally updates to current state
4. Total dashboard lag: 52-108 seconds ❌ UNACCEPTABLE

**Key Timing Metrics:**
- **OFFLINE → Dashboard Update:** Should be <15 seconds (was 52-108s)
- **Connected → Dashboard Update:** Should be <10 seconds (was 19-59s)
- **State Change Reaction:** Should be <5 seconds (HTTP poll interval)

### Deployment Verification Checklist

After deploying Issue #7 fix to OCI:

```bash
# 1. Verify code is deployed
ssh ubuntu@64.181.206.190 'grep -A 5 "max_retries" ~/projects/xrpl-validator-dashboard-v3/src/monitor/http_poller.py'
# Expected: max_retries = 2 (not 3)

# 2. Rebuild collector container
ssh ubuntu@64.181.206.190 'cd ~/projects/xrpl-validator-dashboard-v3 && docker compose up -d --build collector'

# 3. Verify new image is running
ssh ubuntu@64.181.206.190 'docker ps --filter name=collector --format "{{.Image}} ({{.CreatedAt}})"'
# Expected: Image created after deployment

# 4. Start monitoring script (run in background)
# Use script #1 or #4 above

# 5. Trigger rippled restart
ssh ubuntu@64.181.206.190 'docker restart rippled'

# 6. Analyze results
# Look for "✓ MATCH" to appear within 10-15 seconds of restart
```

### Historical Test Data

See Issue #7 "Test Results" section for actual restart timing data captured on 2025-11-25.

---

## 🐛 Issue & Fix Log

This section tracks all non-trivial issues, attempted solutions (including what DIDN'T work), and final fixes. The goal is to prevent wasting time repeating failed approaches.

### How to Use This Log

**When to Add an Entry:**
- Problem took >30 minutes to debug
- You tried multiple approaches before finding the solution
- The issue might recur or similar problems might arise
- The solution is non-obvious

**What to Include:**
1. **Symptom** - What the user sees (the observable problem)
2. **Root Cause** - Technical explanation of WHY it happens
3. **Attempted Fixes** - What you tried that DIDN'T work (and why it failed)
4. **Final Solution** - What actually worked (and why)
5. **Verification** - Commands to prove it's fixed
6. **Prevention** - How to avoid this in the future
7. **References** - File paths, line numbers, commit hashes

### Issue Template (Copy & Paste)

```markdown
#### Issue #X: [Short Description] (YYYY-MM-DD)

**Symptom:**
[What the user sees - the observable problem]

**Root Cause:**
[Technical explanation of WHY it happens]

**Attempted Fixes (What DIDN'T Work):**
1. ❌ **[Approach 1]** - Rejected because:
   - [Reason 1]
   - [Reason 2]

2. ❌ **[Approach 2]** - Tried but failed because:
   - [Reason 1]
   - [Reason 2]

**Final Solution (What WORKED):**
- [What you changed]
- [Why it worked]
- Result: [Measurable improvement]

**Verification:**
```bash
[Commands to verify the fix works]
```

**Prevention:**
- [Lesson 1: How to avoid this]
- [Lesson 2: What to watch for]

**Files Modified:**
- `path/to/file.py` (lines X-Y)

**Commit:** `abc1234`
```

---

### Logged Issues

#### Issue #7: Dashboard State Delays During rippled Restart (2025-11-25)

**Symptom:**
Dashboard took 52+ seconds to update state after rippled restart instead of target 5-10 seconds. User observed dashboard showing "proposing" for nearly a minute after rippled went offline.

**Root Cause:**
HTTP polling retry logic was too slow during restart window:
- Configured to poll every 5 seconds
- Retry logic: 3 attempts × 5s timeout + exponential backoff (0.5s, 1s, 2s) = ~10.5s per failed poll
- During restart, 3-4 failed polls in sequence created 35+ second gaps
- Timeline example:
  - 07:30:26 - Last successful poll before restart
  - 07:30:29 - rippled goes OFFLINE
  - 07:30:33 - First poll fails (~10.5s total with retries)
  - 07:30:39 - Second poll fails (~10.5s)
  - 07:30:46 - Third poll fails (~10.5s)
  - 07:31:01 - First successful poll (35 second gap!)

**Attempted Fixes (What DIDN'T Work):**
1. ❌ **Increasing polling frequency** - Rejected without trying because:
   - Would hammer rippled during normal operation unnecessarily
   - Doesn't address the root cause (slow retry logic)
   - Just masks the problem with more frequent attempts
   - Could impact rippled performance

2. ❌ **Relying on WebSocket reconnection** - Inadequate because:
   - WebSocket heartbeat takes ~60s to detect dead connections
   - Doesn't help during the restart window
   - HTTP polling is still the bottleneck for state updates

**Final Solution (What WORKED):**
Optimized retry parameters in `src/monitor/http_poller.py`:
- Reduced retry attempts: 3 → 2
- Reduced timeout: 5s → 2s (localhost should respond instantly)
- Changed retry delay: exponential backoff (0.5s, 1s, 2s) → fixed 0.2s
- Changed logging: WARNING → DEBUG (expected failures during restart)
- Why it worked: Reduced total retry time from ~10.5s to ~4.4s per failed attempt
- Result: Expected dashboard update time 10-15 seconds (was 52+ seconds)

**Verification:**
```bash
# Monitor restart timing on OCI compute
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190 'bash -s' << 'EOF'
for i in {1..60}; do
    TS=$(date '+%H:%M:%S')
    RIPPLED=$(rippled server_info 2>/dev/null | jq -r '.result.info.server_state // "OFFLINE"')
    VM=$(curl -s "http://localhost:8428/api/v1/query?query=xrpl_validator_state_value" | jq -r '.data.result[0].value[1] // "N/A"')

    case $VM in
        0) VM_STATE="disconnected" ;;
        1) VM_STATE="connected" ;;
        2) VM_STATE="syncing" ;;
        3) VM_STATE="tracking" ;;
        4) VM_STATE="full" ;;
        5) VM_STATE="validating" ;;
        6) VM_STATE="proposing" ;;
        *) VM_STATE="N/A($VM)" ;;
    esac

    printf "[$TS] rippled: %-12s | dashboard: %-15s\n" "$RIPPLED" "$VM_STATE"
    sleep 2
done
EOF

# Expected: Dashboard updates to "connected" within 10-15 seconds of rippled restart
```

**Prevention:**
- Always consider retry logic impact on time-sensitive operations
- Use aggressive timeouts for localhost connections (2s max, should be instant)
- Use fixed retry delays for predictable behavior during restarts
- Log expected failures at DEBUG level to avoid log noise
- Test restart scenarios early in development

**Files Modified:**
- `src/monitor/http_poller.py` (lines 224-275) - Added `_get_server_info_direct_http()` method
- `Dockerfile` (line 55) - Added `PYTHONDONTWRITEBYTECODE=1`

**Commit:** `ffe149e`

**Test Results (2025-11-25):**

Monitoring captured THREE actual rippled restarts showing the issue is STILL PRESENT:

1. **Restart at 07:01:15** (BEFORE fix deployed):
   - rippled OFFLINE at 07:01:15
   - rippled connected at 07:01:31 (16 seconds)
   - Dashboard updated to "connected" at 07:03:03 (1 minute 48 seconds later!)
   - **Total delay: ~108 seconds** ❌

2. **Restart at 07:30:29** (BEFORE fix deployed):
   - rippled OFFLINE at 07:30:29
   - rippled connected at 07:30:53 (24 seconds)
   - Dashboard showed "disconnected" at 07:31:21-07:31:25
   - Dashboard updated to "connected" at 07:31:28
   - **Total delay: ~59 seconds** ❌

3. **Restart at 07:25:32** (Incomplete data - dashboard already mismatched)
   - Dashboard stuck on "proposing" while rippled was "connected"
   - Dashboard corrected at 07:25:51 (19 second delay)

**Analysis:**
- All three restarts show 52-108 second delays
- This confirms the optimization in commit `ffe149e` has **NOT been deployed to OCI**
- The collector container needs to be rebuilt with `docker compose up -d --build collector`

**Next Steps:**
1. Deploy the optimized code to OCI compute
2. Rebuild collector container: `docker compose up -d --build collector`
3. Monitor next restart to verify 10-15 second target is achieved
4. Update this section with post-deployment test results

---

#### Issue #8: Double Display of Release Version and Pubkey During rippled Version Change (2025-11-29)

**Symptom:**
When rippled was upgraded/downgraded (e.g., 2.6.1 → 2.6.2), the Release Version and Pubkey panels briefly showed BOTH the old and new values for ~30 seconds before settling to the new value. This looked unprofessional and confusing.

**Root Cause:**
VictoriaMetrics keeps time series "alive" for a staleness period after the last sample. When the `build_version` label changed (from 2.6.1 to 2.6.2), these became TWO separate time series:
- `xrpl_validator_state_info{build_version="2.6.1"}` (stale but still "alive")
- `xrpl_validator_state_info{build_version="2.6.2"}` (new)

Both were returned by instant queries until the old series aged out.

**Attempted Fixes (What DIDN'T Work):**
1. ❌ **`last_over_time()` query wrapper** - Still returned multiple series because it returns the last sample PER series, not the single most recent series overall.

2. ❌ **`topk(1, ...)` query** - Still showed doubles briefly because both series had the same value (1) during the overlap period.

3. ❌ **Grafana `limit` transformation** - Broke other panels (Agreements showed "unknown") because it affected the data pipeline in unexpected ways. Required full reinstall to recover.

**Final Solution (What WORKED):**
Move Release Version and Pubkey to the **State Exporter** instead of VictoriaMetrics:
- State Exporter already calls `server_info` every 2 seconds for state
- Added extraction of `build_version` and `pubkey_validator` from same response
- New metrics: `xrpl_build_version_realtime`, `xrpl_pubkey_realtime`
- Dashboard panels now query State Exporter datasource directly
- Result: Always returns exactly ONE value (no stale series issue)
- Bonus: Real-time updates (~2s instead of 5-60s)

**Verification:**
```bash
# Check State Exporter exposes the new metrics
curl -s http://localhost:9103/metrics | grep -E "xrpl_build_version|xrpl_pubkey"

# Expected output:
# xrpl_build_version_realtime{instance="validator",version="2.6.2"} 1
# xrpl_pubkey_realtime{instance="validator",pubkey="nHD3h..."} 1

# Test query API
curl -s 'http://localhost:9103/api/v1/query' --data-urlencode 'query=xrpl_build_version_realtime' | jq '.data.result | length'
# Expected: 1 (single result)

# Test by restarting rippled and watching dashboard - should show single value only
```

**Prevention:**
- For metrics that need real-time display of label values, use State Exporter (bypasses VictoriaMetrics stale series behavior)
- Never use VictoriaMetrics instant queries for metrics where label values change frequently
- Test Grafana transformations carefully - they can have cascading effects on other panels
- Always backup dashboard before making query/transformation changes

**Files Modified:**
- `src/exporters/state_exporter.py` - Added build_version and pubkey_validator extraction and metrics
- `config/grafana/provisioning/dashboards/xrpl-validator-main.json` - Updated panels to use State Exporter
- `config/grafana/provisioning/dashboards/xrpl-validator-main.json.template` - Same updates

**Additional Changes:**
- Changed `noValue` from "N/A" to "Unknown" for Release Version, Pubkey, Ledger DB, and Ledger NuDB panels

**Commit:** `b2e431d`

---

#### Issue #6: Validation Counts Reset After Restart (2025-11-15)

**Symptom:**
After restarting the collector container, validation counts and agreement percentages reset to zero instead of preserving historical values. User saw counts drop from 9,340 to ~10 after restart.

**Root Cause:**
The validation recovery logic had two steps:
1. **Gauge Recovery** (Step 3): Successfully recovered aggregate counts from VictoriaMetrics ✅
2. **Event Recovery** (Step 4): Attempted to rebuild internal deques from individual `xrpl_validation_event` metrics ❌

Event recovery expected `ledger_index` labels on validation events, but these labels were intentionally removed to prevent cardinality explosion (25k+ time series per day = 638M data points). Without `ledger_index` labels, event recovery found zero events and returned early, leaving internal deques empty. When new validations arrived, they started counting from zero, overwriting the successfully recovered gauge values.

**Attempted Fixes (What DIDN'T Work):**
1. ❌ **Rebuilding deques from individual validation events** - Impossible because:
   - Required `ledger_index` labels that were deliberately removed
   - Adding labels back would create cardinality explosion
   - Can't rebuild event-by-event history without individual event tracking

**Final Solution (What WORKED):**
Removed Step 4 (event recovery) entirely from `src/handlers/validations_handler.py`:
- Gauge recovery in Step 3 already provides accurate counts
- Internal deques rebuild naturally as new validations arrive
- Dashboard shows correct recovered values immediately from gauges
- Why it worked: Gauges are the source of truth, deques are just working memory

**Verification:**
```bash
# Check current values
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_validation_agreements_24h' | jq -r '.data.result[0].value[1]'

# Restart collector
docker compose restart collector

# Wait 5 seconds for recovery
sleep 5

# Check logs - should show successful recovery
docker compose logs collector --tail=30 | grep "Agreement gauge recovery"
# Expected: "Agreement gauge recovery complete: 6/6 metrics restored"

# Verify values persisted (not reset to ~0-10)
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_validation_agreements_24h' | jq -r '.data.result[0].value[1]'
# Should show same or higher value (not reset)
```

**Prevention:**
- When removing metric labels, audit all code that depends on those labels
- Separate "working memory" (deques) from "source of truth" (persisted metrics)
- Recovery logic should only restore what can be reliably recovered
- Accept that some internal state will be lost on restart (and design around it)

**Files Modified:**
- `src/handlers/validations_handler.py` (lines 121-132) - Removed event recovery step

**Commit:** (part of validation persistence improvements, 2025-11-15)

---

#### Issue #9: Empty Ports in scrape.yml and StateExporter Wrong Port (2025-11-30)

**Symptom:**
After git pull and running `./manage.sh update`, multiple dashboard panels showed "-" (no data):
- State, Pubkey, Total Peers, Outbound/Inbound/Insane Peers, Peer Latency, Proposers, Quorum, Consensus
- CPU Busy showed "N/A"
- All scrape targets showed `up=0`

**Root Cause (Two Issues):**

1. **scrape.yml had empty ports** - The `envsubst` command was used without `export`:
   ```bash
   # What manage.sh was doing (BROKEN):
   NODE_EXPORTER_PORT=9100  # Not exported!
   envsubst < template > output  # envsubst only sees EXPORTED variables
   # Result: targets: ['localhost:'] - empty port!

   # What it should do (FIXED):
   export NODE_EXPORTER_PORT=9100  # Must be exported
   envsubst < template > output
   # Result: targets: ['localhost:9100'] - correct!
   ```

2. **StateExporter datasource pointed to wrong port** - datasource.yml had:
   ```yaml
   # WRONG:
   url: http://localhost:9102  # This is uptime-exporter!

   # CORRECT:
   url: http://localhost:9103  # state-exporter
   ```

**Attempted Fixes (What DIDN'T Work):**
1. ❌ **Restarting containers** - Didn't help because the underlying config files were wrong
2. ❌ **Just fixing scrape.yml manually** - Fixed vmagent but StateExporter datasource was still wrong

**Final Solution (What WORKED):**

1. **Added `export` to all port variables** in manage.sh:
   ```bash
   export NODE_EXPORTER_PORT=${NODE_EXPORTER_PORT:-9100}
   export STATE_EXPORTER_PORT=${STATE_EXPORTER_PORT:-9102}
   # etc.
   ```

2. **Created datasource.yml.template** with port placeholders:
   ```yaml
   url: http://localhost:${STATE_EXPORTER_PORT}
   ```

3. **Updated install.sh** to generate both configs from templates:
   ```bash
   envsubst < scrape.yml.template > scrape.yml
   envsubst < datasource.yml.template > datasource.yml
   ```

4. **Added both generated files to .gitignore** - Prevents git pull conflicts

5. **Changed update flow to menu-driven** (option 10):
   - User runs `git pull` first (sees what changed)
   - Then `./manage.sh` → option 10 (applies update)
   - Technical users prefer visibility over automation

**Verification:**
```bash
# Check scrape.yml has correct ports (not empty)
cat config/vmagent/scrape.yml | grep "targets:"
# Should show: - targets: ['localhost:9104'] (or whatever port)

# Check datasource.yml has correct StateExporter port
cat config/grafana/provisioning/datasources/datasource.yml | grep -A2 "StateExporter"
# Should show: url: http://localhost:9103

# Check all targets are up
curl -s http://localhost:8427/targets | head -10
# All should show "state=up"

# Test state metric via Grafana
curl -s -u admin:admin2 'http://localhost:3003/api/datasources/proxy/uid/state-exporter/api/v1/query?query=xrpl_state_realtime_value' | jq '.data.result[0].value[1]'
# Should return "7" (proposing)
```

**Prevention:**
- Always use `export` before calling `envsubst`
- Test template generation with: `source .env && export VAR=value && envsubst < template`
- Keep generated files in .gitignore to prevent merge conflicts
- Document the template → generated file relationship

**Files Modified:**
- `manage.sh` - Added export, added update_dashboard_menu, enhanced show_status
- `install.sh` - Added template generation logic
- `.gitignore` - Added datasource.yml
- `config/grafana/provisioning/datasources/datasource.yml.template` - New file
- `docs/UPDATING.md` - Updated documentation

**Commit:** `71d4d60`

---

**Last Updated:** 2025-11-30
