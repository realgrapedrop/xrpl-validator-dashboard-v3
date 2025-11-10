# Claude Session Restart Prompt

**Use this prompt to restart Claude Code session for this project after crash/reboot/new session:**

---

## 📋 Restart Prompt

```
I'm working on the XRPL Validator Dashboard v3.0 - a complete rewrite of the validator monitoring system.

PROJECT CODE NAME: XRPL Sentinel 🛡️
TAGLINE: "A watchful guardian for your XRPL validator. Sentinel perceives validator health through distributed sensors (WebSocket streams + HTTP API), detecting anomalies and standing watch over your node's vital signs."
ETYMOLOGY: From Latin sentire - "to feel, to perceive"

CONTEXT:
- Project: /home/grapedrop/projects/xrpl-validator-dashboard-v3/
- Status: Initial setup complete, ready for GitHub backup creation
- Tech stack: Python async, xrpl-py, VictoriaMetrics, Grafana
- Architecture: Event-driven WebSocket streams + minimal HTTP polling

CRITICAL RULES (ALL 8):
1. ⛔ NEVER touch /home/grapedrop/projects/xrpl-validator-dashboard/ (v2.0 production - NO EXCEPTIONS)
2. ✅ Test with existing Docker rippled (ws://localhost:6006, http://localhost:5005)
3. 🎯 Unified dashboard design (works with both Docker and native rippled)
4. 🔨 Methodical step-by-step: build → test → verify → debug → fix → verify → commit → next
5. 💾 Sync to private GitHub after each milestone
6. 📝 Maintain .project/PROJECT.md with ongoing knowledge
7. ✨ Best practices and security always
8. 👤 Only realgrapedrop as contributor (AI not listed in git commits)

REFERENCE DOCS:
- Planning research: docs/research/ (archived analysis and validation)
- v2.0 code: /home/grapedrop/projects/xrpl-validator-dashboard/ (reference only - DO NOT MODIFY)
- Current project docs: /home/grapedrop/projects/xrpl-validator-dashboard-v3/docs/

IMMEDIATE NEXT TASK:
Create private GitHub repository "xrpl-validator-dashboard-v3-dev" and push initial commits for backup

CURRENT STATUS:
Read .project/PROJECT.md for latest status and next tasks.

Please review the current state and help me continue development.
```

---

## 🔍 Quick Status Check Commands

After restarting session, run these to get oriented:

```bash
# Navigate to project
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3

# Check git status
git log --oneline -5
git status

# Check what's been implemented
ls -la src/*/

# Review current task
cat .project/PROJECT.md | head -120

# Check Docker services
docker compose ps
```

---

## 📊 Project Overview Reference

**What we're building:**
- Complete rewrite of XRPL validator monitoring
- Event-driven architecture with WebSocket streams (5 streams)
- xrpl-py for all XRPL communication (type-safe, auto-validated)
- VictoriaMetrics single database (replaces SQLite + Prometheus)
- 92% fewer HTTP requests (42/min → 3.2/min)
- Real-time metrics with 0s latency

**All 43 v2.0 metrics with 100% parity + new capabilities**

**Development Phases:**
1. VictoriaMetrics integration (NEXT)
2. Async monitor skeleton
3. xrpl-py client wrapper
4. WebSocket stream handler
5. HTTP poller
6. Grafana dashboards
7. Email alerts
8. Migration script + release prep

---

**Save this file for quick session restarts!**
