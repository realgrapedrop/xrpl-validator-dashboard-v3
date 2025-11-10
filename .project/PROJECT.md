# XRPL Validator Dashboard v3.0 - Project Tracker

**Project Code Name:** XRPL Sentinel

**Tagline:** *"A watchful guardian for your XRPL validator. Sentinel perceives validator health through distributed sensors (WebSocket streams + HTTP API), detecting anomalies and standing watch over your node's vital signs."*

**Etymology:** From Latin *sentire* - "to feel, to perceive"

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

5. 💾 **Regular GitHub backups**
   - Sync after each component completion
   - Private repo: xrpl-validator-dashboard-v3-dev

6. 📝 **Maintain this document**
   - Update after each milestone
   - Track decisions, blockers, learnings

7. ✨ **Best practices always**
   - Type hints, docstrings, tests
   - Clean code, proper error handling
   - Security-first mindset

8. 👤 **Only realgrapedrop as contributor**
   - All git commits authored by realgrapedrop only
   - AI assistant (Claude) not listed as contributor
   - Keeps project legal/licensing clean and safe

---

## 🏗️ Current Status

**Phase:** Initial Setup (Complete)
**Next Task:** Phase 1 - VictoriaMetrics Integration
**Last Updated:** 2025-11-09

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
- [x] Project code name finalized: XRPL Sentinel
- [x] STATUS.md created with comprehensive status

**Git commits:**
- `30c103a` - Initial project setup for v4.0 - Complete rewrite
- `e7339de` - Add project code name and contributor rules
- `2a7d96d` - Update project code name to XRPL Sentinel
- `d5b19d1` - Update PROJECT.md with latest session status
- `4fa323c` - Preserve v3 planning research and validation docs
- `938604a` - Update project paths after directory rename to v3

**GitHub Repository:**
- [x] Private repository created: https://github.com/realgrapedrop/xrpl-validator-dashboard-v3
- [x] Remote configured: `origin` → git@github.com:realgrapedrop/xrpl-validator-dashboard-v3.git
- [x] Initial push completed: 6 commits pushed to main branch

### In Progress 🚧

Nothing currently in progress.

### Next Up ⏭️

**Phase 1: VictoriaMetrics Integration (12-18 hours)**

Tasks:
1. [ ] Implement `src/clients/victoria_client.py`
   - Write metrics in Prometheus exposition format
   - Batch writing support (up to 100 metrics)
   - Error handling and retries
   - Async HTTP client (httpx)

2. [ ] Create test script `tests/integration/test_victoria_write.py`
   - Write test metrics
   - Verify in VictoriaMetrics
   - Query back to confirm

3. [ ] Document VictoriaMetrics client usage
   - API documentation
   - Example usage
   - Metric format reference

4. [ ] Git commit and GitHub backup

---

## 🗺️ Development Roadmap

### Phase 1: VictoriaMetrics Integration ⏭️
**Estimate:** 12-18 hours
**Status:** Not started
**Deliverable:** Can write metrics to VictoriaMetrics and query them back

### Phase 2: Async Monitor Skeleton
**Estimate:** 10-12 hours
**Status:** Not started
**Deliverable:** Monitor starts, runs event loop, handles signals, stops cleanly

### Phase 3: xrpl-py Client Wrapper
**Estimate:** 8-10 hours
**Status:** Not started
**Deliverable:** Can connect to rippled via xrpl-py (WebSocket + HTTP)

### Phase 4: WebSocket Stream Handler
**Estimate:** 15-20 hours
**Status:** Not started
**Deliverable:** Subscribe to 5 streams, process events, write metrics

### Phase 5: HTTP Poller
**Estimate:** 8-10 hours
**Status:** Not started
**Deliverable:** Poll server_info, peers, server_state at intervals

### Phase 6: Grafana Dashboards
**Estimate:** 10-15 hours
**Status:** Not started
**Deliverable:** All v2.0 dashboards ported + new panels

### Phase 7: Email Alerts
**Estimate:** 4-6 hours
**Status:** Not started
**Deliverable:** Grafana alerts configured and tested

### Phase 8: Migration & Release
**Estimate:** 12-18 hours
**Status:** Not started
**Deliverable:** Migration script, documentation, v3.0 release

**Total Estimate:** 79-109 hours (~10-14 weeks)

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
- Ports: Grafana 3001 (not 3000), VictoriaMetrics 8428 (different from Prometheus 9090)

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

### Current Implementation
- [ ] TODO: Implement secure config loading (no hardcoded credentials)
- [ ] TODO: Validate all input from rippled API
- [ ] TODO: Sanitize all data before writing to VictoriaMetrics
- [ ] TODO: Use environment variables for sensitive config
- [ ] TODO: Implement rate limiting for HTTP requests
- [ ] TODO: Add connection timeout handling
- [ ] TODO: Secure Grafana default password change documentation

### Deployed System
- [ ] TODO: Document firewall requirements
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
- Grafana UI (http://localhost:3001)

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

### 2025-11-09 - Initial Setup & Code Name
- Created project structure
- Initialized git repository (3 commits)
- Created foundational documentation
- Established 8 critical development rules and workflow
- Finalized project code name: "XRPL Sentinel" (from Latin *sentire* - "to feel, to perceive")
- Next immediate task: Create GitHub repository for backups

---

**This document is the source of truth for project status. Update after each milestone!**
