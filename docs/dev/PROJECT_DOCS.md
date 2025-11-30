# XRPL Monitor v3.0 - Project Status

**Code Name:** XRPL Sentinel 🛡️
**Last Updated:** 2025-11-12
**Status:** Development - Documentation Phase

---

## Current Development Session

### Session Date: 2025-11-13

**Work Completed Today:**

1. **Real-time Dashboard Improvements**
   - Fixed Current Ledger panel to update every 3-5 seconds (was jumping by 8+ ledgers)
   - Enabled 1-second dashboard refresh (added `GF_DASHBOARDS_MIN_REFRESH_INTERVAL=1s`)
   - Changed ledger handler to flush metrics immediately (`flush_immediately=True`)
   - Converted 16 panels from range to instant queries for real-time display
   - Reorganized dashboard into 4 logical rows with clear information flow
   - Changed Ledger Age and Peer Latency panels to gauge type with thresholds

2. **Dashboard Theme System**
   - Created fully transparent theme (all panels transparent)
   - Created fully opaque theme (all panels with solid backgrounds)
   - Built secure theme switcher script with credential prompting
   - Implements instant API-based switching (no 10-second wait)
   - Credentials never saved, only used for API call
   - Fixed dashboard titles: "XRPL Validator Dashboard - Transparent/opaque"

3. **Alert Folder Cleanup**
   - Renamed alert folders from random UIDs to proper names:
     - `af3s82tfr6ghsb` → `XRPL Validator Critical Alerts`
     - `bf3rvspe2vwg0c` → `XRPL Validator Network Alerts`
     - `bf3s82ted8hkwb` → `XRPL Validator Performance Alerts`

4. **Documentation Updates**
   - Updated DASHBOARD_THEMES.md with secure credential handling section
   - Added instant theme switching documentation
   - Added Dashboard Features section (real-time updates, 4-row layout)
   - Updated README.md with theme system in features and documentation links
   - Updated roadmap: removed migration script, prioritized testing

5. **Resource Usage Monitoring**
   - Created automated monitoring script (`scripts/monitor_resources.sh`)
   - Tracks RAM, CPU, and disk usage for all containers
   - Logs timestamped reports to `logs/resource_monitoring.log`
   - **Surprise Finding:** RAM usage DECREASED to ~594 MiB (was 729 MiB claim)
     - 18% less RAM despite 1-second refresh and instant queries!
   - Current metrics (2025-11-13):
     - Total RAM: 593.57 MiB
     - Total Disk: 88.22 MB (will grow over 30 days)
   - Need to monitor for 30 days to get accurate disk usage comparison

**Commits Pushed:**
- `acad21c` - Reorganize dashboard layout into logical 4-row structure
- `13bda42` - Add exit option to theme switcher script
- `448d3ba` - Complete dashboard theme system with secure credential handling
- `5a7a9b0` - Update documentation for real-time dashboard and theme switching
- `6d8937d` - Update roadmap: Skip migration, prioritize testing for v3.0 release
- `0b622bf` - Add comprehensive pre-release testing plan to PROJECT.md

6. **Real-Time Validation Metrics** (Session Continued)
   - Changed validations_handler.py to flush metrics immediately (was every 10 seconds)
   - Created backup: `validations_handler.py.backup-before-immediate-flush`
   - Converted 6 validation agreement panels to instant queries (1h and 24h metrics)
   - Converted Validations Sent, Ledgers Per Minute, Peer Disconnects to instant queries
   - Changed panel decimals: Validations Sent (1→0), Ledgers Per Minute (1→0)
   - Synchronized both dashboard themes with identical query configurations

7. **Dashboard Theme System Enhancements**
   - Updated theme switcher script to emphasize HARD REFRESH requirement (Ctrl+Shift+R)
   - Fixed browser caching issue causing theme switches to appear not working
   - Both transparent and opaque themes now fully synced and tested

8. **MAJOR DISCOVERY: Real-Time State Monitoring Validates**
   - User confirmed: "I just updated 4 to equal FULL. Now with the faster refresh it still shows PROPOSING."
   - Real-time monitoring (1-second refresh + immediate flush) is fast enough to catch actual state 6 transitions
   - **State 4→PROPOSING mapping workaround is now obsolete!**
   - Dashboard can use accurate mappings: state 4 = FULL, state 6 = PROPOSING
   - During consensus, dashboard catches actual state 6 (PROPOSING) in real-time
   - This validates v3.0's technical architecture and design decisions

9. **Documentation Updates - State Mapping Cleanup**
   - Updated README.md section "⚠️ Important Note: Server State Display"
   - Updated docs/FAQ.md line 258 (removed state 4→PROPOSING mapping)
   - Updated docs/METRICS.md:
     - Changed state 4 table display from "PROPOSING*" to "FULL"
     - Replaced "Understanding State 4" section with "Understanding Real-Time State Monitoring"
     - Updated healthy values: "State 4 (`full`) or State 6 (`proposing`) - both indicate active participation"
   - Updated docs/RELEASE_NOTES.md:
     - Changed feature bullet to "Real-time state monitoring"
     - Replaced "State 4 Display" section with "Real-Time State Monitoring"
   - All documentation now reflects accurate state mappings without workarounds

10. **Smart Validation Counter with Rippled Restart Detection** (Session Continued - Late Evening)
   - Implemented Option 3: Hybrid approach combining recovery + restart detection
   - Added `_recover_validations_total_counter()` method in validations_handler.py
   - Added `_try_recover_validations_counter()` helper method
   - **Restart detection logic:**
     - Queries rippled uptime from 5 minutes ago using VictoriaMetrics range query
     - Compares with current rippled uptime
     - If uptime decreased → rippled restarted → reset counter to 0
     - If uptime increased → rippled still running → recover counter from VictoriaMetrics
     - Uses 120-second tolerance for clock skew and uptime rounding
   - **Testing:**
     - Successfully tested monitor restart: counter recovered value of 12
     - Log confirmed: "Rippled still running: uptime 187140s (was 186900s 300s ago)"
     - Container rebuild required (code not volume-mounted)
   - **Dashboard updates:**
     - Updated "Validations Sent" panel description in both themes
     - New description: "Total validations sent by this validator since rippled last restarted. Survives monitor restarts."
     - Exported both opaque and transparent dashboard templates
   - **Documentation:**
     - Updated docs/METRICS.md with smart counter recovery explanation
     - Added "How restart detection works" section
     - Architecture docs reviewed (no updates needed - implementation detail)

**Commits Pushed:**
- `1883d64` - Remove state 4→PROPOSING mapping workaround from documentation
- `01d6b03` - Enable real-time validation metric updates with instant queries
- `f645b48` - Implement smart validation counter with rippled restart detection
- `d0f4791` - Update active dashboard with Validations Sent panel description

**Next Session Testing Plan:**
- [ ] Set up OCI compute instance for testing
- [ ] Run full installation test on clean OCI compute
- [ ] Test rippled restart detection by restarting rippled on OCI (non-production)
- [ ] Verify counter resets to 0 on rippled restart
- [ ] Verify counter survives monitor restarts
- [ ] Document test results

**Action Items for Future Sessions:**
- [ ] Monitor resource usage with immediate validation flushing via `./scripts/monitor_resources.sh`
- [ ] Run `./scripts/monitor_resources.sh` every 3-7 days to track resource usage
- [ ] After 30 days, compare disk usage with v2.0 (9.5 GB) and original v3.0 claim (70 MB)
- [ ] Update README comparison table with actual measured values
- [ ] Optional: Set up cron job to run monitoring script automatically

---

### Previous Session: 2025-11-12

**Work Completed:**

1. **Documentation Enhancements**
   - Added server states reference table to FAQ (7 states: disconnected through proposing)
   - Reorganized README comparison table (moved Deployment to improvements section)
   - Added detailed same-host requirement FAQ with technical rationale
   - Cross-referenced FAQ from README Quick Start section
   - Added Mermaid sequence diagram to "What does the installer do?" FAQ
   - Enhanced installer diagram with Ubuntu box grouping and dashboard access flow
   - Added kiosk mode FAQ entry with URL parameter and keyboard shortcut methods
   - Enhanced installer section with System Stack Components list and Docker Hub actor
   - Added pinned versions NOTE with link to UPGRADE_GUIDE.md
   - Renamed Grafana to "XRPL Monitor [System Stack]" in installer diagram
   - Moved Docker Hub to right side of installer diagram
   - Corrected all component versions (Grafana 12.1.1, VictoriaMetrics 1.129.0)
   - Created comprehensive UPGRADE_GUIDE.md with version management strategy
   - All changes committed and pushed to GitHub

2. **Dashboard UX Improvements**
   - Added fixed 5-minute time ranges to 26 stat panels
   - Added fixed 5-minute time ranges to 15 gauge panels
   - Hidden time override labels (no "Last 5 minutes" text covering panel titles)
   - Total: 41 real-time panels configured for optimal UX
   - Created backup: `dashboards/xrpl-validator-main.json.backup-last-known-good-20251112-000539`
   - All changes committed and pushed to GitHub

**Commits Pushed:**
- `102f4f4` - docs: Add server states reference table to FAQ
- `ad13f32` - docs: Move Deployment to improvements section in comparison table
- `a7f7252` - docs: Add detailed FAQ explaining same-host requirement
- `27f7522` - docs: Add FAQ link to same-host requirement in Quick Start
- `b00f8c0` - feat(dashboard): Add fixed 5m time range to real-time stat panels
- `e5d4110` - fix(dashboard): Hide time override labels to preserve panel titles
- `f27b2e6` - feat(dashboard): Add fixed 5m time range to real-time gauge panels
- `0e392dc` - docs: Add Mermaid flowchart to installer FAQ entry
- `fe2d2a7` - docs: Convert installer diagram to compact sequence diagram
- `6bcb63a` - docs: Add Ubuntu box and dashboard access flow to sequence diagram
- `2e0af74` - docs: Add kiosk mode FAQ entry with full-screen display instructions
- `4413ee1` - docs: Mark kiosk mode documentation task as complete
- `a734b37` - docs: Update installer diagram with Docker Hub source and system stack details
- `c5ccb01` - docs: Move Docker Hub to right side of installer diagram
- `aa44135` - docs: Update FAQ with actual running container versions
- `b227cde` - docs: Update PROJECT.md with latest session work
- `8a11944` - docs: Create UPGRADE_GUIDE.md for component version management

---

## Project Overview

### Version: 3.0.0 (Development)

XRPL Monitor is a complete architectural rewrite of the XRPL Validator Dashboard featuring:
- Real-time WebSocket streams (0s latency vs 3-6s in v2.0)
- xrpl-py integration (official XRPL Python library)
- VictoriaMetrics single time-series database
- Event-driven async Python architecture
- 92% fewer HTTP requests (3.2/min vs 42/min)
- Fully containerized deployment

---

## Development Progress

### Completed ✅

**Core Infrastructure:**
- [x] Project setup and structure
- [x] VictoriaMetrics integration
- [x] xrpl-py WebSocket client (AsyncWebsocketClient)
- [x] xrpl-py HTTP client (AsyncJsonRpcClient)
- [x] Dual protocol support (WebSocket + HTTP)

**WebSocket Streams (5 total):**
- [x] Ledger stream (instant ledger close notifications)
- [x] Server stream (state changes, load factor updates)
- [x] Peer status stream (peer connections/disconnections)
- [x] Validations stream (real-time validation tracking)
- [x] Consensus stream (consensus performance metrics)

**HTTP Polling:**
- [x] server_info (5s interval - performance metrics)
- [x] peers (60s interval - peer details)
- [x] server_state (5min interval - database accounting)

**Filesystem Monitoring:**
- [x] Database size tracking (db/nudb every 5 minutes)
- [x] Volume mount integration (/var/lib/rippled)

**Metrics & Storage:**
- [x] All 43 v2.0 metrics supported (100% parity)
- [x] VictoriaMetrics write API integration
- [x] Counter persistence (recovered from VictoriaMetrics on restart)
- [x] Metrics validation (tested against live rippled node)

**Dashboard & Visualization:**
- [x] Grafana dashboard created (xrpl-validator-main.json)
- [x] Provisioning system (auto-import dashboards)
- [x] VictoriaMetrics datasource configuration
- [x] Real-time panel UX (41 panels with fixed 5m time ranges)
- [x] Time override labels hidden (clean panel titles)

**Alerting:**
- [x] 14 alert rules provisioned (5 Critical, 3 Network, 6 Performance)
- [x] Multi-channel notifications (Email, Discord, Slack, Teams, Telegram, PagerDuty, Webhooks)
- [x] Auto-provisioned alert rules on installation

**Documentation:**
- [x] README.md (comprehensive overview with v2.0 comparison)
- [x] FAQ.md (frequently asked questions, server states, same-host requirement)
- [x] METRICS.md (complete metrics reference)
- [x] INSTALLATION.md (installation guide)
- [x] V2_VS_V3_COMPARISON.md (detailed comparison guide)
- [x] RIPPLED-CONFIG.md (rippled configuration guide)
- [x] DOCKER_ADVANCED_DEPLOYMENT.md (Docker deployment guide)
- [x] DOCKER_INSTALL.md (Docker installation troubleshooting)

**Installation:**
- [x] Installation script (install.sh)
- [x] Docker Compose configuration
- [x] Port conflict detection
- [x] Email configuration
- [x] Auto-provisioning of Grafana

---

### In Progress 🚧

**Current Focus:**
- Documentation review and refinement

---

### Pending ⏳

**Pre-Release Tasks:**
- [ ] Migration script from v2.0 (optional - clean install recommended)
- [ ] Formal testing suite (pytest, integration tests)
- [ ] Performance benchmarking
- [ ] Beta testing with validator operators

**Documentation Tasks:**
- [x] Test and document Grafana kiosk mode options (keyboard shortcuts, URL parameters)
  - Documented URL parameter (`&kiosk`)
  - Documented keyboard shortcuts (`v` then `k`, or `d` + `k`)
  - Added comprehensive FAQ entry with use cases and tips
  - Documented exit method (Esc key)

**Future Enhancements (v3.1+):**
- [ ] Multi-validator support (see architecture notes below)
- [ ] Custom alert rules
- [ ] Mobile-responsive dashboards
- [ ] Historical data comparison
- [ ] Remote deployment option (skip db monitoring)
- [ ] Public production deployment with Cloudflare (see `.project/PRODUCTION-DEPLOYMENT-PLAN.md`)

**Multi-Instance Architecture (Future Enhancement):**

The current architecture supports running multiple XRPL Monitor instances on the same machine to monitor multiple validators simultaneously. This capability is proven by running dev and prod stacks side-by-side.

**Key Design Principles:**
- **Host networking** - All containers use `network_mode: host` for simplicity
- **Port isolation** - Each instance uses unique, non-overlapping ports
- **Shared components** - Node Exporter can be shared (system metrics)
- **Independent data** - Each instance has separate VictoriaMetrics database
- **Clear naming** - Container names include instance identifier (e.g., `-validator1`, `-validator2`)

**Port Allocation Strategy:**
```
Instance 1 (Validator A):
- Grafana:         localhost:3003
- VictoriaMetrics: localhost:8428
- Collector:       writes to VM on 8428

Instance 2 (Validator B):
- Grafana:         localhost:3004
- VictoriaMetrics: localhost:8429
- Collector:       writes to VM on 8429

Instance N (Validator N):
- Grafana:         localhost:300(2+N)
- VictoriaMetrics: localhost:842(7+N)
```

**Directory Structure Example:**
```
/home/grapedrop/projects/
├── xrpl-monitor-validator1/
│   ├── compose/
│   ├── data/
│   └── provisioning/
├── xrpl-monitor-validator2/
│   ├── compose/
│   ├── data/
│   └── provisioning/
└── xrpl-monitor-validatorN/
    ├── compose/
    ├── data/
    └── provisioning/
```

**Benefits:**
- ✅ Monitor multiple validators from single machine
- ✅ Each validator gets isolated metrics storage
- ✅ Independent start/stop/upgrade cycles
- ✅ No port conflicts with careful planning
- ✅ Scales to 5-10 validators per machine (resource dependent)

**Resource Scaling:**
- **Per instance**: ~70 MB disk + ~400 MB RAM
- **5 validators**: ~350 MB disk + ~2 GB RAM
- **10 validators**: ~700 MB disk + ~4 GB RAM

**Implementation Notes:**
- Each instance monitors a different rippled node (different host/port)
- Container naming: `xrpl-monitor-{instance}-{service}`
- Docker Compose project names must be unique per instance
- Grafana root URLs must be unique (different subdomains or ports)

---

## Technical Architecture

### Technology Stack

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **Monitor** | Python 3.8+ (async/await) | Event-driven monitoring |
| **XRPL Client** | xrpl-py 4.3+ | Official XRPL library |
| **Database** | VictoriaMetrics | Time-series metrics storage |
| **Dashboards** | Grafana 10+ | Visualization and alerting |
| **Container** | Docker Compose | Service orchestration |

### Metrics Coverage

**Total: 43 metrics** (100% v2.0 parity)

| Category | Metrics | Source |
|----------|---------|--------|
| Node State | 4 | WebSocket `server` stream |
| Ledger | 5 | WebSocket `ledger` stream |
| Peer | 7 | WebSocket `peer_status` + HTTP `peers` |
| Performance | 4 | HTTP `server_info` |
| Transaction | 1 | WebSocket `ledger` stream |
| Validation | 11 | WebSocket `validations` stream |
| DB State Accounting | 2 | HTTP `server_state` |
| System | 3 | HTTP `server_info` + local tracking |
| Database | 2 | HTTP `server_state` |
| Counters | 3 | Local event tracking |
| Info | 1 | HTTP `server_state` |

**WebSocket Coverage:** 51-63% of metrics from real-time streams

---

## Key Improvements Over v2.0

| Aspect | v2.0 | v3.0 | Improvement |
|--------|------|------|-------------|
| **HTTP Requests** | 42/min | 3.2/min | ⬇️ 92% reduction |
| **Latency** | 3-6 seconds | 0s (instant) | ✅ Real-time |
| **Code Complexity** | Manual JSON | xrpl-py classes | ✅ 60% less code |
| **Database** | 2 (SQLite + Prometheus) | 1 (VictoriaMetrics) | ✅ Single database |
| **RAM Usage** | ~609 MB | ~729 MB | +120 MB (negligible) |
| **Disk Usage (30d)** | 9.5 GB | 70 MB | ⬇️ **99% reduction** |
| **Maintenance** | We maintain | XRPL team (xrpl-py) | ✅ Lower burden |
| **Deployment** | Mixed (filesystem + Docker) | Fully containerized | ✅ `docker compose` only |
| **WebSocket** | None | 5 streams | 🎉 Real-time event streams |
| **Type Safety** | None | Full type hints | 🎉 Better IDE support |
| **Alerting** | None | 12 auto-provisioned rules | 🎉 Built-in monitoring |
| **Alert Channels** | None | 6+ channels | 🎉 Multi-channel notifications |
| **Counter Persistence** | None | Recovered from VictoriaMetrics | 🎉 No data loss on restart |

---

## Dashboard Enhancements

### Real-time Panel Configuration

**41 total panels** with fixed 5-minute time ranges:

**26 Stat Panels:**
- System: Disk Total, Disk Remaining, Server Uptime, CPU Cores, RAM Total, SWAP Total
- Validator: State, Uptime, Validation Rate, Release Version, Pubkey
- Ledger: Current Ledger, Ledger Age, Ledgers Per Minute, XRP Fees
- Performance: Validations Sent, Load Factor, Peer Latency
- Database: Ledger DB, Ledger NuDB
- Agreements: 1h and 24h panels (6 total)

**15 Gauge Panels:**
- Validator: Proposers, Quorum, Consensus, Job Queue
- Peers: Total Peers, Inbound Peers, Outbound Peers, Insane Peers, Peer Disconnects
- Performance: Transaction Rate, CPU Busy, Sys Load, RAM Used, SWAP Used, Root FS Used

**UX Benefits:**
- Users can select any time range (5m, 1h, 24h, 7d) for time series graphs
- All real-time panels always show current values with fastest refresh
- No "Last 5 minutes" labels covering panel titles
- No more switching back to 5m to see current state

---

## Next Steps

1. **Documentation Review** (In Progress)
   - Review all documentation for accuracy
   - Ensure installation instructions are clear
   - Validate all cross-references

2. **Testing Phase**
   - Create formal test suite
   - Integration testing
   - Performance benchmarking

3. **Beta Release**
   - Announce to XRPL validator community
   - Gather feedback
   - Iterate based on user input

4. **Official v3.0 Release**
   - Final documentation polish
   - Release notes
   - Migration guide for v2.0 users

---

## Known Issues

None currently tracked.

---

## Notes for Future Sessions

### Important Reminders:

1. **GitHub Workflow:** All changes should be committed and pushed to GitHub immediately for review
2. **Dashboard Backups:** Latest known good backup is `dashboards/xrpl-validator-main.json.backup-last-known-good-20251112-000539`
3. **Documentation:** FAQ includes server states reference and same-host requirement explanation
4. **Panel Configuration:** 41 panels (26 stat + 15 gauge) have fixed 5m time ranges with hidden labels

### Recent Changes:

- Server states table added to FAQ with cross-reference from README
- Comparison table reorganized (Deployment moved to improvements section)
- Same-host requirement explained in detail in FAQ
- Dashboard UX enhanced with fixed time ranges on all real-time panels
- Installer FAQ enhanced with Mermaid sequence diagram showing complete installation flow
- Kiosk mode documentation added with URL parameter and keyboard shortcuts
- Installer diagram enhanced with Docker Hub actor and System Stack Components list
- Docker Hub repositioned to right side of installer diagram for better flow
- Component versions corrected across all documentation (Grafana 12.1.1, VictoriaMetrics 1.129.0)
- UPGRADE_GUIDE.md created with comprehensive version management strategy
- Pinned versions strategy documented with link to UPGRADE_GUIDE.md

### Git History:

Most recent commits:
- `8a11944` - docs: Create UPGRADE_GUIDE.md for component version management
- `aa44135` - docs: Update FAQ with actual running container versions
- `c5ccb01` - docs: Move Docker Hub to right side of installer diagram
- `b227cde` - docs: Update PROJECT.md with latest session work
- `a734b37` - docs: Update installer diagram with Docker Hub source and system stack details
- `4413ee1` - docs: Mark kiosk mode documentation task as complete
- `2e0af74` - docs: Add kiosk mode FAQ entry with full-screen display instructions
- `6bcb63a` - docs: Add Ubuntu box and dashboard access flow to sequence diagram

---

## Time Tracking

**Estimated Total Hours on v3.0:** ~60-80 hours

**Breakdown by Phase:**

1. **Planning & Architecture (v3 planning phase):** ~15-20 hours
   - Technology validation (xrpl-py, VictoriaMetrics)
   - Architecture design decisions
   - Metrics parity analysis

2. **Core Development:** ~25-30 hours
   - Project setup
   - WebSocket stream implementation (5 streams)
   - HTTP polling implementation
   - Metrics collection and VictoriaMetrics integration
   - Counter persistence
   - Error handling and reconnection logic

3. **Dashboard & Alerting:** ~8-10 hours
   - Grafana dashboard creation
   - Provisioning system
   - Alert rules configuration
   - Multi-channel notification setup
   - Dashboard UX improvements (time ranges, labels)

4. **Documentation:** ~8-10 hours
   - README.md comprehensive rewrite
   - FAQ.md creation
   - METRICS.md reference
   - V2_VS_V3_COMPARISON.md
   - RIPPLED-CONFIG.md
   - DOCKER_ADVANCED_DEPLOYMENT.md and DOCKER_INSTALL.md
   - Installation guide

5. **Testing & Refinement:** ~4-6 hours
   - Live testing against rippled node
   - Bug fixes and improvements
   - Performance optimization
   - UX refinements

---

## Pre-Release Testing Plan 🧪

**Context:** v3.0 has received significant interest with 15,000+ views on announcement post and CEO-level inquiries. Production readiness is critical.

**Priority:** HIGH - Required before public release

### Phase 1: Comprehensive Testing Suite

**Unit Tests:**
- [ ] Ledger handler tests
  - [ ] Ledger close event processing
  - [ ] Ripple epoch to Unix timestamp conversion
  - [ ] Transaction rate calculation
  - [ ] Ledger hash buffer management
- [ ] Validation handler tests
  - [ ] Validation event processing
  - [ ] Agreement percentage calculation
  - [ ] Validation tracking (1h/24h windows)
  - [ ] Validator public key matching
- [ ] Peer handler tests
  - [ ] Peer connection/disconnection events
  - [ ] Peer metrics extraction
  - [ ] Peer latency calculation
- [ ] Server handler tests
  - [ ] State change tracking
  - [ ] Load factor monitoring
  - [ ] Uptime calculation
- [ ] Consensus handler tests
  - [ ] Consensus event processing
  - [ ] Proposer tracking
  - [ ] Quorum metrics

**Integration Tests:**
- [ ] VictoriaMetrics client
  - [ ] Metric writing (instant flush vs batched)
  - [ ] Connection handling and retries
  - [ ] Counter recovery on restart
- [ ] WebSocket connections
  - [ ] Connection establishment
  - [ ] Reconnection logic (network failures)
  - [ ] Stream subscription management
  - [ ] Error handling (malformed messages)
- [ ] HTTP polling
  - [ ] Fallback behavior when WebSocket fails
  - [ ] Retry logic with backoff
  - [ ] Timeout handling
- [ ] Filesystem monitoring
  - [ ] NuDB size calculation
  - [ ] Ledger DB size tracking
  - [ ] Volume mount permissions

### Phase 2: Production Validation

**Fresh Install Testing:**
- [ ] Clean Ubuntu 20.04 LTS install
- [ ] Clean Ubuntu 22.04 LTS install
- [ ] Clean Ubuntu 24.04 LTS install
- [ ] Port conflict scenarios (3000/3003 conflicts)
- [ ] Verify all containers start successfully
- [ ] Verify dashboard loads and displays data
- [ ] Test both theme installations (transparent/opaque)

**Stability Testing:**
- [ ] 24-hour continuous operation test
- [ ] 48-hour continuous operation test
- [ ] Monitor for memory leaks
- [ ] Monitor for connection drops
- [ ] Verify reconnection after rippled restart
- [ ] Verify recovery after collector restart
- [ ] Check log files for errors/warnings

**Resource Usage Validation:**
- [ ] Measure actual RAM usage over 24 hours
- [ ] Measure disk usage over 7 days, 30 days
- [ ] Verify claims: ~729 MB RAM, ~70 MB disk (30d)
- [ ] CPU usage patterns (should be minimal)
- [ ] Network bandwidth (WebSocket + HTTP)

**Alert System Testing:**
- [x] Test all 14 alert rules trigger correctly:
  - [x] Critical: Validation Agreement Below 90%
  - [x] Critical: Validator Not Proposing
  - [x] Critical: Validator State Unhealthy
  - [x] Critical: WebSocket Unhealthy
  - [x] Critical: HTTP RPC Unhealthy
  - [x] Network: Peer Count Low
  - [x] Network: Peer Disconnections High (logic verified)
  - [x] Network: Network Connectivity Issues
  - [x] Performance: High IO Latency (Trending Up)
  - [x] Performance: High Load Factor
  - [x] Performance: Peer Latency Degradation
  - [x] Performance: Memory Usage Critical
- [ ] Test notification channels (if configured):
  - [ ] Email (if SMTP configured)
  - [ ] Discord webhook (if configured)
  - [ ] Slack webhook (if configured)
- [ ] Verify alert recovery notifications

**Theme Switcher Testing:**
- [ ] Test switching transparent → opaque
- [ ] Test switching opaque → transparent
- [ ] Test with correct credentials
- [ ] Test with wrong password (should show error)
- [ ] Test with wrong username (should show error)
- [ ] Test exit option (option 3)
- [ ] Test Ctrl+C cancellation
- [ ] Verify instant switching (no 10s wait)
- [ ] Verify dashboard refresh shows new theme

### Phase 3: Documentation Review

**Installation Guide Walkthrough:**
- [ ] Follow FULL_INSTALL_GUIDE.md step-by-step
- [ ] Verify all commands work as written
- [ ] Check for missing prerequisites
- [ ] Validate all URLs and links
- [ ] Test troubleshooting steps

**FAQ Completeness:**
- [ ] Common installation issues covered?
- [ ] Networking/firewall issues covered?
- [ ] Performance tuning covered?
- [ ] Alert configuration covered?
- [ ] Theme switching covered?

**Troubleshooting Section:**
- [ ] Container won't start scenarios
- [ ] Dashboard not loading scenarios
- [ ] No metrics showing scenarios
- [ ] WebSocket connection failures
- [ ] Permission denied errors
- [ ] Port conflict resolution

### Phase 4: Edge Cases & Error Handling

**Network Scenarios:**
- [ ] rippled stops responding (WebSocket timeout)
- [ ] rippled restarts mid-operation
- [ ] Network partition between collector and rippled
- [ ] Network partition between collector and VictoriaMetrics
- [ ] Slow/unreliable network connection

**Data Scenarios:**
- [ ] Malformed WebSocket messages
- [ ] Missing required fields in events
- [ ] Invalid JSON responses from HTTP API
- [ ] NuDB files not found/inaccessible
- [ ] Permissions denied on /var/lib/rippled

**Container Scenarios:**
- [ ] Stop/start individual containers
- [ ] Kill collector mid-stream (should reconnect)
- [ ] Kill VictoriaMetrics (collector should queue/retry)
- [ ] Kill Grafana (should not affect metric collection)
- [ ] Docker daemon restart recovery

### Testing Timeline

**Estimated Time:** 3-5 days

**Day 1:**
- Set up pytest framework
- Write unit tests for handlers
- Write integration tests for VictoriaMetrics client

**Day 2:**
- Complete integration tests (WebSocket, HTTP, filesystem)
- Begin fresh install testing on multiple Ubuntu versions
- Start 48-hour stability test

**Day 3:**
- Resource usage validation
- Alert system testing
- Theme switcher edge cases

**Day 4:**
- Documentation walkthrough
- Edge cases and error handling
- Monitor 48-hour stability test

**Day 5:**
- Final validation and bug fixes
- Review all test results
- Mark any failing tests as known issues

### Success Criteria

**Must Pass Before Release:**
✅ All unit tests pass (100%)
✅ All integration tests pass (100%)
✅ Fresh install works on Ubuntu 20.04, 22.04, 24.04
✅ 48-hour stability test completes without crashes
✅ Resource usage matches documented claims (±10%)
✅ All P0/P1 alerts trigger correctly
✅ Theme switcher works reliably
✅ Documentation is complete and accurate

**Nice to Have:**
- 90%+ code coverage
- All edge cases handled gracefully
- Zero warnings in logs during normal operation

---

**Built with care for the XRPL validator community** 🛡️
