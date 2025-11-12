# v3.0 Enhancements - Revised

**Date:** 2025-11-09
**Reason for Revision:** Database architecture decision (VictoriaMetrics)

---

## Summary

After analyzing database options for XRPL validator monitoring, we're **replacing the dual-database architecture (SQLite + Prometheus) with a single VictoriaMetrics database** in v3.0.

This architectural change makes the original Enhancement #1 (SQLite auto-purge) obsolete and becomes the new foundational priority.

---

## Revised Enhancement List

### 1. VictoriaMetrics Migration [APPROVED-CRITICAL] ⭐ NEW

**Effort:** 12-18 hours
**Priority:** FIRST (foundational architecture change)

**What:**
Replace SQLite + Prometheus with single VictoriaMetrics time-series database.

**Why:**
- **Simplifies architecture**: 2 databases → 1 database
- **Reduces resources**: 26-35% less RAM, 66-76% less disk
- **Better performance**: VictoriaMetrics optimized for time-series queries
- **Built-in retention**: Native `--retentionPeriod=30d` configuration
- **PromQL compatible**: All existing Grafana dashboards work unchanged
- **Better compression**: 7x better than Prometheus

**Resource Comparison:**

| Metric | v2.0 (SQLite + Prometheus) | v3.0 (VictoriaMetrics) | Improvement |
|--------|----------------------------|------------------------|-------------|
| RAM | 180-230 MB | 100-150 MB | **26-35% less** |
| Disk (30d) | 611 MB - 2.1 GB | 200-500 MB | **66-76% less** |
| Databases | 2 | 1 | **Simpler** |
| Retention policies | 2 (separate) | 1 (unified) | **Simpler** |

---

### 2. WebSocket Multi-Stream Integration [APPROVED]

**Effort:** 22-30 hours
**Priority:** SECOND (after VictoriaMetrics)

**What:**
Replace HTTP polling with WebSocket subscriptions to 5 rippled streams for real-time monitoring.

**Why:**
- Instant event notifications (0s lag vs 3-6s polling)
- 90% reduction in HTTP API calls (42/min → 2/min)
- Real-time peer events, state changes, consensus performance
- Network validation tracking (UNL health, fork detection)

**Benefit of doing AFTER VictoriaMetrics:**
- Only one database to write events to (no dual-write logic)
- Simpler implementation
- Lower risk

---

### 3. Native rippled HTTP API Support [APPROVED]

**Effort:** 3-5 hours
**Priority:** THIRD (quick win after WebSocket)

**What:**
Always use rippled's HTTP JSON-RPC API (port 5005), eliminating docker exec overhead.

**Why:**
- 10-40x faster API calls (200ms docker exec → 10ms HTTP)
- Simpler codebase (removes dual code path)
- Better security (no Docker socket access required)

**Trade-off:**
Users must expose rippled HTTP admin API on port 5005 (most already have this).

---

### 4. Email Alerts via Grafana [APPROVED]

**Effort:** 4-6 hours
**Priority:** FOURTH (after core architecture is solid)

**What:**
Auto-provisioned Grafana email alerts for critical validator events (state changes, peer loss, etc.)

**Why:**
- Proactive monitoring (don't need to watch dashboard 24/7)
- Professional operations standard
- Works cleanly with VictoriaMetrics datasource

---

## Original vs Revised Plan

### Original Plan (Obsolete)

1. ~~SQLite Data Retention & Auto-Purge~~ (6-9h)
2. WebSocket Multi-Stream Integration (22-30h)
3. Native rippled HTTP API Support (3-5h)
4. Email Alerts via Grafana (4-6h)

**Total:** 35-50 hours

**Problem:** Building features on dual-database complexity

---

### Revised Plan

1. **VictoriaMetrics Migration** (12-18h) ⭐ NEW
2. WebSocket Multi-Stream Integration (22-30h)
3. Native rippled HTTP API Support (3-5h)
4. Email Alerts via Grafana (4-6h)

**Total:** 41-59 hours (+6-9h, but worth it)

**Benefit:** Building features on clean, efficient foundation

---

## Why VictoriaMetrics First?

### The Decision

Instead of "adding features to dual-database system," we're **rebuilding on a simpler, more efficient foundation**.

### Key Benefits

**1. Architectural Simplification**
- Current: Monitor → SQLite + Prometheus → Grafana
- v3.0: Monitor → VictoriaMetrics → Grafana
- Result: Single database write path, single retention policy, single backup

**2. Resource Reduction**
- RAM: 180-230 MB → 100-150 MB (saves 30-80 MB)
- Disk: 611 MB - 2.1 GB → 200-500 MB (saves 400-1600 MB)
- CPU: Slightly lower (VictoriaMetrics is more efficient)

**3. Better Foundation**
- WebSocket streams: Write to one database instead of two
- HTTP API: Simpler with unified data storage
- Email alerts: Single Grafana datasource configuration
- All features built on cleaner architecture

**4. Zero Dashboard Rewrites**
- VictoriaMetrics is PromQL compatible
- All existing Grafana dashboards work unchanged
- Drop-in Prometheus replacement

**5. Production-Proven**
- VictoriaMetrics used by large-scale monitoring systems
- Better compression (7x vs Prometheus)
- Faster queries for large time ranges
- Active development and growing community

---

## Implementation Timeline

### Phase 1: VictoriaMetrics Migration (Week 1-2) ✅ **COMPLETE**
- ✅ Replace Prometheus container with VictoriaMetrics
- ✅ Remove SQLite database code
- ✅ Update monitor to write to VictoriaMetrics
- ✅ Update Grafana datasource
- ✅ Test metric collection and dashboard rendering
- **Deliverable:** Clean single-database architecture
- **Status:** Fully operational, metrics flowing to VictoriaMetrics

### Phase 2: WebSocket Streams (Week 3-5) ✅ **COMPLETE**
- ✅ Implement WebSocket client with 5 stream support
- ✅ Real-time event handling
- ✅ New Grafana panels (Peer Events, Consensus, Network Validation)
- **Deliverable:** Real-time monitoring with instant notifications
- **Status:** All 5 streams active (ledger, server, peer_status, validations, consensus)

### Phase 3: Native HTTP API (Week 5) ✅ **COMPLETE**
- ✅ Remove docker exec code path
- ✅ Simplify configuration
- ✅ Update installer
- **Deliverable:** 10-40x faster API calls
- **Status:** HTTP API integration working, no docker exec overhead

### Phase 4: Multi-Channel Alert Notifications (Week 6) ✅ **COMPLETE**
- ✅ Auto-provision alert rules (10 rules configured)
- ✅ Auto-provision contact points (multi-channel support)
- ✅ Webhook integrations (Discord, Slack, Teams, Telegram, PagerDuty, Generic)
- ✅ Email/SMTP support (optional - requires user credentials)
- ✅ Comprehensive setup documentation for each notification channel
- ⚠️ User testing (awaits user SMTP/webhook configuration)
- **Deliverable:** Production-ready multi-channel alerting
- **Status:** Infrastructure complete, comprehensive webhook support deployed

**Total timeline:** Phases 1-4 complete, awaiting user notification channel configuration

---

## Database Comparison

For reference, here's why VictoriaMetrics was chosen:

| Database | Performance | RAM | Disk (30d) | PromQL | Grafana | Complexity |
|----------|-------------|-----|------------|--------|---------|------------|
| **VictoriaMetrics** ⭐ | 5/5 | 100-150 MB | 200-500 MB | ✅ Native | ✅ Native | Low (1 DB) |
| SQLite + Prometheus | 4/5 | 180-230 MB | 611 MB - 2.1 GB | ✅ Prom | ✅ Native | Medium (2 DBs) |
| TimescaleDB + Prom | 3.8/5 | 350-500 MB | 800 MB - 2.8 GB | ✅ Prom | ✅ Native | High (2 DBs) |
| ClickHouse | 4.3/5 | 500 MB - 1 GB | 300-700 MB | ❌ SQL | ⚠️ Plugin | Medium (1 DB) |
| QuestDB | 4.5/5 | 150-250 MB | 400-800 MB | ❌ SQL | ⚠️ Plugin | Low (1 DB) |

**Winner:** VictoriaMetrics - Best combination of performance, resources, and Grafana compatibility

---

## Risk Assessment

### VictoriaMetrics Migration Risk: LOW-MEDIUM

**Low risk factors:**
- PromQL compatibility = Zero dashboard rewrites required
- Production-proven at scale
- Simpler architecture (removing complexity is safer)
- Single database reduces failure points

**Medium risk factors:**
- Major architecture change (dual-DB → single-DB)
- New dependency (though mature and stable)
- Data migration for v2.0 users

**Mitigations:**
- Comprehensive testing before release
- Clear migration documentation
- Optional Prometheus data export
- PromQL compatibility eliminates most risk

---

## Questions?

See `.project/PROJECT.md` for complete technical details on each enhancement.

---

**Approved by:** Tim Melander (@realgrapedrop)
**Date:** 2025-11-09
**Status:** Ready for implementation
