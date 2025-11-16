# XRPL Monitor - Complete Installation Guide

**Version:** 3.0
**Last Updated:** 2025-11-12

This guide provides a comprehensive walkthrough of the XRPL Monitor installation process, including prerequisites, step-by-step instructions, and troubleshooting.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Pre-Installation Checklist](#pre-installation-checklist)
   - [Docker Installation](#need-to-install-docker-see-docker-installation-guide)
3. [Installation Steps](#installation-steps)
4. [Installation Flow Diagram](#installation-flow-diagram)
5. [What the Installer Does](#what-the-installer-does)
   - [Directory Structure](#directory-structure)
6. [Advanced Deployment Scenarios](#advanced-deployment-scenarios)
7. [Post-Installation](#post-installation)
   - [Verify Metrics Collection](#verify-metrics-collection)
   - [Understanding Your Metrics](#-understanding-your-metrics)
   - [Change Default Password](#change-default-password)
   - [Security Considerations](#security-considerations)
   - [Configure Additional Alerts](#configure-additional-alerts-optional)
   - [Performance Tuning](#performance-tuning-recommended)
8. [Management](#management)
   - [View Logs](#view-logs)
   - [Stop Services](#stop-services)
   - [Restart Services](#restart-services)
   - [Update Configuration](#update-configuration)
8. [Uninstalling](#uninstalling)
   - [Clean Uninstall (Recommended)](#clean-uninstall-recommended)
   - [Manual Uninstall](#manual-uninstall)
   - [Verification](#verification)
9. [Troubleshooting](#troubleshooting)
10. [Upgrade Instructions](#upgrade-instructions)
11. [Next Steps](#next-steps)

---

## Prerequisites

### System Requirements

| Requirement | Specification |
|-------------|---------------|
| **Operating System** | Ubuntu 20.04 LTS or later (required for auto-installation) |
| **Docker** | Version 23.0+ (tested with 28.3.3) |
| **Docker Compose** | Version 2.0+ (auto-installed on Ubuntu if missing) |
| **rippled** | Running locally on same machine |
| **Admin Access** | rippled WebSocket admin API on port 6006 |
| **Disk Space** | ~500 MB for container images, ~70 MB for 30-day metrics |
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

## Pre-Installation Checklist

Before running the installer, verify:

- [ ] **Docker is installed** - Check with `docker --version`
- [ ] **rippled is running** - Check with `rippled server_info`
- [ ] **Admin API is enabled** - Check WebSocket on port 6006
- [ ] **Same-host requirement** - XRPL Monitor must run on same machine as rippled
- [ ] **Port availability** - Ports 3000 (Grafana), 8428 (VictoriaMetrics), 9103 (Node Exporter)
- [ ] **Sudo access** - Installation requires sudo for Docker operations

**Need to install Docker?** See [Docker Installation Guide](DOCKER_INSTALL.md).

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
3. Checks for port conflicts on 3000, 8428, 9103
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
    Note over Monitor: 10 alert rules auto-provisioned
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
- **VictoriaMetrics** (v1.129.0) - Time-series database
- **vmagent** (v1.129.0) - Metrics collection agent
- **Node Exporter** (v1.8.2) - System metrics exporter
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
  - 9103 (Node Exporter)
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
| `victoriametrics/victoria-metrics` | v1.129.0 | ~18 MB | Time-series database |
| `victoriametrics/vmagent` | v1.129.0 | ~17 MB | Metrics agent |
| `prom/node-exporter` | v1.8.2 | ~10 MB | System metrics |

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

Auto-configures 10 alert rules across 3 priority levels:

| Priority | Rules | Example |
|----------|-------|---------|
| **P0 (Critical)** | 3 | Validator offline, full unsync, amendment blocked |
| **P1 (Performance)** | 4 | High load factor, peer issues, job queue |
| **P2 (Network)** | 3 | Consensus warnings, proposal delays |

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
- Node Exporter metrics: `http://localhost:9103/metrics`

### Directory Structure

After installation, your project directory will have the following structure:

```
xrpl-validator-dashboard-v3/
├── install.sh                          # Automated installation script
├── docker-compose.yml                  # Service definitions
├── .env                                # Configuration (create from .env.example)
├── config/
│   ├── grafana/
│   │   └── provisioning/
│   │       ├── datasources/            # VictoriaMetrics datasource
│   │       ├── dashboards/             # Dashboard YAML config and JSON files
│   │       └── alerting/               # Alert rules and contact points
│   └── vmagent/                        # Metrics scraping config
├── src/                                # Collector application
│   ├── monitor/                        # Main monitoring code
│   ├── exporters/                      # Custom exporters
│   └── requirements.txt                # Python dependencies
├── logs/                               # Application logs (auto-created)
└── docs/                               # Documentation
```

**Key Directories:**

- **config/grafana/provisioning/** - Grafana auto-configuration (datasources, alerts) and dashboard template
- **src/monitor/** - Python collector that connects to rippled WebSocket
- **logs/** - Application logs (auto-created on first run)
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

## Post-Installation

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

## Management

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

# If you changed docker-compose.yml
docker compose down
docker compose up -d
```

**Note:** Dashboards are imported once during installation. After that, you have full control to edit and save dashboards directly in Grafana without restrictions.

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
cd xrpl-validator-dashboard-v3

# Stop and remove containers, networks, and volumes
docker compose down -v

# Remove specific containers (if orphaned)
docker rm -f xrpl-monitor-collector xrpl-monitor-grafana \
  xrpl-monitor-victoria xrpl-monitor-vmagent \
  xrpl-monitor-node-exporter xrpl-monitor-uptime-exporter

# Remove volumes
docker volume rm xrpl-monitor-victoria-data \
  xrpl-monitor-grafana-data \
  xrpl-monitor-vmagent-data

# Remove network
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
cd xrpl-validator-dashboard-v3

# Pull latest changes
git pull origin main

# Rebuild and restart
docker compose down
docker compose build --no-cache collector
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

**Installation complete!** Your XRPL validator is now monitored in real-time with WebSocket streams, comprehensive metrics, and automated alerting. 🎉
