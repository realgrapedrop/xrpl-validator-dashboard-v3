# XRPL Monitor - Installation & Operations Guide

Complete guide to install, operate, and maintain the XRPL Validator Dashboard monitoring system.

---

## Table of Contents

- [Quick Start](#quick-start)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Post-Installation](#post-installation)
- [Using manage.sh](#using-managesh)
- [Daily Operations](#daily-operations)
- [Updating XRPL Monitor](#updating-xrpl-monitor)
- [Upgrading Components](#upgrading-components)
- [Customizing Ports](#customizing-ports)
- [Uninstalling](#uninstalling)
- [Migrating from v2.0](#migrating-from-v20)
- [Troubleshooting](#troubleshooting)
- [Rollback](#rollback)
- [Getting Help](#getting-help)

---

## Quick Start

For experienced users with Docker already installed:

```bash
git clone https://github.com/realgrapedrop/xrpl-validator-dashboard-v3.git
cd xrpl-validator-dashboard-v3
sudo ./install.sh
```

Access dashboard at `http://localhost:3000` (admin/admin).

---

## Prerequisites

### System Requirements

| Requirement | Specification |
|-------------|---------------|
| **Operating System** | Ubuntu 20.04 LTS or later |
| **Docker** | Version 23.0+ |
| **Docker Compose** | Version 2.0+ (auto-installed on Ubuntu) |
| **rippled** | Running on same machine |
| **Disk Space** | ~500 MB for images, ~290 MB for 30-day metrics |
| **Memory** | ~729 MB RAM total |

### rippled Requirements

XRPL Monitor requires rippled with admin API access:

```ini
# Example rippled.cfg
[port_ws_admin_local]
port = 6006
ip = 127.0.0.1
admin = 127.0.0.1
protocol = ws
```

See [rippled Configuration Guide](RIPPLED-CONFIG.md) for details.

### Installing Docker

<details>
<summary><strong>Click to expand Docker installation instructions</strong></summary>

#### Quick Docker Installation (Ubuntu)

```bash
# Remove old packages
for pkg in docker.io docker-doc docker-compose podman-docker containerd runc; do
    sudo apt-get remove $pkg 2>/dev/null
done

# Set up repository
sudo apt-get update
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$UBUNTU_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Verify installation
docker --version
sudo docker run hello-world

# Allow running without sudo (optional, requires logout/login)
sudo usermod -aG docker $USER
```

</details>

### Pre-Installation Checklist

- [ ] Docker installed: `docker --version`
- [ ] rippled running: `rippled server_info` or `curl http://localhost:5005`
- [ ] Admin API enabled on port 6006
- [ ] Ports available: 3000, 8428, 9100-9102

---

## Installation

### Step 1: Clone Repository

```bash
git clone https://github.com/realgrapedrop/xrpl-validator-dashboard-v3.git
cd xrpl-validator-dashboard-v3
```

### Step 2: Run Installer

```bash
sudo ./install.sh
```

The installer will:
1. Check for Docker (fails if not present)
2. Install Docker Compose if missing (Ubuntu only)
3. Detect port conflicts and suggest alternatives
4. Auto-detect rippled endpoints
5. Pull container images
6. Start all services
7. Provision Grafana datasource, dashboard, and 14 alert rules

**Installation time:** < 5 minutes

### Step 3: Verify Installation

```bash
docker ps --format "table {{.Names}}\t{{.Status}}" | grep xrpl-monitor
```

Expected output shows 6-8 containers with "Up" status.

### Step 4: Access Dashboard

Open your browser to: `http://localhost:3000`

**Default credentials:**
- Username: `admin`
- Password: `admin`

Change the password on first login.

---

## Post-Installation

### Verify Metrics Collection

```bash
docker compose logs -f collector
```

Look for:
```
INFO Connected to rippled WebSocket
INFO Subscribed to ledger stream
INFO Metrics written to VictoriaMetrics
```

### Fresh rippled Installation

If you just installed rippled, some panels show "No data" initially. This is normal.

**Panels that work immediately:**
- Server State, Uptime, Validations Sent, Peer Count, CPU/RAM/Disk

**Panels requiring sync (1-6 hours):**
- Ledgers Per Minute, Ledger Age, Transaction Rate

### Configure Email Alerts (Optional)

Edit `.env` to enable SMTP:

```bash
GF_SMTP_ENABLED=true
GF_SMTP_HOST=smtp.gmail.com:587
GF_SMTP_USER=your-email@gmail.com
GF_SMTP_PASSWORD="your-app-password"    # Quote if contains spaces!
GF_SMTP_FROM_ADDRESS=your-email@gmail.com
```

Then restart: `docker compose restart grafana`

For webhook alerts (Discord, Slack, etc.), see [ALERTS.md](ALERTS.md).

### Security Checklist

1. **Change Grafana password** immediately
2. **Restrict port access** - Don't expose 3000 to public internet
3. **Use HTTPS** for remote access (reverse proxy or Cloudflare Tunnel)
4. **Secure SMTP credentials** - Use app passwords, not account passwords

---

## Using manage.sh

The `manage.sh` script is the primary tool for managing XRPL Monitor after installation. It provides both an interactive menu and command-line options for common operations.

### Running manage.sh

```bash
# Interactive menu (recommended)
./manage.sh

# Command-line mode
./manage.sh [command] [service]
./manage.sh --help
```

### Menu Options

| Option | Name | Description |
|--------|------|-------------|
| 1 | [Start the stack](#1-start-the-stack) | Start all monitoring services |
| 2 | [Stop the stack](#2-stop-the-stack) | Stop all monitoring services |
| 3 | [Restart the stack](#3-restart-the-stack) | Restart all monitoring services |
| 4 | [Manage a single service](#4-manage-a-single-service) | Start/stop/restart individual services |
| 5 | [View logs (all services)](#5-view-logs-all-services) | Follow logs from all containers |
| 6 | [View logs (specific service)](#6-view-logs-specific-service) | Follow logs from one service |
| 7 | [Check service status](#7-check-service-status) | Display status of all services |
| 8 | [Rebuild service](#8-rebuild-service) | Rebuild and restart a container |
| 9 | [Backup & Restore](#9-backup--restore) | Backup/restore Grafana dashboards |
| 10 | [Update Dashboard](#10-update-dashboard) | Apply updates after git pull |
| 11 | [Setup Gmail Alerts](#11-setup-gmail-alerts) | Configure email notifications |
| 12 | [Advanced settings](#12-advanced-settings) | Retention period, restore defaults |
| 13 | Exit | Exit the management console |

---

### 1) Start the stack

Starts all XRPL Monitor containers.

```bash
./manage.sh start
```

### 2) Stop the stack

Stops all XRPL Monitor containers. Prompts for confirmation in interactive mode.

```bash
./manage.sh stop
```

### 3) Restart the stack

Restarts all services or a specific service.

```bash
./manage.sh restart              # Restart all
./manage.sh restart collector    # Restart specific service
```

### 4) Manage a single service

Interactive submenu to manage individual services:
- Grafana
- VictoriaMetrics
- Collector
- vmagent
- Node Exporter
- Uptime Exporter

Actions available: Start, Stop, Restart, View logs, Rebuild.

### 5) View logs (all services)

Follow logs from all containers simultaneously. Press `Ctrl+C` to exit.

```bash
docker compose logs -f --tail=50
```

### 6) View logs (specific service)

Follow logs from a single service. Default is `collector`.

```bash
./manage.sh logs                 # Collector (default)
./manage.sh logs grafana         # Specific service
```

Available services: `collector`, `grafana`, `victoria-metrics`, `vmagent`, `node-exporter`, `uptime-exporter`, `state-exporter`, `autoheal`

### 7) Check service status

Displays the current status of rippled connection and all monitor services with their ports.

```bash
./manage.sh status
```

### 8) Rebuild service

Rebuilds a container from source and restarts it. Use after code changes.

```bash
./manage.sh rebuild collector
./manage.sh rebuild state-exporter
```

### 9) Backup & Restore

Submenu for Grafana dashboard backup and restore:
- **Create backup**: Saves dashboards, settings, and alert configurations
- **Restore from backup**: Lists available backups and restores selected one

Note: Time-series metrics (VictoriaMetrics data) are not included in backups.

### 10) Update Dashboard

Applies updates after pulling latest code from git. This is the recommended update method.

**Steps:**
1. Run `git pull` first
2. Run `./manage.sh` and select option 10
3. Confirm you've run git pull

**What it does:**
- Regenerates `scrape.yml` from template using your `.env` ports
- Regenerates `datasource.yml` from template
- Rebuilds collector, state-exporter, and uptime-exporter containers
- Restarts all services
- Verifies health

### 11) Setup Gmail Alerts

Interactive wizard to configure Gmail SMTP for email alerts:
- Enter Gmail address
- Enter Gmail App Password (16-character code)
- Updates `.env` and contact-points.yaml
- Restarts Grafana to apply changes

If already configured, shows current settings and options to update email, update password, test alerts, or disable/enable alerts.

See [ALERTS.md](ALERTS.md) for detailed setup instructions.

### 12) Advanced settings

Submenu for advanced configuration:
- **Adjust data retention period**: Change how long metrics are stored (30d-730d)
- **Restore default dashboard**: Reset dashboard to factory defaults (destructive)

---

## Daily Operations

### Check Status

```bash
./manage.sh status
```

### View Logs

```bash
docker compose logs -f              # All services
docker compose logs -f collector    # Collector only
docker compose logs --tail=100 grafana  # Last 100 lines
```

### Start / Stop / Restart

```bash
docker compose stop                 # Stop all
docker compose start                # Start all
docker compose restart              # Restart all
docker compose restart grafana      # Restart specific service
```

### Quick Health Check

```bash
# Verify metrics are flowing
curl -s "http://localhost:8428/api/v1/query?query=up" | jq '.data.result | length'
```

---

## Updating XRPL Monitor

### Quick Update (Recommended)

```bash
cd /path/to/xrpl-validator-dashboard-v3

# Step 1: Pull latest code
git pull

# Step 2: Run management console
./manage.sh

# Step 3: Select option 10 "Update Dashboard (after git pull)"
```

The update will:
1. Regenerate config files using your `.env` port settings
2. Rebuild containers with code changes
3. Restart all services
4. Verify health

### What Gets Updated

| Component | Update Method | Your Customizations |
|-----------|--------------|---------------------|
| Python code | Container rebuild | N/A |
| Dashboard JSON | File update + restart | Preserved in volume |
| Alert rules | File update + restart | Preserved in volume |
| scrape.yml | Regenerated from template | Ports from `.env` |
| datasource.yml | Regenerated from template | Ports from `.env` |

**Your customizations are safe:**
- Ports stored in `.env` (gitignored)
- Grafana dashboards stored in Docker volume
- Metrics data stored in VictoriaMetrics volume
- Password changes preserved

### Checking for Updates

```bash
git fetch origin
git log HEAD..origin/main --oneline   # See new commits
git diff HEAD..origin/main --stat     # See changed files
```

---

## Upgrading Components

XRPL Monitor uses these tested component versions:

| Component | Tested Version | Purpose |
|-----------|---------------|---------|
| Grafana | v12.1.1 | Dashboard platform |
| VictoriaMetrics | v1.129.1 | Time-series database |
| vmagent | v1.129.1 | Metrics agent |
| Node Exporter | v1.10.2 | System metrics |

### Pull Latest Images

```bash
docker compose pull
docker compose up -d
```

### Pin Specific Versions

For production stability, pin versions in `docker-compose.yml`:

```yaml
services:
  victoria-metrics:
    image: victoriametrics/victoria-metrics:v1.129.1
  grafana:
    image: grafana/grafana:12.1.1
```

---

## Customizing Ports

Edit `.env` to change ports:

```bash
GRAFANA_PORT=3003
NODE_EXPORTER_PORT=9104
STATE_EXPORTER_PORT=9103
VICTORIA_METRICS_PORT=8428
```

Apply changes:
```bash
./manage.sh   # Select option 10
```

---

## Uninstalling

### Clean Uninstall

```bash
sudo ./uninstall.sh
```

This removes:
- All Docker containers
- All data volumes (metrics, dashboards)
- Docker network
- Log files

**NOT removed:** Docker itself, project directory, rippled.

### Manual Uninstall

```bash
docker compose down -v
docker rm -f $(docker ps -a --format '{{.Names}}' | grep xrpl-monitor)
docker volume rm $(docker volume ls --format '{{.Name}}' | grep xrpl-monitor)
docker network rm xrpl-monitor-network 2>/dev/null || true
```

---

## Migrating from v2.0

If you're running XRPL Monitor v2.0:

1. **Uninstall v2.0:**
   ```bash
   cd /path/to/v2.0
   ./uninstall.sh
   ```

2. **Install v3.0:**
   ```bash
   git clone https://github.com/realgrapedrop/xrpl-validator-dashboard-v3.git
   cd xrpl-validator-dashboard-v3
   sudo ./install.sh
   ```

**Note:** Historical data from v2.0 cannot be migrated due to different database formats.

---

## Troubleshooting

### Docker Not Found

Install Docker using the instructions in Prerequisites above.

### Port Already in Use

Edit `.env` to change ports, then run `./manage.sh` → option 10.

### Collector Can't Connect to rippled

```bash
rippled server_info          # Check rippled is running
cat .env | grep RIPPLED      # Check configuration
```

### Dashboard Shows No Data

1. Wait 60 seconds for initial metrics
2. Check collector: `docker compose logs collector | grep "Metrics written"`
3. Test VictoriaMetrics: `curl http://localhost:8428/api/v1/labels`
4. Restart collector: `docker compose restart collector`

### Permission Denied: /var/lib/rippled

```bash
sudo chmod -R o+rx /var/lib/rippled
docker compose restart collector
```

### .env Error: "command not found"

Values with spaces must be quoted:

```bash
# BAD
GF_SMTP_PASSWORD=uhoc qzyl yonu xcwk

# GOOD
GF_SMTP_PASSWORD="uhoc qzyl yonu xcwk"
```

### Merge Conflicts on git pull

```bash
git stash && git pull && ./manage.sh   # Option 10
git stash pop
```

### Services Unhealthy After Update

```bash
docker compose logs -f collector
./manage.sh rebuild collector
```

---

## Rollback

### Rollback Code Changes

```bash
git tag -l | grep stable                    # List stable tags
git checkout v3.0-stable-20251130 -- .      # Restore to tag
./manage.sh                                  # Option 10
```

### Rollback Component Versions

Edit `docker-compose.yml` to use previous image versions, then:

```bash
docker compose down && docker compose up -d
```

---

## Getting Help

1. **Check FAQ:** [FAQ.md](FAQ.md)
2. **Review logs:** `docker compose logs -f`
3. **GitHub Issues:** [Report bugs](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues)
4. **XRPL Discord:** `#validators` channel

---

## Related Documentation

- **[Alerts](ALERTS.md)** - Configure email and webhook notifications
- **[Tuning](TUNING.md)** - Optimize performance
- **[Metrics](METRICS.md)** - Understand dashboard panels
- **[Architecture](ARCHITECTURE.md)** - System design
- **[Release Notes](RELEASE_NOTES.md)** - Version history
