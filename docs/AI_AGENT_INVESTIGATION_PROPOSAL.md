# AI-Powered Alert Investigation Agent

## Proposal Document - XRPL Validator Monitor v3.x

**Status:** Planning
**Created:** 2025-12-05
**Authors:** grapedrop, Claude

---

## Executive Summary

Extend the XRPL Validator Monitor with an AI-powered investigation agent that automatically diagnoses alert conditions, correlates metrics, and delivers actionable reports. Instead of just notifying operators about problems, the system investigates them.

**Current flow:**
```
Alert fires → Notification → Human investigates manually
```

**Proposed flow:**
```
Alert fires → AI Agent investigates → Structured report delivered
                                   → Report history in Grafana
```

---

## Design Philosophy: One Stack

The XRPL Validator Monitor follows the **"One Stack"** philosophy:

- **Non-intrusive** - Runs alongside your validator, never modifies it
- **Self-contained** - Single Docker Compose stack, no external dependencies
- **Drop-in** - Simple install, sensible defaults, works immediately
- **Observable** - Full visibility without complexity

The AI Agent extends this philosophy - it's another container in the stack, not a separate system to manage.

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                     XRPL Monitor Stack                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌─────────────┐     ┌─────────────┐     ┌─────────────┐       │
│  │  Collector  │     │  Grafana    │     │ Victoria    │       │
│  │             │     │  (alerts)   │     │  Metrics    │       │
│  └─────────────┘     └──────┬──────┘     └─────────────┘       │
│                             │                                   │
│                    webhook POST (with secret token)             │
│                             ▼                                   │
│                    ┌─────────────────┐                         │
│                    │   AI Agent      │                         │
│                    │   (MCP Server)  │                         │
│                    │                 │                         │
│                    │ ┌─────────────┐ │                         │
│                    │ │ Knowledge   │ │                         │
│                    │ │ Base        │ │                         │
│                    │ └─────────────┘ │                         │
│                    │                 │                         │
│                    │ Tools:         │                         │
│                    │ - rippled API  │──→ Claude API            │
│                    │ - VM metrics   │                         │
│                    │ - system info  │                         │
│                    │ - logs         │                         │
│                    │ - send email   │                         │
│                    └────────┬───────┘                         │
│                             │                                   │
│              ┌──────────────┼──────────────┐                   │
│              ▼              ▼              ▼                   │
│         Email Report   Report Store   Annotations              │
│         (via SMTP)     (JSON files)   (VictoriaMetrics)        │
│                             │                                   │
│                             ▼                                   │
│                    Grafana Report Panel                        │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## Core Components

### 1. MCP Server (Model Context Protocol)

The MCP server acts as the orchestration layer between Grafana webhooks and the AI backend.

**Why MCP?**
- Structured tool definitions the AI can call
- Clean separation between capabilities and implementation
- Backend-agnostic - same interface works with Claude API or local LLM
- Industry standard for AI tool integration

**Webhook Endpoint:**
```
POST /investigate
Headers:
  X-Webhook-Secret: <configured-secret>
Body:
  Grafana alert payload (JSON)
```

### 2. AI Backend

**Primary: Claude API**
- Excellent reasoning for complex correlation
- Reliable, well-documented
- Cost is minimal (reactive, not continuous)
- Internet already required for validator operation

**Future Option: Local LLM**
- DeepSeek 7B or Ollama-compatible models
- Fully local, no data leaves machine
- Configurable via environment variable

```yaml
# .env configuration
AI_BACKEND=claude          # or "local"
CLAUDE_API_KEY=sk-ant-...
# LOCAL_MODEL=deepseek-7b  # for local option
```

### 3. Knowledge Base

A dynamic context store that helps the AI understand THIS specific validator.

**Auto-detected (updated on each investigation):**
- Deployment type (Docker vs native)
- Machine specs (CPU, RAM, disk)
- rippled.cfg configuration
- Current port mappings
- Peer configuration
- Amendment voting status

**Bundled documentation:**
- ALERTS.md - Alert explanations and thresholds
- TROUBLESHOOTING.md - Known issues and fixes
- METRICS_REFERENCE.md - What each metric means
- Historical patterns from PROJECT.md

**External research sources (when needed):**
- xrpl.org official documentation
- rippled GitHub issues and releases
- XRPL validators status pages
- Known network-wide issues

**Drift detection:**
```
Baseline (captured on install):
  - rippled.cfg hash: abc123
  - peer count: 21

Current (checked on investigation):
  - rippled.cfg hash: def456  ← CHANGED
  - peer count: 8             ← DEGRADED

AI receives: "Config changed since baseline. 13 peers lost."
```

### 4. MCP Tools

The AI agent has access to these tools for investigation:

| Tool | Purpose | Example Use |
|------|---------|-------------|
| `get_rippled_status` | Query server_info | Check sync state, peer count |
| `get_rippled_validators` | Query validators | Check UNL status |
| `query_metrics` | Hit VictoriaMetrics API | Get historical data, trends |
| `get_system_info` | CPU, RAM, disk, uptime | Resource constraint check |
| `get_recent_logs` | Docker/journalctl logs | Error pattern analysis |
| `get_config` | Read rippled.cfg | Configuration review |
| `search_knowledge_base` | Query local docs | Known issues lookup |
| `compare_baseline` | Drift detection | What changed since install |
| `restart_container` | Safe remediation | Restart monitor containers |
| `send_email_report` | Deliver findings | Uses Grafana SMTP config |

### 5. Report Storage & Grafana Integration

**Email Reports (immediate notification):**
- HTML formatted with clear sections
- Sent via same SMTP config as Grafana alerts
- Contains: summary, root cause analysis, recommendations

**Report Store (historical):**
- JSON files stored in Docker volume
- Queryable via simple API
- Retention policy configurable

**Grafana Dashboard Row: "AI Investigation Reports"**
```
┌─────────────────────────────────────────────────────────────────┐
│  AI Investigation Reports                                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌────────────────┬────────────────┬────────────────┐          │
│  │ Investigations │ Auto-Resolved  │ Actions Taken  │          │
│  │      24        │   18 (75%)     │    3 (12.5%)   │          │
│  └────────────────┴────────────────┴────────────────┘          │
│                                                                 │
│  Timeline:                                                      │
│  ● Dec 05 14:23 - Low Peer Count                               │
│    Root cause: Upstream ISP flap                               │
│    Resolution: Self-healed in 3 minutes                        │
│    [View Full Report]                                           │
│                                                                 │
│  ● Dec 04 08:15 - Validator Not Proposing                      │
│    Root cause: rippled restart, catching up                    │
│    Resolution: Normal sync completed in 12 minutes             │
│    [View Full Report]                                           │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## Trust Levels for Remediation

Users configure how much autonomy the agent has:

### Level 0: Diagnose Only (safest)
- Gather data, analyze, report
- No actions taken
- Default for new installations

### Level 1: Safe Auto-Remediation (recommended)
- Everything in Level 0, plus:
- Restart `xrpl-monitor-*` containers
- Clear collector temp files
- Reconnect WebSocket connections
- **Never touches rippled**

### Level 2: Full Remediation (explicit opt-in)
- Everything in Level 1, plus:
- Restart rippled (with confirmation delay)
- Requires `TRUST_LEVEL=2` and `I_UNDERSTAND_THE_RISKS=true`
- **Not recommended for production validators**

```yaml
# .env configuration
AI_TRUST_LEVEL=1  # 0=diagnose, 1=safe-remediation, 2=full
```

**Allowed actions by level:**

| Action | Level 0 | Level 1 | Level 2 |
|--------|---------|---------|---------|
| Query rippled API | ✅ | ✅ | ✅ |
| Query metrics | ✅ | ✅ | ✅ |
| Read logs | ✅ | ✅ | ✅ |
| Read configs | ✅ | ✅ | ✅ |
| Restart monitor containers | ❌ | ✅ | ✅ |
| Clear temp files | ❌ | ✅ | ✅ |
| Restart rippled | ❌ | ❌ | ✅ |
| Modify configs | ❌ | ❌ | ❌ |

---

## Rate Limiting & Intelligence

### Throttling Repeated Alerts
```yaml
# .env configuration
AI_INVESTIGATION_COOLDOWN=300  # seconds between investigations for same alert
AI_MAX_INVESTIGATIONS_HOUR=10  # cap per hour
```

### False Positive Detection

The agent tracks patterns and can recommend threshold adjustments:

```
Alert: "Low Peer Count" fired 12 times in 24 hours
       → 10 resolved within 2 minutes (transient)
       → 2 required investigation

Agent recommendation in report:
  "This alert has 83% transient resolution rate. Consider:
   - Increasing 'for' duration from 1m to 3m
   - Lowering threshold from 10 to 8 peers
   - Current average peer count: 21 (healthy baseline)"
```

---

## Webhook Security

### Secret Token Validation
```yaml
# .env configuration
AI_WEBHOOK_SECRET=<random-secure-token>
```

Grafana webhook includes header:
```
X-Webhook-Secret: <token>
```

Agent rejects requests without valid token.

### Network Isolation
- Agent container only accessible from within Docker network
- No external port exposure by default
- Optional: IP allowlist for webhook endpoint

---

## Email Report Format

### HTML Structure
```html
<!DOCTYPE html>
<html>
<head>
  <style>
    /* Clean, readable styling */
  </style>
</head>
<body>
  <h1>🔍 XRPL Validator Investigation Report</h1>

  <div class="alert-info">
    <h2>Alert: Validator Not Proposing</h2>
    <p>Fired: 2025-12-05 14:23:45 UTC</p>
    <p>Duration: 8 minutes</p>
  </div>

  <div class="summary">
    <h2>Summary</h2>
    <p>Your validator stopped proposing due to a temporary sync delay
       following a rippled restart. The validator has recovered and is
       now fully syncing.</p>
  </div>

  <div class="findings">
    <h2>Investigation Findings</h2>
    <ul>
      <li>rippled restarted at 14:15:32 (8 min before alert)</li>
      <li>Ledger gap: 847 ledgers behind at alert time</li>
      <li>Current state: syncing, 12 ledgers behind</li>
      <li>Peer count: 23 (healthy)</li>
      <li>No config changes detected</li>
    </ul>
  </div>

  <div class="root-cause">
    <h2>Root Cause</h2>
    <p>Normal validator behavior after restart. The validator needs
       to sync with the network before it can propose validations.</p>
  </div>

  <div class="actions">
    <h2>Actions Taken</h2>
    <p>None required - self-healing in progress</p>
  </div>

  <div class="recommendations">
    <h2>Recommendations</h2>
    <ul>
      <li>No action needed - monitor for full sync completion</li>
      <li>Expected full recovery: ~5 minutes</li>
    </ul>
  </div>

  <div class="metrics">
    <h2>Key Metrics at Alert Time</h2>
    <table>
      <tr><td>Server State</td><td>tracking</td></tr>
      <tr><td>Validated Ledger</td><td>92847523</td></tr>
      <tr><td>Peer Count</td><td>23</td></tr>
      <tr><td>CPU Usage</td><td>34%</td></tr>
      <tr><td>Memory Usage</td><td>12.4 GB</td></tr>
    </table>
  </div>

  <footer>
    <p>Generated by XRPL Validator Monitor AI Agent</p>
    <p>View full report history in Grafana dashboard</p>
  </footer>
</body>
</html>
```

---

## Development Roadmap

### Phase 1: Proof of Concept
**Goal:** End-to-end flow with 2-3 alerts

- [ ] Create AI agent container (Python-based, like collector)
- [ ] Implement MCP server with basic tools
- [ ] Claude API integration
- [ ] Webhook endpoint with secret validation
- [ ] Email report delivery via SMTP
- [ ] Test with alerts:
  - Validator Not Proposing
  - Server Disconnected
  - Low Peer Count

### Phase 2: Knowledge Base
**Goal:** Context-aware investigation

- [ ] Auto-detect deployment type and specs
- [ ] Baseline capture on install
- [ ] Drift detection (config changes)
- [ ] Bundle troubleshooting documentation
- [ ] External research integration (xrpl.org, GitHub)

### Phase 3: Grafana Integration
**Goal:** Report history and meta-metrics

- [ ] Report storage (JSON files in volume)
- [ ] Report API endpoint
- [ ] New Grafana dashboard row
- [ ] Investigation metrics panel
- [ ] Timeline view with expandable reports

### Phase 4: Intelligence & Polish
**Goal:** Smart recommendations

- [ ] False positive detection
- [ ] Threshold tuning recommendations
- [ ] Rate limiting with cooldowns
- [ ] Local LLM option (DeepSeek/Ollama)
- [ ] Configurable trust levels

---

## Configuration Reference

### Environment Variables (.env)

```bash
# AI Agent Configuration
AI_ENABLED=true
AI_BACKEND=claude                    # claude | local
CLAUDE_API_KEY=sk-ant-...           # Required if AI_BACKEND=claude

# Security
AI_WEBHOOK_SECRET=<secure-random>   # Required

# Trust Level
AI_TRUST_LEVEL=1                    # 0=diagnose, 1=safe-remediation, 2=full

# Rate Limiting
AI_INVESTIGATION_COOLDOWN=300       # Seconds between same-alert investigations
AI_MAX_INVESTIGATIONS_HOUR=10       # Maximum investigations per hour

# Email (uses same SMTP as Grafana)
# SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD already configured
AI_EMAIL_RECIPIENT=alerts@example.com
```

### Docker Compose Addition

```yaml
  ai-agent:
    build:
      context: ./src/ai-agent
      dockerfile: Dockerfile
    container_name: xrpl-monitor-ai-agent
    restart: unless-stopped
    environment:
      - AI_BACKEND=${AI_BACKEND:-claude}
      - CLAUDE_API_KEY=${CLAUDE_API_KEY}
      - AI_WEBHOOK_SECRET=${AI_WEBHOOK_SECRET}
      - AI_TRUST_LEVEL=${AI_TRUST_LEVEL:-1}
      - RIPPLED_WS_URL=${RIPPLED_WS_URL}
      - RIPPLED_HTTP_URL=${RIPPLED_HTTP_URL}
      - VICTORIA_METRICS_URL=http://victoria-metrics:8428
      - SMTP_HOST=${GF_SMTP_HOST}
      - SMTP_PORT=${GF_SMTP_PORT:-587}
      - SMTP_USER=${GF_SMTP_USER}
      - SMTP_PASSWORD=${GF_SMTP_PASSWORD}
      - AI_EMAIL_RECIPIENT=${AI_EMAIL_RECIPIENT}
    volumes:
      - ai-reports:/app/reports
      - /var/run/docker.sock:/var/run/docker.sock:ro  # For container restart
    networks:
      - xrpl-monitor-network
    depends_on:
      - victoria-metrics
```

---

## Success Metrics

How we'll know this feature is working:

1. **Response Time:** Investigation completes within 30 seconds of alert
2. **Accuracy:** Root cause correctly identified >80% of time
3. **Actionability:** Recommendations are specific and helpful
4. **User Adoption:** Feature enabled by >50% of installations
5. **False Positive Reduction:** Alert tuning suggestions reduce noise

---

## Open Questions for Future Discussion

1. **Multi-validator support:** Can one agent monitor multiple validators?
2. **Shared intelligence:** Anonymized learnings across installations?
3. **Slack/Discord integration:** Beyond email, direct chat notifications?
4. **Voice alerts:** Critical issues trigger phone call?
5. **Predictive alerts:** AI spots problems before they trigger alerts?

---

## Appendix: External Research Sources

When the AI needs additional context, it can consult:

| Source | URL | Use Case |
|--------|-----|----------|
| XRPL Documentation | xrpl.org/docs | Protocol behavior |
| rippled GitHub | github.com/XRPLF/rippled | Known issues, releases |
| XRPL Validators | livenet.xrpl.org/network/validators | Network-wide status |
| XRP Scan | xrpscan.com | Network health |
| XRPL Discord | discord.gg/xrpl | Community issues |

---

## Document History

| Date | Author | Changes |
|------|--------|---------|
| 2025-12-05 | grapedrop, Claude | Initial proposal |
