# XRPL Monitor - Complete Installation Guide

**Version:** 3.0
**Last Updated:** 2025-11-16

This comprehensive guide covers everything you need to install, configure, and operate the XRPL Validator Dashboard monitoring system.

---

## Table of Contents

- [Prerequisites](#prerequisites)
- [Non-Intrusive Installation & Isolation](#non-intrusive-installation--isolation)
- [Pre-Installation Checklist](#pre-installation-checklist)
- [Installation Steps](#installation-steps)
- [Installation Flow Diagram](#installation-flow-diagram)
- [What the Installer Does](#what-the-installer-does)
- [What the Installer Does NOT Do](#what-the-installer-does-not-do)
- [Advanced Deployment Scenarios](#advanced-deployment-scenarios)
- [Post-Installation Setup](#post-installation-setup)
- [Dashboard Customization](#dashboard-customization)
- [Alert Configuration](#alert-configuration)
- [Daily Operations](#daily-operations)
- [Backup and Restore](#backup-and-restore)
- [Upgrading](#upgrading)
- [Uninstalling](#uninstalling)
- [Performance Tuning](#performance-tuning)
- [Advanced Deployments](#advanced-deployments)
- [Security Hardening](#security-hardening)
- [FAQ](#faq)
- [Troubleshooting](#troubleshooting)
- [Upgrade Instructions](#upgrade-instructions)
- [Next Steps](#next-steps)
- [Getting Help](#getting-help)
- [Additional Documentation](#additional-documentation)
- [System Architecture](#system-architecture)
- [Metrics Reference](#metrics-reference)

---

## Prerequisites

### System Requirements

| Requirement | Specification |
|-------------|---------------|
| **Operating System** | Ubuntu 20.04 LTS or later (required for auto-installation) |
| **Docker** | Version 23.0+ (tested with 28.3.3) - See [Docker installation modes](FAQ.md#what-docker-installation-mode-does-the-installer-use-can-i-use-rootless-mode) |
| **Docker Compose** | Version 2.0+ (auto-installed on Ubuntu if missing) |
| **rippled** | Running locally on same machine |
| **Admin Access** | rippled WebSocket admin API on port 6006 |
| **Disk Space** | ~500 MB for container images, ~325 MB for 30-day metrics |
| **Memory** | ~729 MB RAM total (VictoriaMetrics ~400 MB, Monitor ~200 MB, Grafana ~130 MB) |

### rippled Configuration Requirements

XRPL Monitor requires:

1. **WebSocket Admin API** enabled on port 6006 (default)
2. **Admin access restricted to localhost** (`admin = 127.0.0.1` in rippled.cfg)
3. **(Optional)** HTTP Admin API on port 5005 for fallback operations
4. **Filesystem access** to `/var/lib/rippled` for database size metrics

**Example rippled.cfg:**

```ini
[port_ws_admin_local]
port = 6006
ip = 127.0.0.1
admin = 127.0.0.1
protocol = ws
```

See [rippled Configuration Guide](RIPPLED-CONFIG.md) for detailed setup instructions.

---

## Non-Intrusive Installation & Isolation

The XRPL Validator Monitor stack is designed to run alongside your existing rippled validator **without any modifications or interference** to the validator itself. The monitoring stack is completely isolated and operates in read-only mode.

### Key Isolation Features

**Complete Separation:**
- Monitoring stack runs in Docker containers with its own network
- rippled validator runs independently (native process or separate Docker container)
- No shared resources or dependencies between validator and monitoring

**Read-Only Access:**
- Monitor only reads metrics via rippled's WebSocket and HTTP APIs
- Never modifies validator configuration or state
- Uses localhost connections (no network exposure)

**Zero Impact:**
- Monitoring uses minimal CPU (<3%) and RAM (~729 MB)
- No interference with validator consensus or performance
- Can be stopped/restarted without affecting validator operation

### Deployment Scenarios

The monitoring stack supports both deployment scenarios:

**Native rippled Installation:**

![XRPL Monitor with Native rippled](/images/xrpl-monitor-architecture-rippled-native.png)

- rippled runs as native process on the host
- Monitoring stack runs in Docker containers
- Collector connects to rippled via localhost

**Docker rippled Installation:**

![XRPL Monitor with Docker rippled](/images/xrpl-monitor-architecture-rippled-docker.png)

- rippled runs in its own Docker container/network
- Monitoring stack runs in separate Docker network
- Collector uses host network mode to access rippled on localhost

Both scenarios maintain complete isolation between validator and monitoring systems, ensuring your validator remains unaffected by the monitoring infrastructure.

---

## Pre-Installation Checklist

Before running the installer, verify:

- [ ] **Docker is installed** - Check with `docker --version`
- [ ] **rippled is running** - Check with `rippled server_info`
- [ ] **Admin API is enabled** - Check WebSocket on port 6006
- [ ] **Same-host requirement** - XRPL Monitor must run on same machine as rippled
- [ ] **Port availability** - Ports 3000 (Grafana), 8428 (VictoriaMetrics), 9100-9102 (Exporters)
- [ ] **Sudo access** - Installation requires sudo for Docker operations

**Need to install Docker?** See [Docker Installation Guide](DOCKER_INSTALL.md).

**About Docker Security Warning:** If the installer installs Docker for you, you'll see a security warning about Docker daemon privileges. This is normal - see [FAQ: Docker Installation Modes](FAQ.md#what-docker-installation-mode-does-the-installer-use-can-i-use-rootless-mode) for a detailed explanation of what this means and why Standard Mode is recommended for validator monitoring.

💡 **Common Questions:**

<details>
<summary><strong>Why must XRPL Monitor run on the same machine as rippled?</strong></summary>

The collector requires:
1. **Filesystem access** to `/var/lib/rippled` for database size metrics
2. **Docker socket access** for fallback peer metrics
3. **Localhost access** to rippled admin API (secured to 127.0.0.1)

Remote monitoring is not supported in v3.0. See [FAQ: Same-host requirement](FAQ.md#why-must-xrpl-monitor-run-on-the-same-machine-as-rippled) for technical details.
</details>

<details>
<summary><strong>Can I run v2.0 and v3.0 side by side?</strong></summary>

Yes! Both versions can run simultaneously on different ports:
- v2.0: Uses port 3000 by default
- v3.0: Installer will detect port conflict and suggest 3001

The installer handles port conflicts automatically. See [ARCHITECTURE_SIDE_BY_SIDE.md](ARCHITECTURE_SIDE_BY_SIDE.md) for multi-instance setup.
</details>

---

## Installation Steps

### Step 1: Clone Repository

Clone the XRPL Monitor repository **on the same machine running rippled**:

```bash
# Clone from GitHub
git clone https://github.com/realgrapedrop/xrpl-validator-dashboard-v3.git

# Navigate to project directory
cd xrpl-validator-dashboard-v3
```

**Why same machine?** The collector requires filesystem access to `/var/lib/rippled` for database size metrics. See [FAQ: Same-host requirement](FAQ.md#why-must-xrpl-monitor-run-on-the-same-machine-as-rippled) for details.

### Step 2: Run Installer

Execute the installation script with sudo:

```bash
sudo ./install.sh
```

**What happens next:**

1. Installer checks for Docker (fails if not present)
2. Installs Docker Compose if missing (Ubuntu only)
3. Checks for port conflicts on 3000, 8428, 8427, 9100-9102
4. Prompts for Grafana port (accepts default or suggests next available)
5. Prompts for email alert configuration (optional - see [Email Alert Configuration NOTE](#phase-2-configuration))
6. Pulls container images from Docker Hub
7. Starts all services
8. Auto-provisions Grafana datasource, dashboard, and alerts
9. Reports access URL and credentials

**Installation time:** < 5 minutes (depending on download speed and user input)

💡 **Common Question:**

<details>
<summary><strong>What if port 3000 is already in use?</strong></summary>

The installer automatically detects port conflicts and suggests alternatives:
- If 3000 is occupied, it suggests 3001
- If 3001 is occupied, it suggests 3002
- And so on...

You can also specify a custom port when prompted. The installer updates docker-compose.yml automatically.
</details>

### Step 3: Verify Installation

Check service status:

```bash
docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}" | grep xrpl-monitor
```

**Expected output:**

```
NAME                        IMAGE                             VERSION  STATUS
xrpl-monitor-grafana        grafana/grafana                   latest   Up      14     hours
xrpl-monitor-collector      xrpl-validator-dashboard-v3       Up       25      hours
xrpl-monitor-vmagent        victoriametrics/vmagent           latest   Up      44     hours
xrpl-monitor-node-exporter  prom/node-exporter                v1.8.2   Up      44     hours  (healthy)
xrpl-monitor-victoria       victoriametrics/victoria-metrics  latest   Up      14     hours
```

### Step 4: Access Dashboard

Open your browser to:

```
http://localhost:3000
```

**Default credentials:**
- Username: `admin`
- Password: `admin`

You'll be prompted to change the password on first login.

---

## Installation Flow Diagram

The following diagram shows the complete installation flow from start to finish:

```mermaid
sequenceDiagram
    autonumber
    actor User
    box rgb(240, 240, 240) Ubuntu Server
    participant Installer as install.sh
    participant SystemOS as System OS
    participant Docker
    participant Monitor as XRPL Monitor<br/>[System Stack]
    end
    actor GitHub as GitHub<br/>(Source Code)
    actor DockerHub as Docker Hub<br/>(Image Registry)

    User->>SystemOS: git clone xrpl-validator-dashboard-v3
    SystemOS->>GitHub: Request repository
    GitHub-->>SystemOS: ✓ Repository files downloaded
    SystemOS-->>User: ✓ Repository cloned
    User->>SystemOS: cd xrpl-validator-dashboard-v3
    User->>Installer: Run sudo ./install.sh

    rect rgb(255, 244, 225)
    Note over Installer,SystemOS: Phase 1: System Requirements Check
    Installer->>SystemOS: Check CPU cores (min: 2)
    Installer->>SystemOS: Check RAM (min: 2GB free)
    Installer->>SystemOS: Check disk space (min: 500MB)
    Installer->>SystemOS: Check OS version (Ubuntu 20.04+)
    alt Requirements not met
        Installer->>User: ⚠️ Display warnings with recommendations
        Installer->>User: Continue anyway? [y/N]
        alt User declines
            Note right of User: Installation stops
        end
    else Requirements met
        SystemOS-->>Installer: ✓ All checks passed
    end
    end

    rect rgb(255, 235, 215)
    Note over Installer,SystemOS: Phase 2: Pre-Installation Checks
    Installer->>SystemOS: Check Docker installed?
    alt Docker not found
        SystemOS-->>Installer: ❌ Not installed
        Installer-->>User: Error: Install Docker first (see DOCKER_INSTALL.md)
        Note right of User: Installation stops.<br/>See docs/DOCKER_INSTALL.md
    else Docker found
        SystemOS-->>Installer: ✓ Docker available
        Installer->>SystemOS: Check Docker Compose?
        alt Missing on Ubuntu
            Installer->>SystemOS: Install Docker Compose
            SystemOS-->>Installer: ✓ Installed
        end
    end
    Installer->>SystemOS: Verify VictoriaMetrics optimized config
    alt Config not optimized
        Installer-->>User: ❌ Error: Restore docker-compose.yml
        Note right of User: Installation stops
    else Config verified
        SystemOS-->>Installer: ✓ Optimized settings confirmed
    end
    end

    rect rgb(230, 245, 255)
    Note over Installer,User: Phase 3: Configuration
    Installer->>User: Prompt for Grafana port
    User-->>Installer: Enter port (or accept default)
    Installer->>User: Configure email alerts? (optional)
    User-->>Installer: Enter email or skip
    Installer->>SystemOS: Update docker-compose.yml with ports
    Installer->>SystemOS: Configure alert email (if provided)
    end

    rect rgb(255, 245, 235)
    Note over Installer,SystemOS: Phase 4: rippled Auto-Detection
    Installer->>SystemOS: Check for .env file
    alt .env not found
        Installer->>SystemOS: Run scripts/detect-rippled.sh
        Note over Installer,SystemOS: Scan ports 5000-5100 (HTTP)<br/>Scan ports 6000-6100 (WebSocket)
        SystemOS->>SystemOS: Test HTTP with server_info
        SystemOS->>SystemOS: Test WebSocket for rippled response
        SystemOS-->>Installer: ✓ Detected endpoints
        Installer->>SystemOS: Create .env with detected values
    else .env exists
        Installer->>SystemOS: Use existing .env configuration
    end
    end

    rect rgb(225, 245, 225)
    Note over Installer,DockerHub: Phase 5: Service Deployment
    Installer->>Docker: docker compose build
    Docker->>DockerHub: Pull base images (grafana, victoria, vmagent, node-exporter)
    DockerHub-->>Docker: ✓ Images downloaded
    Docker->>Docker: Build collector image (Python)
    Docker-->>Installer: ✓ All images ready
    Installer->>Docker: docker compose up -d
    Docker->>Docker: Create persistent volumes
    Docker->>Monitor: Start all containers (5 services)
    Monitor-->>Docker: ✓ Services started
    Docker-->>Installer: ✓ All services running
    end

    rect rgb(225, 235, 255)
    Note over Installer,Monitor: Phase 6: Grafana Configuration
    Note over Monitor: Datasource auto-configured via provisioning
    Installer->>Monitor: Wait for Grafana to be ready (5 sec)
    Installer->>Monitor: Import dashboard via Grafana API
    Note over Installer,Monitor: One-time import (user has full control after)
    Monitor-->>Installer: ✓ Dashboard imported
    Note over Monitor: 12 alert rules auto-provisioned
    Note over Monitor: ✓ Grafana fully configured
    end

    rect rgb(225, 245, 225)
    Note over Installer,User: Phase 7: Verification & Completion
    Installer->>Docker: docker compose ps
    Docker-->>Installer: Service status
    Installer->>User: ✓ Grafana URL: http://localhost:port
    Installer->>User: ✓ Credentials: admin/admin
    Installer->>User: ✓ Installation complete (< 5 min)
    end

    rect rgb(240, 255, 240)
    Note over User,Monitor: Access Dashboard
    User->>Monitor: Open browser to http://localhost:port
    Monitor-->>User: Grafana login page
    User->>Monitor: Enter admin/admin credentials
    Monitor-->>User: ✓ XRPL Monitor Dashboard loaded
    Note over User: Monitor your validator in real-time!
    end
```

**System Stack Components:**

The installer pulls the following tested container images from Docker Hub:

- **Grafana** (v12.1.1) - Dashboard and visualization platform
- **VictoriaMetrics** (v1.129.1) - Time-series database
- **vmagent** (v1.129.1) - Metrics collection agent
- **Node Exporter** (v1.10.2) - System metrics exporter
- **Collector** (Python) - XRPL validator metrics collector (built locally)

**NOTE:** The installer uses tested, production-ready versions of all components. For information on upgrading to newer versions, see [UPGRADE_GUIDE.md](UPGRADE_GUIDE.md).

---

## What the Installer Does

### Phase 1: Pre-Installation Checks

**Docker Verification:**
- Checks if Docker is installed (`docker --version`)
- **Fails installation** if Docker not found - must install manually
- See [How to install Docker](DOCKER_INSTALL.md) for instructions

**Docker Compose Setup:**
- Checks for Docker Compose (`docker compose version`)
- **Auto-installs** if missing on Ubuntu systems
- On other distros, installation fails - install manually

**Port Conflict Detection:**
- Checks availability of default ports:
  - 3000 (Grafana)
  - 8428 (VictoriaMetrics)
  - 8427 (vmagent)
  - 9100 (Node Exporter)
  - 9101 (Uptime Exporter)
  - 9102 (State Exporter)
- Suggests next available port if conflict detected
- **Smart logic:** If port 3000 occupied, suggests 3001, then 3002, etc.

### Phase 2: Configuration

**Grafana Port Selection:**
```
Grafana port [3000]:
```
- Press Enter to accept default
- Or enter custom port number
- Installer validates port availability
- Auto-updates `docker-compose.yml` with selected port

**Email Alert Configuration (Optional):**
```
Configure email alerts? [y/N]:
```
- Enter email address to receive alert notifications
- Skip by pressing Enter or typing `n`
- Supports Gmail, Outlook, custom SMTP servers
- Configures Grafana notification channels automatically

**NOTE:** Email alerts require SMTP credentials (username/password) to send notifications. These credentials are stored in `docker-compose.yml` and used by Grafana to authenticate with your email provider. If you're uncomfortable storing email credentials, consider using **webhooks** instead - they don't require credentials but do need a webhook URL endpoint (e.g., Discord webhook, Slack incoming webhook, or custom webhook receiver). You can configure webhooks after installation via Grafana's Contact Points settings.

**File Generation:**
- Creates `docker-compose.yml` with selected ports
- Configures volume mounts: `/var/lib/rippled` → `/rippled-data` (read-only)
- Sets up network configuration for service communication

### Phase 3: Service Deployment

**Container Image Pulls:**

The installer pulls tested, production-ready images from Docker Hub:

| Image | Version | Size | Purpose |
|-------|---------|------|---------|
| `grafana/grafana` | 12.1.1 | ~310 MB | Dashboard platform |
| `victoriametrics/victoria-metrics` | v1.129.1 | ~18 MB | Time-series database |
| `victoriametrics/vmagent` | v1.129.1 | ~17 MB | Metrics agent |
| `prom/node-exporter` | v1.10.2 | ~10 MB | System metrics |

**Collector Build:**
- Builds Python collector image from local Dockerfile
- Installs xrpl-py, aiohttp, and other dependencies
- **Image size:** ~150 MB
- **Runtime RAM:** ~200 MB

**Volume Creation:**

Persistent volumes for data retention:

| Volume | Purpose | Typical Size (30d) |
|--------|---------|-------------------|
| `grafana-data` | Dashboards, users, settings | ~10 MB |
| `victoria-metrics-data` | Time-series metrics | ~50-70 MB |

**Service Startup:**
```bash
docker compose up -d
```
- Starts all 5 containers in background (`-d` flag)
- Containers restart automatically on host reboot
- Health checks ensure services are ready

### Phase 4: Auto-Provisioning

**Datasource Configuration:**
- Adds VictoriaMetrics as Grafana datasource
- URL: `http://victoria-metrics:8428`
- No authentication required (internal network)

**Dashboard Import:**
- Imports main dashboard: `xrpl-validator-main.json`
- Includes 60+ panels across 8 categories
- Real-time panels use fixed 5-minute time ranges

**Alert Rules Provisioning:**

Auto-configures 12 alert rules across 3 categories:

| Category | Rules | Examples |
|----------|-------|----------|
| **Critical Monitoring** | 5 | Validator not proposing, Agreement < 90%, Unhealthy state, WebSocket/HTTP down |
| **Network Monitoring** | 3 | Low peer count, high disconnections, connectivity issues |
| **Performance Monitoring** | 4 | High load factor, I/O latency, peer latency, memory usage |

**Notification Channels:**
- Email (if configured during setup)
- Webhook support for Discord, Slack, Teams, Telegram, PagerDuty

### Phase 5: Verification

**Access Information:**
```
✓ Installation complete!
✓ Grafana URL: http://localhost:3000
✓ Default credentials: admin/admin
✓ Dashboard: XRPL Validator Main
```

**Service Status Check:**
```bash
docker compose ps
```

**Health Verification:**
- Grafana health check: `http://localhost:3000/api/health`
- VictoriaMetrics health: `http://localhost:8428/health`
- Node Exporter metrics: `http://localhost:9100/metrics`
- Uptime Exporter metrics: `http://localhost:9101/metrics`
- State Exporter metrics: `http://localhost:9102/metrics`

### Directory Structure

After installation, your project directory will have the following structure:

```
xrpl-validator-dashboard-v3/
├── install.sh                          # Automated installation script
├── uninstall.sh                        # Clean uninstall script
├── manage.sh                           # Stack management utility
├── docker-compose.yml                  # Service definitions
├── Dockerfile                          # Collector container build
├── .env                                # Environment configuration (created from .env.example)
├── .env.example                        # Example configuration template
├── README.md                           # Main project documentation
├── LICENSE                             # Project license
├── requirements.txt                    # Python dependencies (collector)
├── requirements-dev.txt                # Development dependencies
├── config/
│   ├── grafana/
│   │   └── provisioning/
│   │       ├── datasources/            # VictoriaMetrics datasource
│   │       ├── dashboards/             # Dashboard YAML config and JSON files
│   │       └── alerting/               # Alert rules and contact points
│   └── vmagent/                        # Metrics scraping config
├── src/                                # Collector application
│   ├── monitor/                        # Main monitoring code
│   ├── exporters/                      # Custom exporters (uptime, etc.)
│   └── requirements.txt                # Python dependencies
├── scripts/                            # Utility scripts
│   ├── backup-grafana.sh               # Backup Grafana data
│   ├── restore-grafana.sh              # Restore Grafana data
│   ├── detect-rippled.sh               # Auto-detect rippled endpoints
│   ├── monitor_resources.sh            # Resource monitoring
│   ├── setup-grafana-folders.sh        # Grafana folder setup
│   └── switch_theme.py                 # Dashboard theme switcher
├── logs/                               # Application logs (auto-created)
├── docs/                               # Complete documentation
├── tests/                              # Test suite
└── images/                             # Documentation images
```

**Key Files:**

- **install.sh** - One-command installation with auto-detection
- **uninstall.sh** - Clean removal of all components
- **manage.sh** - Interactive management utility (start/stop/restart/logs/backup/restore/advanced config)
- **docker-compose.yml** - Defines all 6 services and their configurations

**Key Directories:**

- **config/grafana/provisioning/** - Grafana auto-configuration (datasources, alerts) and dashboard template
- **src/monitor/** - Python collector that connects to rippled WebSocket
- **scripts/** - Utility scripts for backup, restore, and monitoring
- **logs/** - Application logs (auto-created on first run)
- **docs/** - Complete documentation (installation, configuration, troubleshooting)
- **Docker volumes** (managed by Docker):
  - `grafana-data` - Grafana settings, users, dashboards
  - `victoria-metrics-data` - Time-series metrics storage

---

## What the Installer Does NOT Do

Important limitations:

- ❌ **Does not install Docker** - Must be pre-installed (see [DOCKER_INSTALL.md](DOCKER_INSTALL.md))
- ❌ **Does not modify rippled configuration** - rippled admin API must already be enabled
- ❌ **Does not require root access to rippled** - Only needs filesystem read access
- ❌ **Does not interfere with v2.0** - Both versions can run side-by-side safely
- ❌ **Does not import v2.0 historical data** - Clean installation with fresh metrics

---

## Advanced Deployment Scenarios

The default installation uses Docker Compose with host networking and is suitable for most users.

🔧 **Advanced Users:** Custom Docker Deployments

<details>
<summary><strong>Click to expand advanced deployment options</strong></summary>

The default installation (host networking) works for 95% of users. However, if you're building custom deployments, see:

**[Docker Advanced Deployment Guide](DOCKER_ADVANCED_DEPLOYMENT.md)** - Comprehensive guide covering:

**Architecture Options:**
- Host networking vs bridge networking
- Container-to-container communication
- Network isolation strategies

**Rippled-In-A-Box Integration:**
- All-in-one containerized stack
- Turnkey deployment configuration
- Volume sharing between containers

**Custom Configurations:**
- Volume mounts (Docker socket, rippled data)
- Environment variables
- Network setup and DNS resolution

**Deployment Scenarios:**
- Native rippled on host
- Docker rippled in containers
- Hybrid configurations

**Docker-Specific Troubleshooting:**
- Connection issues
- Permission problems
- Network access debugging

**When to use this guide:**
- ✅ Building a Rippled-In-A-Box turnkey deployment
- ✅ Running rippled in Docker alongside the monitor
- ✅ Customizing Docker networking configuration
- ✅ Understanding volume mounts and container architecture
- ✅ Deploying in complex network environments

**Not needed for:**
- ❌ Standard installation (default host networking works)
- ❌ Basic monitoring setup
- ❌ Single-server deployments

</details>

---

## Post-Installation Setup

### Verify Metrics Collection

1. **Check Collector Logs:**
   ```bash
   docker compose logs -f collector
   ```

   **Expected output:**
   ```
   INFO Starting XRPL Monitor v3.0
   INFO Connected to rippled WebSocket (ws://localhost:6006)
   INFO Subscribed to ledger stream
   INFO Subscribed to server stream
   INFO Subscribed to peer_status stream
   INFO Subscribed to validations stream
   INFO Subscribed to consensus stream
   INFO Metrics written to VictoriaMetrics: 43 metrics
   ```

2. **Verify Dashboard Data:**
   - Open Grafana: `http://localhost:3000`
   - Navigate to "XRPL Validator Main" dashboard
   - Check panels show data (may take 30-60 seconds for first metrics)

3. **Fresh rippled Installation - Expected Data Delays:**

   ⏳ **If you just installed rippled on this server**, some dashboard panels will show "No data" initially. This is normal and expected.

   **Why the delay?**

   rippled must build a local history of validated ledgers before certain metrics become available. The XRP Ledger network is at ledger ~92 million, and your new rippled instance starts from ledger 0.

   rippled downloads and validates ledgers in three phases:
   - **Phase 1: Initial sync** (1-3 hours) - Downloads recent ledger history
   - **Phase 2: Building complete ledgers** (2-6 hours) - Validates and builds local ledger database
   - **Phase 3: Fully synced** - All metrics available

   **Panels that require rippled sync (will show "No data" initially):**
   - **Ledgers Per Minute** - Requires: `complete_ledgers` to be populated
   - **Ledger Age** - Requires: `complete_ledgers` to be populated
   - **Transaction Rate** - Requires: Active ledger processing
   - **XRP Fees** - Requires: Transactions being processed
   - **Transaction Rate** (bottom panel) - Requires: Historical ledger data

   **Panels that work immediately (even on fresh rippled):**
   - **Server State** - Shows current state (proposing, tracking, etc.)
   - **Uptime** - Shows rippled uptime
   - **Validations Sent** - Tracks your validator's activity
   - **Agreements** - Validation agreement with network
   - **Peer Count** - Network connectivity
   - **CPU/RAM/Disk** - System resources
   - **All other server/network panels**

   **How to check sync progress:**
   ```bash
   # Check if rippled has complete ledgers yet
   curl -s -X POST http://localhost:5005 \
     -H 'Content-Type: application/json' \
     -d '{"method": "server_info"}' | \
     jq '.result.info.complete_ledgers'

   # Shows "empty" during initial sync
   # Shows "32570-32573" when synced (example range)
   ```

   **Typical sync times (varies by hardware and network):**
   - **Fast server (SSD, 10+ GB RAM, good network):** 1-3 hours
   - **Standard VPS (4 GB RAM, HDD):** 3-6 hours
   - **Low-resource system (2 GB RAM):** 6-12+ hours

   💡 **Tip:** Your validator can participate in consensus (proposing) even during initial sync. The monitoring dashboard will show validation metrics immediately, while ledger/transaction panels populate once sync completes.

4. **Test Alerts:**
   - Navigate to Alerting → Alert rules
   - Verify all 10 rules are provisioned
   - Check notification channels are configured

### 📊 Understanding Your Metrics

The XRPL Monitor collects 40+ metrics across 8 categories. To understand what each metric measures and how it's calculated, see:

**[XRPL Monitor Metrics Reference (METRICS.md)](METRICS.md)** - Complete documentation of:
- **Validation Metrics** - Agreement rate, missed validations, proposing status
- **Ledger Metrics** - Ledger sequence, close time, transaction counts
- **Server State Metrics** - Server state, uptime, build version
- **Performance Metrics** - Load factor, IO latency, job queue sizes
- **Network Metrics** - Peer counts, connectivity, message rates
- **Database Metrics** - NuDB size, cache statistics
- **Consensus Metrics** - Proposal tracking, phase timing
- **System Metrics** - CPU, memory, disk usage

**Quick reference:**
- Real-time metrics update every 1-5 seconds (WebSocket streams)
- Polled metrics update every 30-300 seconds (HTTP API)
- Historical data retained for 30 days (configurable in docker-compose.yml)

### Change Default Password

**Important:** Change the default Grafana admin password immediately:

1. Log in with `admin`/`admin`
2. Grafana will prompt: "Change Password"
3. Enter new password (minimum 8 characters)
4. Click "Save"

### Security Considerations

**Important security steps for production deployments:**

1. **Change Grafana Password Immediately**
   - Default credentials (`admin`/`admin`) are well-known
   - Use strong password (minimum 12 characters, mixed case, numbers, symbols)
   - Change on first login or via Grafana UI

2. **Restrict Network Access**
   - Port 3000 (Grafana) should not be exposed to public internet
   - Use firewall rules or security groups to limit access
   - Consider VPN or SSH tunnel for remote access

3. **Use HTTPS in Production**
   - Set up reverse proxy (Nginx, Caddy, Traefik) with TLS
   - Obtain SSL certificate (Let's Encrypt recommended)
   - Redirect all HTTP traffic to HTTPS

4. **Secure SMTP Credentials**
   - Never commit SMTP passwords to version control
   - Use environment variables or Docker secrets
   - For Gmail, use App Passwords, not account password
   - Rotate credentials periodically

5. **Review Alert Thresholds**
   - Adjust based on your validator's normal operating parameters
   - Test alerts in staging environment first
   - Set appropriate notification schedules to avoid alert fatigue

6. **Monitor Access Logs**
   - Regularly check Grafana access logs for suspicious activity
   - Enable Grafana audit logging for compliance

**See Also:** [Production Deployment Plan](.project/PRODUCTION-DEPLOYMENT-PLAN.md) for Cloudflare Zero Trust setup and additional security measures.

### Configure Additional Alerts (Optional)

1. Navigate to Alerting → Notification channels
2. Add Discord, Slack, Teams, or other channels
3. Assign channels to alert rules
4. Test notification delivery

### Performance Tuning (Recommended)

The default installation is optimized for systems with 4+ GB RAM and provides excellent performance out-of-the-box. However, you can further tune the stack for your specific hardware and workload.

#### Quick Performance Overview

**Default Configuration (Optimized):**
- **VictoriaMetrics:** 512 MB memory budget, 98.6% cache hit rate
- **Grafana:** 2 CPU cores, 1 GB RAM
- **Total Stack:** ~22% CPU, ~654 MB RAM
- **Disk Growth:** ~43 MB per 30 days

**Proven Performance:**
- ✅ 98.6% cache hit rate (fast queries)
- ✅ 51% lower CPU vs baseline configuration
- ✅ 3.2% fewer disk reads
- ✅ Optimized for real-time monitoring

#### When to Tune

Consider tuning if you have:
- **Limited resources** - VPS with 2-4 GB RAM
- **High-performance needs** - Public dashboard, multiple viewers
- **Specific requirements** - Different retention periods, custom refresh rates

#### Common Tuning Scenarios

**Low-Resource Systems (2-4 GB RAM):**
```yaml
# Reduce VictoriaMetrics cache
victoria-metrics:
  command:
    - '--memory.allowedBytes=128MB'
    - '--retentionPeriod=7d'

# Reduce Grafana resources
grafana:
  cpus: "1.0"
  mem_limit: "512m"
```

**High-Performance Systems (16+ GB RAM):**
```yaml
# Increase VictoriaMetrics cache
victoria-metrics:
  command:
    - '--memory.allowedBytes=1GB'
    - '--retentionPeriod=90d'

# Increase Grafana resources
grafana:
  cpus: "4.0"
  mem_limit: "4g"
```

**Adjust Dashboard Refresh Rate:**
1. Open dashboard
2. Click time range picker (top right)
3. Set "Refresh" interval:
   - `1s` - Real-time (default, higher load)
   - `5s` - Balanced
   - `10s` - Conservative (lower load)
4. Save dashboard

#### Monitor Your Stack

Check resource usage at any time:

```bash
# View all container resources
docker stats --no-stream | grep xrpl-monitor

# Check VictoriaMetrics disk usage
docker exec xrpl-monitor-victoria du -sh /victoria-metrics-data

# View specific container logs
docker compose logs -f victoria-metrics
```

#### 📖 Complete Tuning Guide

For comprehensive tuning instructions, configuration templates, and advanced optimization techniques, see:

**[Performance Tuning Guide](TUNING.md)** - Complete coverage of:
- Resource limits tuning (CPU, memory strategies)
- VictoriaMetrics optimization (cache, retention, memory)
- Grafana performance tuning
- Disk I/O optimization
- Common scenarios and solutions
- Configuration templates for all system sizes
- Troubleshooting performance issues

---

## Dashboard Customization

Grafana provides extensive customization options for the XRPL Monitor dashboard.

### Change Theme

**Switch between dark and light themes:**
1. Navigate to Grafana (http://localhost:3000)
2. Click your profile icon → Preferences
3. Under "UI Theme" select:
   - **Dark** (default) - Better for low-light environments
   - **Light** - Better for bright environments
   - **System** - Match your OS theme

**See [Dashboard Themes Guide](DASHBOARD_THEMES.md)** for:
- Detailed theme customization
- Creating custom themes
- Panel-specific styling
- Color scheme modification

### Customize Time Ranges

**Quick time ranges available in the dashboard:**
- Last 5 minutes (default)
- Last 15 minutes
- Last 30 minutes
- Last 1 hour
- Last 6 hours
- Last 24 hours
- Last 7 days

**Add custom time ranges:**
See [Quick Time Ranges Guide](GRAFANA_QUICK_TIME_RANGES.md) for:
- Adding permanent quick links
- Creating custom relative ranges
- Setting up business hour views
- Configuring auto-refresh intervals

### Edit Dashboard Panels

After installation, you have full control to customize the dashboard:

1. **Edit any panel:**
   - Click panel title → Edit
   - Modify queries, visualization settings
   - Save changes (no restrictions)

2. **Add new panels:**
   - Click "Add panel" button
   - Query VictoriaMetrics datasource
   - See [Metrics Reference](#metrics-reference) for available metrics

3. **Rearrange layout:**
   - Drag panels to reposition
   - Resize panels by dragging corners
   - Create new rows to organize panels

**Note:** Dashboard changes are saved in Grafana's database. To share your customizations:
1. Export: Share → Export → Save to file
2. Replace: `config/grafana/provisioning/dashboards/xrpl-validator-main.json.template`
3. Commit to version control

---

## Alert Configuration

XRPL Monitor includes 12 pre-configured alert rules. Customize them for your validator's behavior.

### Alert Categories

**Included alerts:**
1. **Server State Changes** - Notifies when server state changes from FULL/PROPOSING
2. **Validation Issues** - Triggers when validation quorum drops
3. **Ledger Sync Problems** - Alerts on ledger age > 5 seconds
4. **Peer Connectivity** - Warns when peer count drops significantly
5. **Database Issues** - Monitors database write load
6. **Memory Issues** - Alerts on high memory usage
7. **CPU Issues** - Warns on sustained high CPU
8. **Disk Space** - Critical alert at 90% disk usage
9. **Consensus Problems** - Monitors consensus phase transitions
10. **Queue Buildup** - Alerts on growing queue sizes

### Customize Alert Thresholds

**Edit alert rules:**
1. Open `config/grafana/provisioning/alerting/alert-rules.yaml`
2. Modify thresholds based on your validator's normal behavior
3. Restart Grafana: `docker compose restart grafana`

**Example - Adjust peer count threshold:**
```yaml
- condition: A
  data:
    - refId: A
      queryType: ''
      relativeTimeRange:
        from: 600
        to: 0
      datasourceUid: victoriametrics
      model:
        expr: xrpl_peer_count < 10  # Change from 10 to your threshold
```

### Configure Email Notifications

**Setup email alerts during installation:**
- Installer prompts for SMTP configuration
- Or configure later in `config/grafana/provisioning/alerting/contact-points.yaml`

**For detailed alert configuration:**
See [Alert Rules Guide](GRAFANA_ALERT_RULES.md) for:
- Creating new alert rules
- Configuring notification channels (Slack, PagerDuty, etc.)
- Setting up alert escalation
- Testing alert delivery
- Silence/mute specific alerts

---

## Daily Operations

### View Logs

View logs for all services or specific containers:

```bash
# All services
docker compose logs -f

# Specific service
docker compose logs -f collector  # Collector only
docker compose logs -f grafana    # Grafana only
docker compose logs -f victoria-metrics  # VictoriaMetrics only

# Last 100 lines
docker compose logs --tail=100 collector
```

### Stop Services

Stop all services without removing containers:

```bash
docker compose stop
```

Services can be restarted later without losing data.

### Restart Services

Restart all services:

```bash
docker compose restart
```

Restart specific service:

```bash
docker compose restart grafana
docker compose restart collector
```

### Update Configuration

After modifying provisioning files or docker-compose.yml:

```bash
# If you changed provisioning files (alerts, datasources)
docker compose restart grafana

# If you changed docker-compose.yml, stop all services
docker compose down

# Restart all services with new configuration
docker compose up -d
```

**Note:** Dashboards are imported once during installation. After that, you have full control to edit and save dashboards directly in Grafana without restrictions.

---

## Backup and Restore

Protect your monitoring data and configuration with regular backups.

### What to Backup

**Critical data:**
1. **Grafana dashboards, users, settings** - Docker volume `grafana-data`
2. **VictoriaMetrics time-series data** - Docker volume `victoria-metrics-data`
3. **Configuration files** - `docker-compose.yml`, `.env`, `config/`

### Quick Backup

```bash
# Create backup directory
mkdir -p ~/xrpl-monitor-backups/$(date +%Y%m%d)

# Backup Grafana data
docker run --rm \
  -v xrpl-monitor-grafana-data:/data \
  -v ~/xrpl-monitor-backups/$(date +%Y%m%d):/backup \
  ubuntu tar czf /backup/grafana-data.tar.gz -C /data .

# Backup VictoriaMetrics data
docker run --rm \
  -v xrpl-monitor-victoria-metrics-data:/data \
  -v ~/xrpl-monitor-backups/$(date +%Y%m%d):/backup \
  ubuntu tar czf /backup/victoria-metrics-data.tar.gz -C /data .

# Backup configuration files
tar czf ~/xrpl-monitor-backups/$(date +%Y%m%d)/config.tar.gz \
  docker-compose.yml .env config/
```

### Automated Backups

**Set up daily automated backups:**
See [Backup & Restore Guide](BACKUP_RESTORE.md) for:
- Automated backup scripts
- Cron job configuration
- Retention policies
- Disaster recovery procedures
- Restoring from backups
- Migration to new servers

### Quick Restore

```bash
# Stop services
docker compose down

# Restore Grafana data
docker run --rm \
  -v xrpl-monitor-grafana-data:/data \
  -v ~/xrpl-monitor-backups/20250116:/backup \
  ubuntu tar xzf /backup/grafana-data.tar.gz -C /data

# Restore VictoriaMetrics data
docker run --rm \
  -v xrpl-monitor-victoria-metrics-data:/data \
  -v ~/xrpl-monitor-backups/20250116:/backup \
  ubuntu tar xzf /backup/victoria-metrics-data.tar.gz -C /data

# Restore configuration
tar xzf ~/xrpl-monitor-backups/20250116/config.tar.gz

# Restart services
docker compose up -d
```

---

## Upgrading

Keep your XRPL Monitor installation up-to-date with new features and bug fixes.

### Check Current Version

```bash
docker compose exec collector python -c "import sys; print(sys.version)"
docker compose exec grafana grafana-server -v
```

### Upgrade Process

**Standard upgrade procedure:**

1. **Backup first:** See [Backup and Restore](#backup-and-restore) above
2. **Pull latest code:**
   ```bash
   # Navigate to project directory
   cd xrpl-validator-dashboard-v3

   # Pull latest changes from GitHub
   git pull origin main
   ```
3. **Rebuild containers:**
   ```bash
   # Stop all services
   docker compose down

   # Rebuild container images
   docker compose build

   # Start services in background
   docker compose up -d
   ```
4. **Verify services:**
   ```bash
   # Check service status
   docker compose ps

   # Monitor collector logs
   docker compose logs -f collector
   ```

### Version-Specific Upgrades

**For detailed upgrade instructions:**
See [Upgrade Guide](UPGRADE_GUIDE.md) for:
- Version-specific migration steps
- Breaking changes between versions
- Database migration procedures
- Configuration file updates
- Rollback procedures

### Release Notes

Check [Release Notes](RELEASE_NOTES.md) and [Changelog](CHANGELOG.md) before upgrading to understand:
- New features
- Bug fixes
- Breaking changes
- Performance improvements

---

## Uninstalling

XRPL Monitor provides a comprehensive uninstall script that cleanly removes all components.

### Clean Uninstall (Recommended)

The uninstall script provides an interactive, safe removal process:

```bash
cd xrpl-validator-dashboard-v3
sudo ./uninstall.sh
```

**What the uninstaller does:**

1. **Confirmation Prompt** - Shows exactly what will be removed
2. **Stop Containers** - Gracefully stops all running services
3. **Remove Containers** - Deletes all 6 monitor containers
4. **Remove Volumes** - Deletes all data volumes (metrics, dashboards, config)
5. **Remove Network** - Deletes Docker network
6. **Clean Logs** - Removes installation log files
7. **Verification** - Confirms complete removal

**Example output:**

```
═══════════════════════════════════════════════════════════════
  XRPL Validator Dashboard v3.0 - Uninstall
═══════════════════════════════════════════════════════════════

⚠ This will remove the XRPL monitoring stack and all associated data.

What will be removed:
  • All Docker containers (collector, grafana, victoria-metrics, vmagent, node-exporter, uptime-exporter)
  • All Docker volumes (metrics data, grafana data, vmagent data)
  • Docker network (xrpl-monitor-network)
  • Installation log files

What will NOT be removed:
  • Docker and docker-compose-plugin
  • This project directory (/path/to/xrpl-validator-dashboard-v3)
  • rippled (not managed by this installer)

Are you sure you want to continue? (yes/no):
```

**What is NOT removed:**

- ✅ **Docker** and **docker-compose-plugin** (system dependencies, may be used by other projects)
- ✅ **Project directory** (allows reinstallation without re-cloning)
- ✅ **rippled installation** (not managed by this installer)

### Manual Uninstall

If the uninstall script is unavailable, you can manually remove components:

```bash
# Navigate to project directory
cd xrpl-validator-dashboard-v3

# Stop and remove containers, networks, and volumes
docker compose down -v

# Remove specific containers (if orphaned)
docker rm -f xrpl-monitor-collector xrpl-monitor-grafana \
  xrpl-monitor-victoria xrpl-monitor-vmagent \
  xrpl-monitor-node-exporter xrpl-monitor-uptime-exporter

# Remove data volumes
docker volume rm xrpl-monitor-victoria-data \
  xrpl-monitor-grafana-data \
  xrpl-monitor-vmagent-data

# Remove Docker network
docker network rm xrpl-monitor-network

# Remove installation logs
rm -f /tmp/xrpl-monitor-install-*.log
```

**Optional: Remove container images (to free disk space)**

```bash
# List xrpl-monitor images
docker images | grep xrpl-validator-dashboard-v3

# Remove the built image
docker rmi xrpl-validator-dashboard-v3

# Or remove all unused images
docker image prune -a
```

**Optional: Remove project directory**

```bash
# Completely remove project (cannot reinstall without re-cloning)
cd ..
rm -rf xrpl-validator-dashboard-v3
```

### Verification

After uninstalling, verify all components are removed:

```bash
# Check containers (should be empty)
docker ps -a | grep xrpl-monitor

# Check volumes (should be empty)
docker volume ls | grep xrpl-monitor

# Check networks (should be empty)
docker network ls | grep xrpl-monitor
```

**Expected output:** No results (all components successfully removed)

**If components remain:**

```bash
# Force remove any remaining containers
docker ps -a --format '{{.Names}}' | grep xrpl-monitor | xargs -r docker rm -f

# Force remove any remaining volumes
docker volume ls --format '{{.Name}}' | grep xrpl-monitor | xargs -r docker volume rm

# Force remove network (usually auto-removed with containers)
docker network rm xrpl-monitor-network 2>/dev/null || true
```

---

## Performance Tuning

Optimize XRPL Monitor for your system resources and workload.

### When to Tune

**Consider performance tuning if:**
- System has limited RAM (< 4GB)
- Running on small VPS instances
- High query load on dashboards
- Many concurrent Grafana users
- Extended metric retention (> 30 days)

### Quick Wins

**Immediate performance improvements:**

1. **Reduce VictoriaMetrics memory** (if RAM constrained):
   ```yaml
   # docker-compose.yml
   command:
     - '--memory.allowedBytes=256MB'  # Default: 512MB
   ```

2. **Limit dashboard refresh rate:**
   - Change auto-refresh from 1s to 5s or 10s
   - Reduces query load by 80-90%

3. **Reduce metric retention** (if disk constrained):
   ```yaml
   # docker-compose.yml
   command:
     - '--retentionPeriod=15d'  # Default: 30d
   ```

### System-Specific Tuning

**See [Performance Tuning Guide](TUNING.md) for:**
- Complete tuning parameters
- Memory optimization strategies
- Cache configuration for different workloads
- Disk I/O optimization
- CPU utilization tuning
- Query performance optimization
- Configuration templates for:
  - Small systems (2GB RAM, 2 CPU)
  - Medium systems (4GB RAM, 4 CPU)
  - Large systems (8GB+ RAM, 8+ CPU)

### Monitor Performance

**Track your system's performance:**
```bash
# Check resource usage
docker stats

# Monitor VictoriaMetrics cache hit rate
curl http://localhost:8428/metrics | grep vm_cache_requests

# Check Grafana query performance
# Settings → Data Sources → VictoriaMetrics → Query inspector
```

---

## Advanced Deployments

Customize XRPL Monitor for specialized deployment scenarios.

### Remote rippled Monitoring

**Monitor rippled running on a different machine:**

While XRPL Monitor is designed to run co-located with rippled, you can configure remote monitoring with limitations:

**Limitations:**
- No database size metrics (requires filesystem access)
- Must expose rippled admin APIs (security risk)
- Higher latency on metrics collection

**See [Advanced Docker Deployment](DOCKER_ADVANCED_DEPLOYMENT.md)** for:
- Remote monitoring configuration
- Custom Docker networks
- Bridge mode vs host mode
- Port mapping strategies
- Security considerations

### Public Dashboard Access

**Expose dashboard securely to the internet:**

**Option 1: Cloudflare Tunnel** (Recommended)
- Zero exposed ports
- Free TLS certificates
- DDoS protection
- See [Cloudflare Guide](CLOUDFLARE-GUIDE-XRPL-MONITOR.md)

**Option 2: Reverse Proxy**
- Nginx/Caddy with Let's Encrypt
- Authentication layer
- Rate limiting

### High Availability Setup

**Run multiple monitoring instances:**
- Load balance across validators
- Centralized VictoriaMetrics
- Federated Grafana dashboards

### Custom Integrations

**Integrate with existing monitoring:**
- Export metrics to Prometheus
- Forward to Datadog/New Relic
- Custom webhook alerts

---

## Security Hardening

Secure your XRPL Monitor installation for production use.

### Network Security

**Restrict access to monitoring ports:**

1. **Firewall rules** (recommended):
   ```bash
   # Allow only localhost access
   sudo ufw deny 3000  # Grafana
   sudo ufw deny 8428  # VictoriaMetrics
   sudo ufw deny 9100  # Node Exporter
   sudo ufw deny 9101  # Uptime Exporter
   sudo ufw deny 9102  # State Exporter
   ```

2. **Use Cloudflare Tunnel** for public access (see above)

3. **VPN access** for remote administration

### Grafana Security

**Harden Grafana configuration:**

1. **Change default admin password** (required)
2. **Enable HTTPS:**
   - Use reverse proxy (Nginx/Caddy)
   - Or Cloudflare Tunnel
3. **Configure authentication:**
   - OAuth (GitHub, Google, Azure AD)
   - LDAP integration
   - SAML
4. **Limit user permissions:**
   - Viewer role for read-only access
   - Editor role for dashboard modifications
   - Admin role for system configuration

### rippled Security

**Ensure rippled admin API is secured:**

```ini
# rippled.cfg
[port_ws_admin_local]
port = 6006
ip = 127.0.0.1        # Localhost only
admin = 127.0.0.1     # Admin restricted to localhost
protocol = ws
```

**Never expose admin APIs to the internet!**

### Docker Security

**Run containers with minimal privileges:**

1. **Use non-root user** (already configured)
2. **Limit container capabilities**
3. **Read-only filesystems** where possible
4. **Regular security updates:**
   ```bash
   docker compose pull
   docker compose up -d
   ```

### Secrets Management

**Protect sensitive configuration:**

1. **Use environment variables** (not hardcoded)
2. **Restrict .env file permissions:**
   ```bash
   chmod 600 .env
   ```
3. **Use Docker secrets** for production:
   ```bash
   docker secret create grafana_admin_password password.txt
   ```

### Audit Logging

**Enable Grafana audit logs:**
```ini
# config/grafana/grafana.ini
[log]
mode = console file
level = info

[auditing]
enabled = true
```

---

## FAQ

Common questions about XRPL Monitor installation and operation.

### Installation Questions

**Q: Can I install on macOS or Windows?**
A: The automated installer requires Ubuntu 20.04+. For macOS/Windows, manually configure Docker Compose. Docker Desktop is supported but manual setup required.

**Q: Do I need to install Docker first?**
A: Yes, Docker 23.0+ is required. See [Docker Installation Guide](DOCKER_INSTALL.md). The installer will auto-install Docker Compose on Ubuntu if missing.

**Q: Can I monitor multiple validators?**
A: The current version monitors one validator per installation. For multiple validators, run separate instances with different ports.

**Q: How long does installation take?**
A: < 5 minutes automated. Most time is downloading Docker images (depends on internet speed).

### Configuration Questions

**Q: How do I change Grafana port?**
A: Run the installer again or edit `docker-compose.yml` environment variable:
```yaml
environment:
  - GF_SERVER_HTTP_PORT=3001  # Change to your desired port
```
Then: `docker compose down && docker compose up -d`

**Q: Can I use existing Grafana/VictoriaMetrics?**
A: Yes, but requires manual configuration. See [Advanced Docker Deployment](DOCKER_ADVANCED_DEPLOYMENT.md).

**Q: How do I configure email alerts?**
A: Run installer and provide SMTP details when prompted, or manually edit `config/grafana/provisioning/alerting/contact-points.yaml` and restart Grafana.

### Operation Questions

**Q: How much disk space do metrics use?**
A: ~325MB for 30 days of data. Scales linearly with retention period (90 days: ~974MB, 1 year: ~3.9GB).

**Q: How much RAM does the stack use?**
A: ~729MB total (VictoriaMetrics ~400MB, Collector ~200MB, Grafana ~130MB).

**Q: Can I run this on a Raspberry Pi?**
A: Technically yes (ARM64 support), but not recommended due to RAM constraints. Minimum 2GB RAM required.

**Q: How do I backup my dashboards?**
A: See [Backup and Restore](#backup-and-restore) section above.

### Troubleshooting Questions

**Q: Metrics not showing in dashboard?**
A:
1. Check collector logs: `docker compose logs -f collector`
2. Verify rippled WebSocket: `curl -s http://localhost:6006`
3. Check .env configuration for correct URLs

**Q: Dashboard shows "No Data"?**
A:
1. Wait 30 seconds for initial data collection
2. Check VictoriaMetrics: `curl http://localhost:8428/api/v1/label/__name__/values`
3. Verify time range in dashboard (not in future)

**Q: High CPU usage?**
A: See [Performance Tuning](#performance-tuning) to optimize VictoriaMetrics cache and reduce query load.

### For More Help

**Complete FAQ:** See [FAQ.md](FAQ.md) for:
- 50+ questions and answers
- Installation & Setup deep-dives
- Metrics accuracy questions
- Architecture explanations
- Performance optimization tips
- Advanced troubleshooting

---

## Troubleshooting

### Installation Fails: Docker Not Found

**Error:**
```
Error: Docker is not installed
```

**Solution:**
1. Install Docker: See [DOCKER_INSTALL.md](DOCKER_INSTALL.md)
2. Verify installation: `docker --version`
3. Re-run installer: `sudo ./install.sh`

### Port Already in Use

**Error:**
```
Error: Port 3000 is already in use
```

**Solution:**
The installer auto-detects this and suggests alternatives. Follow the prompts:
```
Grafana port [3001]:
```

**Manual override:**
```bash
# Edit docker-compose.yml after installation
nano docker-compose.yml

# Change Grafana ports section:
ports:
  - "3001:3000"  # Change 3001 to your preferred port

# Restart services
docker compose down
docker compose up -d
```

### Collector Can't Connect to rippled

**Error in logs:**
```
ERROR Failed to connect to rippled WebSocket
```

**Solution 1: Check rippled is running**
```bash
rippled server_info
```

**Solution 2: Verify admin API is enabled**
```bash
# Check rippled.cfg has:
[port_ws_admin_local]
port = 6006
ip = 127.0.0.1
admin = 127.0.0.1
protocol = ws

# Restart rippled after changes
sudo systemctl restart rippled
```

**Solution 3: Check Docker network access**
```bash
# Test WebSocket access from container (Linux uses gateway IP)
docker exec -it xrpl-monitor-collector bash

# On Linux, use Docker bridge gateway IP (most common)
curl -v http://172.17.0.1:6006

# Or use your host's actual IP address
# Find it with: ip addr show | grep "inet " | grep -v 127.0.0.1
curl -v http://YOUR_HOST_IP:6006
```

**Note:** `host.docker.internal` only works on Docker Desktop (macOS/Windows). On Linux, use `172.17.0.1` (Docker bridge gateway) or your host's actual IP address.

### Dashboard Shows No Data

**Symptoms:** Panels show "No data" or empty graphs

**Diagnosis:**
```bash
# Check collector is writing metrics
docker compose logs collector | grep "Metrics written"

# Check VictoriaMetrics is storing data
curl http://localhost:8428/api/v1/labels
```

**Solution 1: Wait 60 seconds**
- First metrics may take 30-60 seconds to appear

**Solution 2: Restart collector**
```bash
docker compose restart collector
```

**Solution 3: Check datasource configuration**
1. Grafana → Configuration → Data sources
2. Click "VictoriaMetrics"
3. Verify URL: `http://victoria-metrics:8428`
4. Click "Save & test"

### Permission Denied: /var/lib/rippled

**Error:**
```
ERROR Permission denied accessing /var/lib/rippled
```

**Solution:**
```bash
# Grant read access to rippled data directory
sudo chmod -R o+rx /var/lib/rippled

# Restart collector
docker compose restart collector
```

### Services Won't Start After Reboot

**Symptoms:** Dashboard inaccessible after server restart

**Solution:**
```bash
# Check service status
docker compose ps

# Restart all services
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
docker compose up -d
```

**Auto-start on boot:**
```bash
# Enable Docker service
sudo systemctl enable docker

# Services should auto-restart (configured in docker-compose.yml)
```

---

## Upgrade Instructions

### Upgrading XRPL Monitor

To upgrade to a newer version of XRPL Monitor:

```bash
# Navigate to project directory
cd xrpl-validator-dashboard-v3

# Pull latest changes from GitHub
git pull origin main

# Stop all services
docker compose down

# Rebuild collector with no cache
docker compose build --no-cache collector

# Start all services
docker compose up -d
```

### Upgrading System Components

To upgrade Grafana, VictoriaMetrics, or other components, see [UPGRADE_GUIDE.md](UPGRADE_GUIDE.md) for detailed instructions.

---

## Next Steps

After completing the installation, follow this recommended workflow:

### Immediate Actions (First 24 Hours)

1. **Monitor Dashboard for Baseline**
   - Watch dashboard for 24-48 hours to establish normal operating parameters
   - Note typical values for load factor, IO latency, peer counts
   - This baseline helps with alert threshold tuning

2. **Test Alert Delivery**
   - Verify email notifications are working (if configured)
   - Check Contact Points in Grafana → Alerting
   - Use "Test" button to send test notifications

3. **Review Default Thresholds**
   - Check alert rules in Grafana → Alerting → Alert rules
   - Adjust thresholds based on your validator's baseline
   - Example: If your load factor typically runs at 5000, don't alert at 10000

### Configuration Enhancements (Week 1)

4. **Set Up Additional Notification Channels**
   - Add Discord, Slack, Teams, or PagerDuty webhooks
   - Configure notification policies for different severity levels
   - Test each channel to ensure alerts are received

5. **Configure SMTP for Email Delivery**
   - Edit `docker-compose.yml` with SMTP settings
   - For Gmail, use [App Password](https://support.google.com/accounts/answer/185833)
   - Test email delivery from Grafana

6. **Customize Alert Thresholds**
   - Edit `config/grafana/provisioning/alerting/alert-rules.yaml`
   - Adjust based on your validator's observed behavior
   - Restart Grafana to apply changes: `docker compose restart grafana`

### Long-Term Improvements (Ongoing)

7. **Explore All Dashboard Panels**
   - Navigate through all 60+ panels across 8 categories
   - Understand what each metric measures
   - See [METRICS.md](METRICS.md) for complete metrics reference

8. **Enable Kiosk Mode** (Optional)
   - Display dashboard on TV or monitoring screen
   - See [FAQ: Kiosk Mode](FAQ.md#how-do-i-display-the-dashboard-in-full-screen-kiosk-mode)

9. **Customize Dashboards** (Optional)
   - Add custom panels for specific metrics
   - Modify existing panels to fit your needs
   - Create additional dashboards for different views

10. **Performance Tuning** (If Needed)
    - See [Performance Tuning Guide](TUNING.md) for optimization
    - Adjust VictoriaMetrics cache based on available RAM
    - Fine-tune Grafana refresh rates for your usage pattern

11. **🔧 Advanced: Backup & Restore Strategy**

<details>
<summary><strong>Protect your configuration and metrics</strong></summary>

Set up regular backups to prevent data loss and enable disaster recovery.

**What to backup:**
- Grafana dashboards, users, and settings
- VictoriaMetrics time-series data
- Configuration files (docker-compose.yml, .env, provisioning files)

**Quick backup command:**
```bash
./scripts/backup-grafana.sh
```

**See [Backup & Restore Guide](BACKUP_RESTORE.md)** for:
- Automated backup scripts
- Restoration procedures
- Migration to new servers
- Disaster recovery planning

**Recommended schedule:**
- Daily: Configuration files (small, critical)
- Weekly: Full metrics backup
- Before upgrades: Complete snapshot

</details>

12. **🔧 Advanced: Public Dashboard Deployment**

<details>
<summary><strong>Share your validator metrics securely</strong></summary>

Make your dashboard publicly accessible without exposing your server to the internet.

**Cloudflare Zero Trust Setup:**
- No open ports required
- TLS encryption automatic
- Custom domain support
- Access controls and authentication

**Quick overview:**
1. Create Cloudflare tunnel
2. Point to local Grafana (localhost:3000)
3. Configure public hostname
4. Enable viewer authentication (optional)

**See [Cloudflare Deployment Guide](CLOUDFLARE-GUIDE-XRPL-MONITOR.md)** for:
- Step-by-step Cloudflare Tunnel setup
- DNS configuration
- Security best practices
- Custom domain configuration
- Troubleshooting common issues

**Benefits:**
- ✅ Zero exposed ports (secure by default)
- ✅ Free TLS certificates
- ✅ DDoS protection included
- ✅ Global CDN performance
- ✅ No VPS firewall changes needed

**Example public dashboards:**
- https://xrpl-monitor.example.com
- https://validator.yourdomain.com

</details>

13. **Consider Production Deployment**
    - Review [Production Deployment Plan](.project/PRODUCTION-DEPLOYMENT-PLAN.md)
    - Implement monitoring best practices
    - Set up alerting escalation policies

---

## Getting Help

If you encounter issues not covered in this guide:

1. **Check FAQ:** [Frequently Asked Questions (FAQ.md)](FAQ.md)
   - Installation & Setup questions
   - Metrics & Accuracy questions
   - Architecture & Technology deep-dives
   - Troubleshooting common issues
   - Performance optimization tips

2. **Review Logs:** `docker compose logs -f`
   - Check specific service: `docker compose logs -f collector`
   - See Management section above for log commands

3. **Specialized Guides:**
   - [Performance Tuning (TUNING.md)](TUNING.md) - Optimize your installation
   - [Backup & Restore (BACKUP_RESTORE.md)](BACKUP_RESTORE.md) - Data protection
   - [Cloudflare Deployment (CLOUDFLARE-GUIDE-XRPL-MONITOR.md)](CLOUDFLARE-GUIDE-XRPL-MONITOR.md) - Public access
   - [Docker Advanced Deployment (DOCKER_ADVANCED_DEPLOYMENT.md)](DOCKER_ADVANCED_DEPLOYMENT.md) - Custom setups
   - [Metrics Reference (METRICS.md)](METRICS.md) - Complete metrics documentation

4. **Community Support:**
   - **GitHub Issues:** [Report a bug or request a feature](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues)
   - **XRPL Discord:** `#validators` channel
   - **GitHub Discussions:** [Ask questions](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/discussions)

---

## Additional Documentation

This section provides quick access to all user-facing documentation organized by topic.

### Installation & Setup
- **[Docker Installation Guide](DOCKER_INSTALL.md)** - Step-by-step Docker installation for Ubuntu
- **[rippled Configuration](RIPPLED-CONFIG.md)** - Configure rippled for monitoring (WebSocket, HTTP RPC APIs)
- **[Advanced Docker Deployment](DOCKER_ADVANCED_DEPLOYMENT.md)** - Custom network configurations, remote setups

### Configuration & Customization
- **[Alert Configuration](GRAFANA_ALERT_RULES.md)** - Customize alert thresholds, create new alert rules
- **[Dashboard Themes](DASHBOARD_THEMES.md)** - Change dashboard appearance (dark/light themes)
- **[Quick Time Ranges](GRAFANA_QUICK_TIME_RANGES.md)** - Configure custom dashboard time ranges

### Operations & Maintenance
- **[Backup & Restore](BACKUP_RESTORE.md)** - Protect your data, disaster recovery procedures
- **[Performance Tuning](TUNING.md)** - Optimize VictoriaMetrics, Grafana performance settings
- **[Upgrade Guide](UPGRADE_GUIDE.md)** - How to upgrade between versions safely

### Monitoring & Metrics
- **[Metrics Reference](METRICS.md)** - Complete documentation of all 40+ metrics
- **[Performance Report](PERFORMANCE_REPORT.md)** - VictoriaMetrics optimization analysis and benchmarks

### Advanced Topics
- **[Cloudflare Deployment](CLOUDFLARE-GUIDE-XRPL-MONITOR.md)** - Public dashboard access with Cloudflare Tunnel
- **[V2 vs V3 Comparison](V2_VS_V3_COMPARISON.md)** - Migration guide for v2.0 users

### Project Information
- **[Changelog](CHANGELOG.md)** - Version history and changes
- **[Release Notes](RELEASE_NOTES.md)** - Latest release information
- **[Contributing](CONTRIBUTING.md)** - How to contribute to the project
- **[FAQ](FAQ.md)** - Frequently asked questions

---

## System Architecture

For users interested in understanding how XRPL Monitor works under the hood:

### Architecture Documentation
- **[Architecture Overview](ARCHITECTURE.md)** - High-level system design and component interaction
- **[Monitor Architecture](architecture/MONITOR_ARCHITECTURE.md)** - Detailed collector implementation
- **[Project Structure](PROJECT_STRUCTURE.md)** - Code organization and file layout

### Technical Reference
- **[VictoriaMetrics Schema](VICTORIAMETRICS_SCHEMA.md)** - Complete metric schema with 100% v2.0 parity
- **[Victoria Client Usage](VICTORIA_CLIENT_USAGE.md)** - VictoriaMetrics Python client documentation

**Architecture Summary:**
```
rippled (WebSocket) → Collector (Python) → VictoriaMetrics → Grafana
                                              ↓
                                       Node Exporter → vmagent
```

- **Collector:** Connects to rippled WebSocket, processes subscriptions, exports metrics
- **VictoriaMetrics:** High-performance time-series database (optimized for 729MB RAM)
- **Grafana:** Visualization and alerting platform
- **vmagent:** Scrapes node-exporter for host metrics
- **Node Exporter:** System metrics (CPU, RAM, disk, network)

---

## Metrics Reference

XRPL Monitor tracks 40+ metrics organized into 8 categories:

### Metric Categories
1. **Server State** - `server_state`, `build_version`, `uptime`, `load_factor`
2. **Ledger** - `validated_ledger`, `complete_ledgers`, `ledger_age`
3. **Validation** - `validation_quorum`, `validation_pubkey_node`, `trusted_validators`
4. **Consensus** - `consensus_proposals`, `consensus_phase`, `consensus_validating`
5. **Peers** - `peer_count`, `peer_messages_in/out`, `peer_disconnects`
6. **Queues** - `queue_size`, `queue_workers`, `write_load`
7. **Database** - `db_size_bytes`, `shard_status`, `cache_hit_rate`
8. **System** - `cpu_percent`, `memory_rss_bytes`, `disk_io_bytes`

**See [METRICS.md](METRICS.md) for:**
- Complete metric definitions
- PromQL query examples
- Alert threshold recommendations
- Historical data retention

---

**Installation complete!** Your XRPL validator is now monitored in real-time with WebSocket streams, comprehensive metrics, and automated alerting. 🎉
