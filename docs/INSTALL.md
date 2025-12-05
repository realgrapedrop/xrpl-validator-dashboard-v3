# XRPL Monitor - Installation Guide

**Version:** 3.0 | **Last Updated:** 2025-12-04

Complete guide to install, configure, and operate the XRPL Validator Dashboard monitoring system.

---

## Table of Contents

- [Quick Start](#quick-start)
- [Prerequisites](#prerequisites)
- [Installation Steps](#installation-steps)
- [Post-Installation Setup](#post-installation-setup)
- [Daily Operations](#daily-operations)
- [Uninstalling](#uninstalling)
- [Migrating from v2.0](#migrating-from-v20)
- [Troubleshooting](#troubleshooting)
- [Additional Documentation](#additional-documentation)

---

## Quick Start

For experienced users with Docker already installed:

```bash
# Clone the repository
git clone https://github.com/realgrapedrop/xrpl-validator-dashboard-v3.git
cd xrpl-validator-dashboard-v3

# Run installer
sudo ./install.sh

# Access dashboard
# URL: http://localhost:3000
# Login: admin / admin
```

The installer handles everything: port detection, configuration, and service startup.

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

#### Common Docker Issues

**Permission denied:**
```bash
sudo usermod -aG docker $USER
newgrp docker  # Or logout and login
```

**Service won't start:**
```bash
sudo systemctl start docker
sudo systemctl enable docker
```

**GPG key errors:**
```bash
sudo rm /etc/apt/keyrings/docker.asc
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo apt-get update
```

</details>

### Pre-Installation Checklist

Before running the installer:

- [ ] Docker installed: `docker --version`
- [ ] rippled running: `rippled server_info` or `curl http://localhost:5005`
- [ ] Admin API enabled on port 6006
- [ ] Ports available: 3000, 8428, 9100-9102

---

## Installation Steps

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
# Check all services are running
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

## Post-Installation Setup

### Verify Metrics Collection

```bash
# Check collector logs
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

Check sync progress:
```bash
curl -s -X POST http://localhost:5005 \
  -H 'Content-Type: application/json' \
  -d '{"method": "server_info"}' | jq '.result.info.complete_ledgers'
```

### Configure Email Alerts (Optional)

Edit `docker-compose.yml` to enable SMTP:

```yaml
environment:
  - GF_SMTP_ENABLED=true
  - GF_SMTP_HOST=smtp.gmail.com:587
  - GF_SMTP_USER=your-email@gmail.com
  - GF_SMTP_PASSWORD=your-app-password
  - GF_SMTP_FROM_ADDRESS=your-email@gmail.com
```

Then restart: `docker compose restart grafana`

For webhook alerts (Discord, Slack, etc.), see [ALERTS.md](ALERTS.md).

### Security Checklist

1. **Change Grafana password** immediately
2. **Restrict port access** - Don't expose 3000 to public internet
3. **Use HTTPS** for remote access (reverse proxy or Cloudflare Tunnel)
4. **Secure SMTP credentials** - Use app passwords, not account passwords

---

## Daily Operations

### View Logs

```bash
docker compose logs -f              # All services
docker compose logs -f collector    # Collector only
docker compose logs --tail=100 grafana  # Last 100 lines
```

### Start/Stop/Restart

```bash
docker compose stop                 # Stop all
docker compose start                # Start all
docker compose restart              # Restart all
docker compose restart grafana      # Restart specific service
```

### Update Dashboard

After making changes to configuration:

```bash
# For config file changes
docker compose restart grafana

# For docker-compose.yml changes
docker compose down && docker compose up -d
```

### Check Status

```bash
./manage.sh status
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

### Migration Steps

1. **Backup v2.0 data** (optional - data format is incompatible)
2. **Uninstall v2.0:**
   ```bash
   cd /path/to/v2.0
   ./uninstall.sh
   ```
3. **Install v3.0:**
   ```bash
   git clone https://github.com/realgrapedrop/xrpl-validator-dashboard-v3.git
   cd xrpl-validator-dashboard-v3
   sudo ./install.sh
   ```

### What's Different in v3.0

| Feature | v2.0 | v3.0 |
|---------|------|------|
| Data collection | HTTP polling (42 req/min) | WebSocket streams (3.2 req/min) |
| Latency | 3-30 seconds | <100ms (instant) |
| Database | SQLite + Prometheus | VictoriaMetrics |
| Disk usage (30d) | 600MB - 2GB | ~290MB |
| Alert rules | Manual setup | 14 auto-provisioned |

**Note:** Historical data from v2.0 cannot be migrated. v3.0 starts fresh.

---

## Troubleshooting

### Docker Not Found

```
Error: Docker is not installed
```

**Solution:** Install Docker (see Prerequisites section above).

### Port Already in Use

The installer auto-detects conflicts and suggests alternatives. To manually change:

```bash
# Edit docker-compose.yml
ports:
  - "3001:3000"  # Change first number

docker compose down && docker compose up -d
```

### Collector Can't Connect to rippled

```bash
# Check rippled is running
rippled server_info

# Verify WebSocket port
curl -s http://localhost:6006

# Check .env configuration
cat .env | grep RIPPLED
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

If you see an error like `.env: line 46: xyz: command not found`, a value in your `.env` file contains spaces but isn't quoted.

**Example problem:**
```bash
GF_SMTP_PASSWORD=uhoc qzyl yonu xcwk   # BAD - spaces cause error
```

**Solution - wrap in quotes:**
```bash
GF_SMTP_PASSWORD="uhoc qzyl yonu xcwk"  # GOOD - quoted
```

This commonly happens with Gmail app passwords which contain spaces.

---

## Additional Documentation

### Configuration & Customization
- [Alert Configuration](ALERTS.md) - Email, webhooks, thresholds
- [Performance Tuning](TUNING.md) - Memory, cache, retention settings
- [rippled Configuration](RIPPLED-CONFIG.md) - Admin API setup

### Operations
- [Backup & Restore](BACKUP_RESTORE.md) - Data protection
- [Updating](UPDATING.md) - How to update to new versions

### Reference
- [Metrics Reference](METRICS.md) - All 40+ metrics explained
- [Architecture](ARCHITECTURE.md) - System design
- [FAQ](FAQ.md) - Common questions

### Advanced
- [Docker Advanced Deployment](DOCKER_ADVANCED_DEPLOYMENT.md) - Custom networks, remote monitoring
- [Cloudflare Guide](CLOUDFLARE-GUIDE-XRPL-MONITOR.md) - Public dashboard access

---

## Getting Help

1. **Check FAQ:** [FAQ.md](FAQ.md)
2. **Review logs:** `docker compose logs -f`
3. **GitHub Issues:** [Report bugs](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues)
4. **XRPL Discord:** `#validators` channel

---

**Installation complete!** Your XRPL validator is now monitored in real-time.
