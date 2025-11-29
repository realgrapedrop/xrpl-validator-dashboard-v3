# XRPL Validator Dashboard v3.0

### Code Name: "XRPL Monitor" 🛡️

*"Your no-frills validator monitoring solution. XRPL Monitor provides real-time monitoring through WebSocket streams and HTTP RPC APIs, giving you instant visibility into your validator's health and performance."*

**Real-time monitoring and alerting for XRPL validator nodes**

![Version](https://img.shields.io/badge/version-3.0.0--dev-blue)
![Python](https://img.shields.io/badge/python-3.8+-green)
![License](https://img.shields.io/badge/license-MIT-blue)

---

## 📊 Dashboard Preview

![XRPL Validator Dashboard](images/dashboard-preview.png)

*Real-time monitoring of XRPL validator performance with 40 metrics covering validation, consensus, network health, server state, etc. Features instant WebSocket updates, 1-second dashboard refresh, and smart validation counter with rippled restart detection.*

---

## 💡 My Inspirational True Story

As an engineer at one of the world's largest software companies and an XRPL validator operator with a stake in XRP, I experienced firsthand what every validator operator fears: undetected downtime. When my validator went offline without my knowledge, I quickly recovered and implemented critical tuning to prevent future incidents. But the experience revealed a fundamental gap in the validator ecosystem. While basic monitoring scripts exist, they lack the robustness and real-time visibility needed to operate a validator with the near-100% uptime that the network depends on. I envisioned something better: a comprehensive dashboard offering the commanding view of a ship's captain, coupled with instant alerts to catch issues before they impact network participation. This project was born from that necessity. Knowing I'm not alone in this responsibility, I'm sharing XRPL Monitor freely with the validator community, embracing the same open-source philosophy that Ripple championed with the XRP Ledger: collaborative innovation through permissive licensing, enabling every validator operator to contribute to network stability and reliability.

---

## 🏗️ The Technology Stack, and Why

**Core Components:**
- **Docker 28.3.3 + Compose v2.39.1** - Container platform that packages the entire monitoring stack into isolated, reproducible environments. Enables one-command deployment (`docker compose up`) with consistent behavior across any Linux system, eliminating "works on my machine" issues.

- **Grafana 12.1.1** - Industry-standard visualization platform used by Fortune 500 companies. Provides full dashboard customization, 15+ notification channels for alerts, and zero vendor lock-in with open source AGPLv3 licensing.

- **VictoriaMetrics v1.129.1** - High-performance time-series database purpose-built for metrics. Delivers 99% less disk usage than traditional databases while maintaining fast query performance for dashboard graphs and historical analysis.

- **vmagent v1.129.1** - Lightweight metrics collection agent that scrapes Prometheus-format metrics from all exporters and efficiently forwards them to VictoriaMetrics with built-in retry logic and buffering.

- **Node Exporter v1.10.2** - Standard Prometheus exporter for system metrics (CPU, memory, disk, network). Provides host-level monitoring to track the health of the machine running your validator.

**Custom Developed XRPL Monitor Components:**
- **Collector v3.0.0** - Python application using the official xrpl-py library to monitor your validator via WebSocket streams (real-time) and HTTP RPC (polling). Exports metrics in Prometheus format for VictoriaMetrics ingestion.

- **Uptime Exporter v3.0.0** - Lightweight WebSocket-based exporter that formats rippled uptime as "1d:18h:15m" for clean Grafana display, separate from the main collector for reliability.

- **State Exporter v3.0.0** - Real-time state monitoring exporter that polls rippled HTTP API every 1 second and implements a minimal Prometheus query API (`/api/v1/query`). Grafana queries this exporter directly for the State panel, bypassing VictoriaMetrics to achieve ~1 second state update latency (vs 20-30s through the normal metrics pipeline). Resource overhead: ~0.4% CPU, ~22MB memory.

**Why This Stack?**
Every component is battle-tested, open source, and professionally maintained by large communities. The official xrpl-py library ensures automatic compatibility with rippled updates. Docker provides one-command deployment with consistent behavior. This delivers enterprise reliability without enterprise costs. For detailed technical rationale, see [FAQ: Architecture & Technology](docs/FAQ.md#architecture--technology).

---

## 🚀 What's New in v3.0

v3.0 is a **complete architectural rewrite** featuring:

### Core Architecture
- ⚡ **Real-time WebSocket Streams** - Instant notifications (0s latency vs 3-6s in v2.0)
- 🐍 **xrpl-py Integration** - Official XRPL Python library with type-safe async clients
- 📊 **VictoriaMetrics** - Single time-series database (replaces SQLite + Prometheus)
- 🔄 **Event-Driven Architecture** - Async Python with WebSocket subscriptions
- 📉 **92% Fewer HTTP Requests** - From 42/min to 3.2/min
- 💾 **97% Less Disk Usage** - 325 MB vs 9.5 GB (30-day retention)

### Monitoring & Performance
- 🔍 **40+ Metrics** - Comprehensive validator, network, and system monitoring
- 📈 **Enhanced Monitoring** - Network validation tracking, consensus performance, peer events
- ⏱️ **1-Second Refresh** - Real-time dashboard updates for ledger tracking
- 💪 **State Persistence** - Smart counter & gauge recovery with rippled restart detection
- 🎯 **Validation Agreement Tracking** - 1h/24h windows with automatic state recovery
- 🛡️ **Component Health Monitoring** - Real-time status tracking for all monitoring stack components
- 🔄 **Auto-Recovery** - WebSocket heartbeat with exponential backoff reconnection
- 📊 **Performance Optimized** - 50% less RAM, 47% less CPU than v2.0

### Alerting & Notifications
- 🚨 **Built-in Alerting** - 10 auto-provisioned alert rules for critical validator states
- 📧 **Multi-Channel Notifications** - Email, Discord, Slack, Microsoft Teams, Telegram, PagerDuty
- 🔗 **Webhook Support** - Custom webhook integrations for automation
- ⚡ **Real-time Alerts** - Instant notifications via WebSocket event streams

### Deployment & Operations
- ⚡ **< 5 Minute Installation** - Automated setup with rippled auto-detection (tested on Ubuntu 22.04+)
- 🐳 **Fully Containerized** - Single `docker compose up` deployment
- 🛡️ **Non-Intrusive Installation** - See [Installation & Isolation Guide](docs/FULL_INSTALL_GUIDE.md#non-intrusive-installation--isolation)
- 🔒 **Type Safety** - Full Python type hints for better IDE support
- 📝 **Comprehensive Docs** - Architecture guides, metrics reference, troubleshooting
- 🛠️ **Lower Maintenance** - XRPL team maintains xrpl-py library

**📖 [Frequently Asked Questions (FAQ)](docs/FAQ.md)** - Common questions and answers

---

## 📋 System Architecture

### Overview

```
┌────────────────────────────────────────────────────────────────────┐
│  Docker Containers (All Services)                                  │
│                                                                    │
│  ┌──────────────────┐         ┌────────────────────┐               │
│  │ Grafana          │◄────────│ VictoriaMetrics    │               │
│  │                  │         │ (historical data)  │               │
│  └──────────────────┘         └────────────────────┘               │
│           ▲    ▲                         ▲                         │
│           │    │ HTTP :9103              │ HTTP :8428              │
│           │    │ (direct query)          │ POST /api/v1/import     │
│           │    │                         │                         │
│           │  ┌─┴────────────────┐        │                         │
│           │  │ State Exporter   │        │                         │
│           │  │ • Polls HTTP API │        │                         │
│           │  │   every 1s       │        │                         │
│           │  │ • /api/v1/query  │        │                         │
│           │  │ (bypasses VM)    │        │                         │
│           │  └──────────────────┘        │                         │
│           │ HTTP :3000                   │                         │
│           │ (Web UI)                     │                         │
│  ┌────────┴──────────────────────────────┴──────────┐              │
│  │ Collector (Python app - xrpl-py)                 │              │
│  │                                                  │              │
│  │ ┌─────────────────────┐  ┌─────────────────────┐ │              │
│  │ │ AsyncWebsocketClient│  │ AsyncJsonRpcClient  │ │              │
│  │ │ • ledger stream     │  │ • server_info (5s)  │ │              │
│  │ │ • server stream     │  │ • peers (60s)       │ │              │
│  │ │ • peer_status       │  │ • server_state (5m) │ │              │
│  │ │ • validations       │  │                     │ │              │
│  │ │ • consensus         │  │                     │ │              │
│  │ └─────────────────────┘  └─────────────────────┘ │              │
│  │                                                  │              │
│  │ Filesystem: Docker volume mount /rippled-data    │              │
│  │ • db size, nudb size (every 5m)                  │              │
│  └──────────┬──────────────────────┬────────────────┘              │
│             │                      │                               │
│  ┌──────────┴──────────┐   ┌───────┴─────────────┐                 │
│  │ vmagent             │   │ Node Exporter       │                 │
│  │                     │──►│                     │                 │
│  └─────────────────────┘   └─────────────────────┘                 │
│                  │                    │                            │
│                  │ HTTP :9100-9103    │ (scrapes /metrics)         │
│                  └────────────────────┘                            │
│                                                                    │
└──────────┬─────────────────────┬──────────────────┬────────────────┘
           │                     │                  │
           │ WebSocket :6006     │ HTTP :5005       │ Volume mount
           │ (subscribe/listen)  │ (polling)        │ /var/lib/rippled
           ▼                     ▼                  ▼
      ┌──────────────────────────────────────────────────┐
      │  rippled (External)                              │
      │                                                  │
      │  WebSocket Admin API + HTTP JSON-RPC API         │
      │  /var/lib/rippled (data → /rippled-data in ctr)  │
      └──────────────────────────────────────────────────┘
```

**For detailed architecture documentation, see [Architecture Overview](docs/ARCHITECTURE.md)**

---

## 💻 Technology Stack & Resource Requirements Overview

### Real-World Performance (Measured)

Based on continuous operation on a production system monitoring an active XRPL validator:

| Component | Version | CPU | Memory | Disk (30d) | Notes |
|-----------|---------|-----|---------|------------|-------|
| **Docker + Compose** | 28.3.3 + v2.39.1 | <1% | ~50 MB | - | Container runtime (overhead) |
| **Grafana** | 12.1.1 | 21.72% / <1%* | 128-141 MB | 51 MB | *Visualization: 20-25% when viewing dashboard, <1% when idle |
| **VictoriaMetrics** | v1.129.1 | 2.90% | 402 MB | 325 MB | Time-series database, 30-day retention |
| **vmagent** | v1.129.1 | <1% | 79 MB | - | Metrics scraper |
| **Node Exporter** | v1.10.2 | <1% | 12 MB | - | System metrics |
| **Collector** | 3.0.0 | 0.09% | 34 MB | - | Python app (WebSocket + HTTP polling) |
| **Uptime Exporter** | 3.0.0 | <1% | 27 MB | - | rippled uptime tracking |
| **State Exporter** | 3.0.0 | ~0.4% | 22 MB | - | Real-time state panel (1s updates) |
| **Total** | - | **~26% / ~4%*** | **~754 MB** | **376 MB** | *~26% when viewing dashboard, ~4% when idle |

**NOTE:** Performance metrics measured on production hardware ([see Test Environment Specs](#test-environment-specs)). Results may vary on different hardware - slower CPUs or systems with less RAM may show higher resource usage. These numbers represent steady-state operation after 3+ days of continuous monitoring.

**Understanding the CPU Numbers:**
- CPU percentages shown are **per-container**, not total server usage
- **Grafana Resource Behavior:**
  - **Viewing dashboard:** ~20-25% CPU (actively querying VictoriaMetrics, rendering panels, serving data)
  - **Idle (no viewers):** <1% CPU (just waiting for requests)
  - Memory stays consistent at ~130-140 MB regardless of viewing state
- On a 24-core server, the entire stack uses approximately **1-2% of total server CPU**
- **In perspective:** On a 92 GB RAM server, the monitor stack uses <1% of total memory

**Example: Full Server Context (Test Environment)**

| Process | CPU % | Memory | Notes |
|---------|-------|--------|-------|
| **rippled** | ~10% | ~18 GB | XRPL validator (the main workload) |
| **XRPL Monitor Stack** | ~8-12% / ~2-4%* | ~820 MB | *~8-12% when viewing dashboard, ~2-4% when idle |
| **Server Available** | ~80-90% | ~73 GB | Plenty of headroom |

*The monitoring stack adds minimal overhead relative to rippled itself. Your validator remains the primary workload. The biggest difference is Grafana: it uses ~20-25% CPU when actively rendering the dashboard in your browser (queries running, panels updating every second), but drops to <1% when no one is viewing it. All other components maintain steady resource usage regardless of browser activity.*

**Disk Growth Rate:**
- **30 days:** 325 MB (measured)
- **90 days:** ~974 MB (projected)
- **1 year:** ~3.9 GB (projected)

**Why So Efficient?**
- VictoriaMetrics uses superior compression (99% better than v2.0's Prometheus)
- Collector processes events in-memory before batch writes
- WebSocket streams eliminate redundant HTTP polling
- Smart deduplication and downsampling
- Optimized metric cardinality (fixed, predictable resource usage)

### Minimum Requirements

⚠️ **IMPORTANT:** The automated installer will check these requirements before installation.

| Resource | Minimum | Recommended | Notes |
|----------|---------|-------------|-------|
| **CPU** | 2 cores | 4+ cores | Additional headroom for rippled validator |
| **RAM** | 2 GB free | 4+ GB free | Stack uses ~820 MB, leave room for rippled |
| **Disk** | 1 GB free | 5+ GB free | ~325 MB/month growth rate (30-day retention) |
| **OS** | Ubuntu 20.04+ | Ubuntu 22.04+ LTS | Ubuntu 24.04 recommended |

### Test Environment Specs

Performance metrics above were measured on the following hardware:

| Component | Specification | Notes |
|-----------|--------------|-------|
| **CPU** | AMD EPYC 7443P 24-Core Processor | High-end server CPU - slower CPUs will show higher % usage |
| **RAM** | 92 GB total (64 GB free) | Plenty of headroom - monitoring uses <1% of total |
| **Disk** | NVMe SSD | Fast storage - HDDs may show slightly higher I/O wait |
| **OS** | Ubuntu 22.04 LTS | Kernel 5.15.x, Docker 24.x |
| **Network** | 1 Gbps | Monitoring active mainnet validator with ~50 peers |
| **Uptime** | 47 days | Metrics represent steady-state operation |

**Performance on Different Hardware:**
- **Budget VPS (2 cores, 4GB RAM):** Expect 5-10% CPU, 700-800 MB RAM - still very efficient
- **Mid-range Server (8 cores, 16GB RAM):** Expect 1-2% CPU, similar RAM usage
- **High-end Server (24+ cores, 64GB+ RAM):** Metrics shown above (sub-1% CPU)

⚠️ **Your mileage may vary** - Resource usage depends on:
- Number of peers your validator connects to
- Validation activity frequency
- Dashboard refresh rate and active viewers
- Query complexity and time ranges
- Host system I/O performance

### Resource Limits (Configured)

The stack includes safe resource limits to prevent runaway containers:

| Container | CPU Limit | Memory Limit | Purpose |
|-----------|-----------|--------------|---------|
| Grafana | 2.0 cores | 1 GB | Dashboard rendering and queries |
| Node Exporter | 0.2 cores | 128 MB | System metrics collection |
| Uptime Exporter | 0.1 cores | 256 MB | Uptime tracking |
| State Exporter | 0.1 cores | 128 MB | Real-time state updates (1s polling) |
| VictoriaMetrics | - | 512 MB* | High-performance cache configuration |
| Collector | Unlimited | Unlimited | Dynamic based on validator activity |
| vmagent | Unlimited | Unlimited | Scrapes metrics from exporters |

*VictoriaMetrics uses memory-mapped files, so actual resident memory (~420 MB measured) may exceed configured limit. This is normal and expected behavior. The 512 MB allocation provides generous cache sizes for optimal query performance.

---

## 📊 Metrics Coverage

**XRPL Validator Metrics:** The dashboard displays **40 XRPL validator monitoring panels** covering all aspects of validator health and performance.

| Category | Panels | Source |
|----------|--------|--------|
| **Validation** | 10 | WebSocket `validations` stream (real-time) + derived metrics |
| **Performance** | 8 | HTTP `server_info` (5s) + WebSocket streams |
| **Network** | 8 | WebSocket `peer_status` + HTTP `peers` (60s) |
| **Server** | 6 | WebSocket `server` stream + HTTP `server_info` (5s) |
| **Ledger** | 5 | WebSocket `ledger` stream (instant) |
| **Storage** | 2 | HTTP `server_state` (5min polling) + filesystem |
| **Info** | 1 | HTTP `server_state` (startup) |

**Total:** 40 XRPL validator panels with 51-63% from real-time WebSocket streams

**📋 [Complete Metrics Reference](docs/METRICS.md)** - Full list of all 40 metrics with descriptions, panel types, and categories

**Additional Monitoring:** The dashboard also includes system metrics (CPU, memory, disk, network) from Node Exporter that monitor the physical/virtual server hardware your validator runs on.

---

## 🚨 Alert Rules Coverage

**Auto-Provisioned Alert Rules:** The monitoring system includes **10 pre-configured alert rules** that automatically notify you of critical validator issues.

| Category | Rules | Severity Levels |
|----------|-------|-----------------|
| **Validation Performance** | 2 | 🔴 Critical: Validator not proposing, Agreement < 90% |
| **Network Health** | 3 | 🟡 Warning: Low peer count, high disconnections, connectivity issues |
| **System Performance** | 3 | 🔴 Critical: Memory exhaustion / 🟡 Warning: High load, I/O degradation |
| **Operational Status** | 2 | 🔴 Critical: Stuck syncing / 🔵 Info: Peer latency trends |

**Total:** 10 alert rules covering validator state, network health, and system resources

**Alert Channels Supported:**
- 📧 **Email** - SMTP (Gmail, SendGrid, Mailgun, AWS SES)
- 💬 **Chat Platforms** - Discord, Slack, Microsoft Teams, Telegram
- 📟 **On-Call Services** - PagerDuty (24/7 phone/SMS escalation)
- 🔗 **Custom Webhooks** - Generic HTTP endpoints for automation

**📋 [Complete Alert Configuration Guide](docs/ALERTS.md)** - Step-by-step setup for email and webhook notifications, testing procedures, custom alert rules, and troubleshooting

**Note:** Alerts are **optional** - the dashboard works perfectly without them. Configure notifications when you're ready for 24/7 peace of mind.

---

## 🎯 Key Improvements Over v2.0

**Tested side-by-side on same host monitoring same rippled validator:**

| Aspect | v2.0 | v3.0 | Improvement |
|--------|------|------|-------------|
| **HTTP RPC** | 42/min | 3.2/min | ⬇️ 92% reduction |
| **WebSocket** | None | 5 streams | 🆕 Real-time event streams |
| **Latency** | 3-6 seconds | 0s (instant) | 🛠️ Real-time |
| **Code Complexity** | Manual JSON | xrpl-py classes | 🛠️ 60% less code |
| **Database** | 2 (SQLite + Prometheus) | 1 (VictoriaMetrics) | 🛠️ Single database |
| **RAM Usage** | ~609 MB | ~729 MB | +120 MB (negligible)* |
| **Disk Usage (30d)** | 9.5 GB | 70 MB | ⬇️ **99% reduction** |
| **Maintenance** | I maintain | XRPL team (xrpl-py) | 🆕 Lower burden |
| **Deployment** | Mixed (filesystem + Docker) | Fully containerized | 🛠️ `docker compose` only |
| **Type Safety** | None | Full type hints | 🆕 Better IDE support & type checking |
| **Alerting** | None | 10 auto-provisioned rules | 🆕 Built-in monitoring |
| **Alert Channels** | None | 6+ (Email, Discord, Slack, Teams, Telegram, PagerDuty, webhooks) | 🆕 Multi-channel notifications |
| **Counter Persistence** | None | Smart recovery with rippled restart detection | 🆕 No data loss on monitor restart |

***Performance Analysis:** v3.0 uses **120 MB more RAM** (~20% increase) because it powers real-time WebSocket streams, event-driven architecture, and VictoriaMetrics' superior time-series compression. In return, it delivers **9.2 GB less disk usage** (97% reduction). **The trade-off is worth it:** negligible RAM cost for massive disk savings, instant monitoring, 92% fewer API calls, and modern containerized infrastructure.

**Performance Reports:** See [PERFORMANCE_REPORT.md](docs/PERFORMANCE_REPORT.md) for comprehensive performance analysis with real-world metrics. Current production monitoring shows even better results than baseline: **~21% CPU** (47% reduction from v2.0), **~606 MB RAM** (50% reduction), and **325 MB disk** for 30-day retention (97% reduction). The monitoring stack continues to improve in efficiency despite additional state persistence features.

---

## 📦 Installation

### Prerequisites

- **Ubuntu 20.04 LTS or later** (required for auto-installation)
- **Docker** (installer checks for presence)
- **Docker Compose** (auto-installed on Ubuntu if not present)
- XRPL validator node (rippled) running locally
- rippled WebSocket admin API on port 6006 with `admin = 127.0.0.1` configured
- (Optional) rippled HTTP admin API on port 5005

See [rippled Configuration Guide](docs/RIPPLED-CONFIG.md) for detailed setup instructions and example configurations.

### Quick Start

**IMPORTANT:** The dashboard must be installed on the **same machine** as your rippled validator. The collector requires filesystem access to `/var/lib/rippled` for database size metrics. See [FAQ: Why same-host requirement?](docs/FAQ.md#why-must-xrpl-monitor-run-on-the-same-machine-as-rippled) for details.

```bash
# Navigate to your preferred installation directory (e.g., home directory)
cd ~

# Clone repository (on the same machine running rippled)
git clone https://github.com/realgrapedrop/xrpl-validator-dashboard-v3.git

# Change to the install directory
cd xrpl-validator-dashboard-v3

# Run installer
sudo ./install.sh

# Check status
docker compose ps

# Or use cleaner formatted output
docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}" | grep xrpl-monitor
```

The dashboard will be available at: **http://localhost:3000**

**Note:** If port 3000 is already in use (e.g., running v2.0), the installer will automatically detect the conflict and suggest the next available port.

Default Grafana credentials:
- Username: `admin`
- Password: `admin` (change on first login)

**📖 For detailed installation instructions, troubleshooting, and component versions, see [Complete Installation Guide](docs/FULL_INSTALL_GUIDE.md)**

### Uninstalling

To completely remove the monitoring stack:

```bash
cd xrpl-validator-dashboard-v3
sudo ./uninstall.sh
```

The uninstall script will:
- ✅ Stop and remove all Docker containers
- ✅ Remove all Docker volumes (metrics data, grafana data, vmagent data)
- ✅ Remove Docker network
- ✅ Clean up installation logs

**What is NOT removed:**
- Docker and docker-compose-plugin (system dependencies)
- Project directory (for potential reinstall)
- rippled installation (not managed by this installer)

**📖 For detailed uninstall instructions and options, see [Complete Installation Guide - Uninstalling](docs/FULL_INSTALL_GUIDE.md#uninstalling)**

---

## 🔄 Migration from v2.0

**Important:** v3.0 is a complete rewrite and **cannot upgrade in-place** from v2.0. A clean installation is recommended.

### Recommended Migration Path

1. **Run v2.0 and v3.0 side-by-side** (recommended for testing)
   - v2.0 runs on port 3000 by default
   - v3.0 installer will auto-detect port conflict and suggest port 3001
   - Test v3.0 for 24-48 hours to ensure all metrics are correct
   - See [FAQ: Can I run v2.0 and v3.0 side by side?](docs/FAQ.md#can-i-run-v20-and-v30-side-by-side)

2. **Stop v2.0 when satisfied with v3.0**
   ```bash
   cd /path/to/v2.0
   sudo ./uninstall.sh
   ```

3. **Optionally reconfigure v3.0 to use port 3000**
   - Edit `docker-compose.yml` and change Grafana port mapping
   - Restart: `docker compose down && docker compose up -d`

**Note:** Historical data from v2.0 cannot be imported into v3.0 due to different database architectures (SQLite/Prometheus vs VictoriaMetrics). A migration script is planned for a future release but is not currently available.

---

## 📖 Documentation Reference

### Essential Guides
- **[FAQ](docs/FAQ.md)** - Frequently asked questions and troubleshooting
- **[Performance Tuning Guide](docs/TUNING.md)** - Optimize for your hardware and workload
- **[v2.0 vs v3.0 Comparison](docs/V2_VS_V3_COMPARISON.md)** - Comprehensive comparison guide
- **[Dashboard Themes](docs/DASHBOARD_THEMES.md)** - Theme switching guide and customization

### Configuration & Deployment
- [Complete Installation Guide](docs/FULL_INSTALL_GUIDE.md) - Detailed installation instructions with system requirements
- [rippled Configuration Guide](docs/RIPPLED-CONFIG.md) - Admin access setup and example configs
- [Docker Installation](docs/DOCKER_INSTALL.md) - Docker setup for Ubuntu
- [Docker Advanced Deployment](docs/DOCKER_ADVANCED_DEPLOYMENT.md) - Containerized deployment options and Rippled-In-A-Box
- [Cloudflare Public Dashboard](docs/CLOUDFLARE-GUIDE-XRPL-MONITOR.md) - Deploy public monitoring with Cloudflare Tunnel
- [Architecture Overview](docs/ARCHITECTURE.md) - Technical architecture and design decisions

### Operations & Maintenance
- [Backup and Restore](docs/BACKUP_RESTORE.md) - Grafana backup procedures before risky operations
- [Alert Configuration Guide](docs/ALERTS.md) - Complete guide for email/webhook notifications, testing, and custom alerts
- [Component Upgrades](docs/UPGRADE_GUIDE.md) - Update Grafana, VictoriaMetrics, and other components
- [Quick Time Ranges](docs/GRAFANA_QUICK_TIME_RANGES.md) - Dashboard time range navigation shortcuts

### Reference
- [Metrics Reference](docs/METRICS.md) - Complete metrics documentation (40 panels)
- [Alert Rules Reference](docs/GRAFANA_ALERT_RULES.md) - Technical alert rule specifications (10 auto-provisioned rules)
- [Changelog](docs/CHANGELOG.md) - Version history and changes
- [Release Notes](docs/RELEASE_NOTES.md) - Detailed release information

---

## 🏗️ Development History

This project follows semantic versioning:

- **v1.0** - Original dashboard (basic monitoring)
- **v2.0** - Current stable release (SQLite + Prometheus, HTTP polling)
  - Repository: [xrpl-validator-dashboard](https://github.com/realgrapedrop/xrpl-validator-dashboard)
  - Status: Maintenance mode (bug fixes only)
- **v3 planning phase** - Architecture analysis and technology validation
  - Location: `/home/grapedrop/projects/xrpl-validator-dashboard-v3`
  - Purpose: Planning docs, POC tests, decision rationale
  - Status: Archived (reference only, never released)
- **v3.0** - Complete rewrite (this repository) 🎯
  - Code Name: "XRPL Monitor" 🛡️
  - Event-driven WebSocket architecture
  - xrpl-py integration (WebSocket + HTTP API)
  - VictoriaMetrics single database
  - Based on v3 planning and research

---

## 🤝 Contributing

Contributions welcome! Please read [CONTRIBUTING.md](docs/CONTRIBUTING.md) first.

### Development Setup

```bash
# Clone repository
git clone https://github.com/realgrapedrop/xrpl-validator-dashboard-v3.git
cd xrpl-validator-dashboard-v3

# Create virtual environment
python3 -m venv .venv
source .venv/bin/activate

# Install dependencies
pip install -r requirements.txt
pip install -r requirements-dev.txt

# Run tests
pytest tests/

# Run linting
black src/
mypy src/
```

---

## 📄 License

**Code Name:** "XRPL Monitor"

Maximum freedom with minimal restrictions. Use it, modify it, distribute it, even monetize it. Just keep the attribution. That's the deal - see [LICENSE](LICENSE) for details

---

## 🙏 Acknowledgments

- **XRPL Team** - For [xrpl-py library](https://xrpl.org/docs/references) and XRPL protocol
- **VictoriaMetrics** - For excellent time-series database
- **Grafana Labs** - For visualization platform
- **v2.0 Users** - For feedback and feature requests that shaped v3.0

---

## 📞 Support

- **Issues:** [GitHub Issues](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues)
- **Discussions:** [GitHub Discussions](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/discussions)
- **XRPL Discord:** `#validators` channel

---

## 🗺️ Roadmap

### v3.0.0 (Current Development)
- [x] Architecture planning and validation
- [x] xrpl-py integration validation
- [x] Project setup and structure
- [x] VictoriaMetrics integration
- [x] WebSocket stream handlers (5 streams: ledger, server, peer_status, validations, consensus)
- [x] HTTP polling implementation (server_info, peers, server_state)
- [x] Filesystem monitoring (db/nudb size tracking)
- [x] Grafana dashboard creation and provisioning
- [x] Alert rules provisioning (10 rules auto-configured)
- [x] Multi-channel alert notifications (Email, Discord, Slack, Teams, Telegram, PagerDuty, Webhooks)
- [x] Real-time dashboard updates (1-second refresh, instant queries)
- [x] Dashboard theme system (transparent/opaque with instant switching)
- [x] Installation scripts
- [x] Documentation (README, METRICS, INSTALLATION, COMPARISON, THEMES)
- [ ] **Formal testing suite (pytest, integration tests) - HIGH PRIORITY**
- [ ] Production deployment testing and validation

### v3.1.0 (Future)
- [ ] Multi-validator support
- [ ] Custom alert rules
- [ ] Mobile-responsive dashboards
- [ ] Historical data comparison

### v3.2.0 (Future)
- [ ] Prometheus remote write support
- [ ] Custom metric exporters
- [ ] API for external integrations

---

**Built with ❤️ for the XRPL validator community**
