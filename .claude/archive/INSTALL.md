# XRPL Monitor - Installation Guide

Complete guide to install XRPL Validator Dashboard monitoring system.

---

## Table of Contents

- [Quick Start](#quick-start)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Post-Installation](#post-installation)
- [Uninstalling](#uninstalling)
- [Migrating from v2.0](#migrating-from-v20)
- [Troubleshooting](#troubleshooting)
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

**Note:** Historical data from v2.0 cannot be migrated due to different database formats. v3.0 starts fresh.

---

## Troubleshooting

### Docker Not Found

```
Error: Docker is not installed
```

Install Docker using the instructions in Prerequisites above.

### Port Already in Use

The installer auto-detects conflicts and suggests alternatives. To manually change ports, edit `.env`:

```bash
GRAFANA_PORT=3003
NODE_EXPORTER_PORT=9104
```

Then run: `./manage.sh` → option 10.

### Collector Can't Connect to rippled

```bash
# Check rippled is running
rippled server_info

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

If you see `.env: line XX: xyz: command not found`, a value contains spaces but isn't quoted.

**Problem:**
```bash
GF_SMTP_PASSWORD=uhoc qzyl yonu xcwk   # BAD
```

**Solution:**
```bash
GF_SMTP_PASSWORD="uhoc qzyl yonu xcwk"  # GOOD - quoted
```

This commonly happens with Gmail app passwords.

---

## Getting Help

1. **Check FAQ:** [FAQ.md](FAQ.md)
2. **Review logs:** `docker compose logs -f`
3. **GitHub Issues:** [Report bugs](https://github.com/realgrapedrop/xrpl-validator-dashboard-v3/issues)
4. **XRPL Discord:** `#validators` channel

---

## Next Steps

After installation:
- **[Updating](UPDATING.md)** - Keep your dashboard updated
- **[Alerts](ALERTS.md)** - Configure notifications
- **[Tuning](TUNING.md)** - Optimize performance
- **[Metrics](METRICS.md)** - Understand your dashboard panels
