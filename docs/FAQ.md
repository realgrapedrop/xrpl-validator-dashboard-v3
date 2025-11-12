# Frequently Asked Questions (FAQ)

**XRPL Monitor v3.0** - Common questions and answers

---

## Table of Contents

- [Installation & Setup](#installation--setup)
- [Metrics & Accuracy](#metrics--accuracy)
- [Architecture & Technology](#architecture--technology)
- [Configuration & Operations](#configuration--operations)
- [Troubleshooting](#troubleshooting)

---

## Installation & Setup

### What are the system requirements?

**Operating System:**
- Ubuntu 20.04 LTS or later (required)
- Other Linux distributions may work but are not officially supported

**Software:**
- Docker (must be installed manually - installer only checks for presence)
- Docker Compose (auto-installed on Ubuntu if missing)
- rippled validator node running locally

**Hardware:**
- Minimum 2GB RAM (4GB+ recommended)
- Minimum 10GB disk space for 30 days of metrics
- Network connectivity to your rippled node

**rippled Requirements:**
- WebSocket admin API enabled on port 6006
- (Optional) HTTP admin API enabled on port 5005
- Admin access configured (`admin = 127.0.0.1` in rippled.cfg)

**IMPORTANT:** The dashboard must be installed on the **same machine** as your rippled validator. The collector requires filesystem access to `/var/lib/rippled` for database size metrics.

### Why must XRPL Monitor run on the same machine as rippled?

XRPL Monitor requires **filesystem access** to your rippled validator's data directory for database size monitoring.

**Technical Requirements:**

The Collector needs to read:
- `/var/lib/rippled/db/` - RocksDB database size
- `/var/lib/rippled/nudb/` - NuDB database size

These metrics are collected every 5 minutes via direct filesystem access, which is not available through rippled's WebSocket or HTTP APIs.

**Remote Deployment Challenges:**

Running XRPL Monitor remotely would require:

1. **Network Configuration:**
   - Opening firewall rules for rippled's admin API ports (6006 WebSocket, 5005 HTTP)
   - Configuring rippled to accept remote admin connections
   - Implementing secure transport (VPN, SSH tunnels, or TLS)

2. **Security Considerations:**
   - Exposing admin APIs to network increases attack surface
   - Admin APIs have full node control (stop, reload config, etc.)
   - Requires advanced security expertise to implement safely

3. **Database Monitoring:**
   - Filesystem metrics would not be available remotely
   - Dashboard would lose db/nudb size tracking capabilities

**Future Enhancement:**

A future version (v3.1+) may add an optional configuration to:
- Skip database size monitoring (disable filesystem access requirement)
- Allow remote deployment for WebSocket/HTTP metrics only
- Trade complete metric coverage for deployment flexibility

For now, **same-host deployment** is recommended for complete monitoring coverage with minimal security risk.

### How do I install Docker if it's not already installed?

The installer checks for Docker but does not auto-install it. You must install Docker manually before running the installer.

**Quick Check:**
```bash
docker --version
```

If Docker is not installed, see our comprehensive installation guide: **[DOCKER_INSTALL.md](DOCKER_INSTALL.md)**

The guide includes:
- Official Docker installation steps for Ubuntu 20.04+
- Common installation issues and fixes (package conflicts, GPG errors, firewall issues)
- Pre-installation conflict detection script
- Post-installation verification steps

**Note:** Docker Compose IS auto-installed by the XRPL Monitor installer on Ubuntu systems.

### What if port 3000 is already in use?

The installer includes smart port conflict detection:

1. During installation, the installer checks if port 3000 (Grafana default) is available
2. If occupied, it automatically finds the next available port (3001, 3002, etc.)
3. You'll be prompted: `Grafana port [3001]:`
4. Press Enter to accept the suggested port, or enter a custom port
5. If your custom port is also occupied, the installer will suggest an alternative

The same logic applies to VictoriaMetrics (8428) and Node Exporter (9103).

**Note:** The installer auto-updates `docker-compose.yml` with your selected ports, so no manual configuration is needed.

### Can I run v2.0 and v3.0 side by side?

Yes! This is fully supported and recommended for migration testing:

- v2.0 uses port 3000 by default
- v3.0 detects this and automatically suggests port 3001+
- Both can monitor the same rippled node simultaneously
- Both collect independent data (no interference)

**Example workflow:**
```bash
# v2.0 running on port 3000
# v3.0 installer detects conflict
Grafana port [3001]: <press Enter>
```

### How do I upgrade from v2.0 to v3.0?

**Important:** v3.0 is a complete architectural rewrite and **cannot upgrade in-place**.

**Recommended Approach - Clean Install:**

1. **Backup v2.0 data** (optional - for historical reference only)
   ```bash
   cd /path/to/v2.0
   # Export Grafana dashboards if customized
   ```

2. **Uninstall v2.0**
   ```bash
   cd /path/to/v2.0
   sudo ./uninstall.sh
   ```

3. **Install v3.0**
   ```bash
   cd /path/to/v3.0
   sudo ./install.sh
   ```

4. **Verify Operation**
   - Access Grafana at the configured port
   - Confirm metrics are flowing (wait 1-2 minutes)
   - Review auto-provisioned alert rules

**Note:** Historical data from v2.0 cannot be imported to v3.0 due to the database change (SQLite + Prometheus → VictoriaMetrics). v3.0 starts with fresh data.

See [MIGRATION.md](guides/MIGRATION.md) for detailed migration guide.

---

## Metrics & Accuracy

### What are the rippled server states?

rippled nodes progress through these states during operation:

| State | Number | Description |
|-------|--------|-------------|
| **disconnected** | 0 | Not connected to the network |
| **connected** | 1 | Connected to network, starting sync |
| **syncing** | 2 | Downloading ledger history |
| **tracking** | 3 | Following the network, not fully synced |
| **full** | 4 | Fully synced, participating in consensus |
| **validating** | 5 | (Legacy) Publishing validations (deprecated) |
| **proposing** | 6 | UNL member with active proposal rights |

**Note:** During active consensus, validators rapidly flip between state 4 (`full`) and state 6 (`proposing`). The Grafana dashboard maps both states to "PROPOSING" to reflect consensus reality. See [README: Server State Display](../README.md#⚠️-important-note-server-state-display) for details.

For complete technical details, see the [official XRPL documentation](https://xrpl.org/docs/references).

### Why don't Agreements/Missed counts match xrpscan.com exactly?

This is expected and occurs for several technical reasons:

**1. Different Data Sources**
- **XRPL Monitor:** Collects validations directly from YOUR validator's WebSocket stream
- **XRPScan:** Aggregates validations from multiple network observers

**2. Timing Windows**
- **XRPL Monitor:** Uses sliding 1-hour and 24-hour windows from collection start time
- **XRPScan:** May use fixed UTC hour boundaries or different time windows

**3. Network Propagation**
- **XRPL Monitor:** Records what your node sees/sends in real-time
- **XRPScan:** Records what the broader network observes (may miss some validations due to network conditions)

**4. Restart Effects**
- **XRPL Monitor:** Counters persist across restarts (recovered from VictoriaMetrics)
- **XRPScan:** Maintains continuous history from multiple network observers

**Which is more accurate for YOUR validator?**
- **XRPL Monitor** gives you the ground truth of what your validator is actually producing
- **XRPScan** shows what the network is receiving from your validator

**Typical variance:** ±1-5% is normal. Larger discrepancies may indicate network issues.

### How does the Collector calculate validation metrics?

The Collector uses two methods depending on the metric:

**Real-Time Stream Tracking (Agreements/Missed):**

1. **WebSocket Subscription:** Listens to `validations` stream from rippled
2. **Agreement Detection:** When validation message includes `"full": true`, it's an agreement
3. **Time-Window Counting:**
   - Maintains sliding 1-hour window (last 3600 seconds)
   - Maintains sliding 24-hour window (last 86400 seconds)
   - Increments counters in real-time
   - Expires old validations as they fall outside window

**Example:**
```
12:00:00 - Validation received → agreements_1h = 1
12:01:00 - Validation received → agreements_1h = 2
...
13:00:01 - First validation expires → agreements_1h = X (older ones dropped)
```

**HTTP Polling (Server State Metrics):**

- `server_info` endpoint polled every 5 seconds
- Extracts current values (no calculation needed)
- Examples: ledger sequence, peer count, load factor

**Accuracy:** Real-time WebSocket provides <100ms latency. HTTP polling has up to 5-second lag.

### What's the difference between real-time WebSocket metrics vs polling?

| Aspect | WebSocket (Real-time) | HTTP Polling |
|--------|----------------------|--------------|
| **Latency** | <100ms (instant) | 5-60 seconds |
| **Data Source** | Event-driven streams | Periodic snapshots |
| **Accuracy** | Every event captured | Misses events between polls |
| **Resource Usage** | Lower (push model) | Higher (pull model) |
| **Network Load** | Minimal | 3.2 requests/min |

**WebSocket Metrics (v3.0):**
- Ledger closes (instant notification)
- Validation messages (real-time)
- Peer status changes (immediate)
- Server state changes (3-10 second events)
- Consensus performance (real-time)

**HTTP Polling Metrics (v3.0):**
- Server info (every 5 seconds)
- Peer details (every 60 seconds)
- Database state (every 5 minutes)
- Filesystem size (every 5 minutes)

**Key Improvement in v3.0:** 51-63% of metrics now use WebSocket streams vs 0% in v2.0.

### How accurate are the metrics?

**Accuracy by Category:**

| Metric Type | Accuracy | Notes |
|-------------|----------|-------|
| **Ledger Sequence** | 100% | Direct from rippled WebSocket |
| **Validation Counts** | 99%+ | May differ slightly from network view |
| **Peer Count** | 100% | Direct from rippled HTTP API |
| **Server State** | 100% | Real-time WebSocket notifications |
| **Consensus Metrics** | 100% | Direct observation of consensus events |
| **Database Size** | 100% | Filesystem measurement every 5 minutes |
| **Timestamps** | ±1 second | Collector processing time |

**Data Integrity:**
- All metrics written to VictoriaMetrics with millisecond timestamps
- No data loss during collector restart (VictoriaMetrics retains history)
- 30-day retention by default (configurable)

**Known Limitations:**
- Brief data collection gap during collector restart (~2-5 seconds)
- Filesystem metrics lag by up to 5 minutes (polling interval)
- Validation counters and sliding windows are recovered from VictoriaMetrics on restart (no reset)

---

## Architecture & Technology

### Why is the entire stack running in Docker?

Docker provides critical advantages for validator monitoring:

**1. Isolated Environment**
- No conflicts with validator's Python version
- Isolated dependencies
- No system package pollution

**2. Consistent Deployment**
- Same environment across all systems
- Tested Ubuntu 20.04+ compatibility
- Reproducible builds

**3. Easy Upgrades & Rollbacks**
```bash
# Upgrade
docker compose down
git pull
docker compose up -d

# Rollback
git checkout v3.0.0
docker compose up -d
```

**4. Resource Limits** (Future)
```yaml
mem_limit: "512m"
cpus: "0.5"
```

**5. Security**
- Containers run as non-root
- Limited host filesystem access
- Network isolation (except necessary ports)

**6. Portability**
- Move to new server: copy directory + `docker compose up`
- No system reconfiguration needed
- Works on any Docker-capable system

**What if I don't want Docker?**
- v2.0 supports filesystem installation (no Docker)
- v3.0 is Docker-only by design for operational simplicity
- You can extract the Python code and run manually, but it's not supported

### Are all system components open source and license-free?

Yes! All components are 100% open source with permissive licenses:

| Component | License | Cost | Commercial Use |
|-----------|---------|------|----------------|
| **XRPL Monitor** | MIT | Free | ✅ Allowed |
| **xrpl-py** | ISC | Free | ✅ Allowed |
| **VictoriaMetrics** | Apache 2.0 | Free | ✅ Allowed |
| **Grafana** | AGPLv3 | Free | ✅ Allowed* |
| **Docker** | Apache 2.0 | Free | ✅ Allowed |
| **Python** | PSF | Free | ✅ Allowed |

**Grafana Licensing Note:**
- AGPL allows commercial use
- If you modify Grafana's source code and distribute it, you must share changes
- **This dashboard DOES NOT modify Grafana** - we only use it via Docker and configuration files
- Therefore, no AGPL obligations apply to you

**Can I use this commercially?**
- Yes, for monitoring your own validators
- Yes, for running a validator business
- Yes, for providing monitoring as a service to clients
- **No restrictions** - MIT license is fully permissive

**Attribution:**
- Not legally required (MIT license)
- Appreciated if you find it useful!

### What does this dashboard solve?

XRPL Monitor v3.0 solves several critical problems for validator operators:

**1. Visibility Gaps**
- **Problem:** rippled logs are verbose and hard to parse
- **Solution:** Real-time visual dashboards with clear metrics

**2. Delayed Notifications**
- **Problem:** v2.0 had 3-6 second lag on state changes
- **Solution:** <100ms WebSocket notifications of critical events

**3. Alert Fatigue**
- **Problem:** Manual log monitoring is exhausting
- **Solution:** 10 auto-configured alert rules with multi-channel notifications (Email, Discord, Slack, Teams, Telegram, PagerDuty)

**4. Operational Complexity**
- **Problem:** v2.0 required filesystem services + Docker + SQLite management
- **Solution:** 100% containerized `docker compose up` deployment

**5. Historical Analysis**
- **Problem:** Logs rotate/delete, making trends hard to spot
- **Solution:** 30 days of metrics history (99% less disk than v2.0)

**6. Performance Blind Spots**
- **Problem:** Can't see consensus participation, peer health, database growth
- **Solution:** Comprehensive metrics across all validator subsystems

**7. Network Health**
- **Problem:** Don't know if your validator is well-connected or isolated
- **Solution:** Peer tracking, UNL health, network validation metrics

**Who benefits most?**
- Validator operators who need 24/7 uptime awareness
- Teams running multiple validators
- Operators transitioning from manual monitoring
- Anyone who values their time (automated alerts >> constant checking)

### Can I customize the Grafana dashboards?

Yes, with some important considerations:

**Customizing Existing Dashboards:**

1. **Via Grafana UI:**
   - Edit panels, change colors, rearrange layout
   - **Warning:** Changes are lost on collector container restart
   - **Why?** Dashboards are provisioned from JSON files

2. **Via JSON Files (Persistent):**
   ```bash
   # Edit the source
   nano config/grafana/provisioning/dashboards/xrpl-validator-main.json

   # Restart Grafana
   docker compose restart grafana
   ```
   - Changes persist across restarts
   - Version controlled in git
   - Can be shared with community

**Creating New Dashboards:**

1. Create in Grafana UI
2. Export JSON
3. Save to `config/grafana/provisioning/dashboards/`
4. Add to `dashboard.yaml`:
   ```yaml
   - name: 'my-dashboard'
     type: file
     options:
       path: /etc/grafana/provisioning/dashboards/my-dashboard.json
   ```
5. Restart Grafana

**Best Practices:**
- Always export custom dashboards as JSON backups
- Document custom panels in comments
- Consider contributing useful dashboards back to the project!

**Available Metrics:**
- See [METRICS.md](../METRICS.md) for full list of available metrics
- All 43 metrics are exposed in VictoriaMetrics
- Query language: PromQL

---

## Configuration & Operations

### How do I configure email/webhook alerts?

Alerts are auto-configured! You just need to add your notification channel:

**Email Alerts (SMTP):**

1. Edit `docker-compose.yml` (Grafana section):
   ```yaml
   environment:
     - GF_SMTP_ENABLED=true
     - GF_SMTP_HOST=smtp.gmail.com:587
     - GF_SMTP_USER=your-email@gmail.com
     - GF_SMTP_PASSWORD=your-app-password
     - GF_SMTP_FROM_ADDRESS=your-email@gmail.com
   ```

2. Edit `config/grafana/provisioning/alerting/contact-points.yaml`:
   ```yaml
   - orgId: 1
     name: grafana-default-email
     receivers:
       - uid: default-email
         type: email
         settings:
           addresses: your-email@gmail.com  # ← Change this
   ```

3. Restart Grafana:
   ```bash
   docker compose restart grafana
   ```

**Discord Webhook:**

1. Get webhook URL from Discord Server Settings → Integrations → Webhooks
2. Edit `contact-points.yaml` and uncomment Discord section:
   ```yaml
   - orgId: 1
     name: discord-alerts
     receivers:
       - uid: discord-receiver
         type: discord
         settings:
           url: https://discord.com/api/webhooks/YOUR_WEBHOOK_URL
   ```

3. Restart: `docker compose restart grafana`

**Other Channels:**
- Slack: Uncomment Slack section in `contact-points.yaml`
- Teams: Uncomment Teams section
- Telegram: Uncomment and configure bot token
- PagerDuty: Uncomment and add integration key
- Custom Webhook: Uncomment generic webhook section

**What alerts are configured?**
10 alert rules across 3 severity levels:
- 3 Critical (P0): Server down, stopped proposing, out of sync
- 4 Performance (P1): High load, peer loss, database growth, ledger age
- 3 Network (P2): Amendment voting changes, consensus delays, UNL health

See `config/grafana/provisioning/alerting/rules.yaml` for full details.

### Can I monitor multiple validators?

Not in v3.0 (single validator only). Multi-validator support is planned for v3.1:

**Current Limitation:**
- One dashboard per validator node
- One collector instance per validator
- One set of containers per validator

**Workaround for Multiple Validators (v3.0):**

Deploy separate instances with different ports:

```bash
# Validator 1
cd /home/user/xrpl-monitor-validator1
./install.sh
# Configure: Grafana 3000, VictoriaMetrics 8428, rippled :6006

# Validator 2
cd /home/user/xrpl-monitor-validator2
./install.sh
# Configure: Grafana 3001, VictoriaMetrics 8429, rippled :6007
```

Each instance is completely independent.

**v3.1 Planned Features:**
- Single Grafana instance with multi-validator dropdowns
- Centralized VictoriaMetrics
- Validator comparison dashboards
- Aggregate fleet health metrics

### How long is historical data retained?

**Default:** 30 days

**Configurable** via `docker-compose.yml`:

```yaml
victoria-metrics:
  command:
    - '--retentionPeriod=30d'  # ← Change this
```

**Options:**
- `--retentionPeriod=7d` - 7 days
- `--retentionPeriod=90d` - 90 days
- `--retentionPeriod=1y` - 1 year

**Disk Usage Estimates (v3.0):**
- 30 days: ~70 MB
- 90 days: ~210 MB
- 1 year: ~850 MB

**After changing retention:**
```bash
docker compose down
docker compose up -d
```

**Note:** Increasing retention does NOT recover deleted data. It only affects future data.

### What happens if my rippled node goes down?

**Immediate Effects:**

1. **WebSocket Disconnection:**
   - Collector logs: `WebSocket connection lost. Reconnecting...`
   - Automatic reconnection attempts every 5 seconds
   - Grafana dashboards show last known values (flatline)

2. **Alert Firing:**
   - "Validator Server Down" alert fires within 30 seconds
   - Notifications sent to all configured channels

3. **Metric Gaps:**
   - No new data written to VictoriaMetrics
   - Historical data preserved
   - Gap visible as flatline or "no data" in panels

**When rippled Returns:**

1. **Automatic Reconnection:**
   - Collector detects rippled is back
   - Re-establishes WebSocket streams
   - Resumes HTTP polling

2. **Metrics Resume:**
   - New data starts flowing immediately
   - Gap remains in historical data (cannot be backfilled)
   - Sliding window counters (agreements/missed) may be affected

3. **Alert Resolution:**
   - "Validator Server Down" alert auto-resolves
   - Resolution notification sent

**Best Practices:**
- Monitor rippled's systemd service: `systemctl status rippled`
- Set up redundant alert channels (email + Discord)
- Document your rippled restart procedures

### What ports need to be accessible?

**Ports Used by XRPL Monitor:**

| Port | Service | Accessible From | Required |
|------|---------|-----------------|----------|
| 3000 | Grafana Dashboard | Your browser | Yes (users) |
| 8428 | VictoriaMetrics API | Collector, vmagent | Yes (internal) |
| 9103 | Node Exporter | vmagent | Yes (internal) |

**Ports Accessed on rippled:**

| Port | Service | Protocol | Required |
|------|---------|----------|----------|
| 6006 | rippled WebSocket Admin | WebSocket | Yes |
| 5005 | rippled HTTP Admin | HTTP | Optional* |

*Optional if using `docker exec` fallback for peer metrics

**Firewall Configuration:**

```bash
# Allow Grafana access (from your IP only)
sudo ufw allow from YOUR_IP to any port 3000

# Block public access to other ports
sudo ufw deny 8428  # VictoriaMetrics
sudo ufw deny 9103  # Node Exporter
sudo ufw deny 5005  # rippled admin (if exposed)
sudo ufw deny 6006  # rippled WebSocket admin (if exposed)
```

**SSH Tunnel (Recommended for Remote Access):**

```bash
# From your local machine
ssh -L 3000:localhost:3000 user@validator-server

# Access: http://localhost:3000
```

**Docker Network:**
- All containers communicate via `xrpl-monitor-network` (internal)
- Only Grafana exposes a public port (configurable during install)

---

## Troubleshooting

### Grafana shows "No Data"

**1. Check collector is running:**
```bash
docker compose ps
# Should show: xrpl-monitor-collector (Up)
```

**2. Check collector logs:**
```bash
docker compose logs collector | tail -50
```

Look for:
- ✅ `Connected to rippled WebSocket`
- ✅ `Subscribed to streams: ledger, server, validations...`
- ❌ `Connection refused` → rippled not accessible
- ❌ `Authentication failed` → admin access not configured

**3. Verify rippled accessibility:**
```bash
# WebSocket
curl -i http://localhost:6006

# HTTP
curl -i http://localhost:5005
```

**4. Check VictoriaMetrics has data:**
```bash
# Query metric count
curl 'http://localhost:8428/api/v1/query?query=xrpl_ledger_sequence' | jq
```

If empty: Collector isn't writing data (check rippled connection)

**5. Verify Grafana datasource:**
- Grafana → Configuration → Data Sources → VictoriaMetrics
- Click "Test" button
- Should show: ✅ "Data source is working"

### "Port already in use" error during installation

**Cause:** Another service is using the default port (3000, 8428, or 9103)

**Solution 1:** Use the installer's auto-detection (recommended)
- The installer automatically detects conflicts
- It will prompt you with the next available port
- Press Enter to accept, or enter custom port

**Solution 2:** Manually configure ports before installation

Edit `docker-compose.yml`:
```yaml
grafana:
  ports:
    - "3001:3000"  # Changed from 3000:3000

victoria-metrics:
  ports:
    - "8429:8428"  # Changed from 8428:8428
```

**Solution 3:** Stop conflicting service

```bash
# Find what's using port 3000
sudo lsof -i :3000

# Stop the service (example)
sudo systemctl stop grafana  # If v2.0 Grafana
```

### Validation counts seem wrong

**Expected Variance:**
- ±1-5% difference from XRPScan is normal
- Caused by timing windows and network propagation

**Troubleshooting Larger Discrepancies:**

**1. Check validation stream is active:**
```bash
docker compose logs collector | grep "validations stream"
```

Should see periodic validation messages.

**2. Verify your validator is proposing:**
```bash
curl -s http://localhost:5005 -d '{
  "method": "server_info"
}' | jq '.result.info.server_state'
```

Should show: `"proposing"` or `"full"` (both are normal)

**3. Check for stream reconnections:**
```bash
docker compose logs collector | grep -i "reconnect"
```

Frequent reconnects can cause missed validations.

**4. Compare with rippled logs:**
```bash
# Your validator's validation messages
sudo journalctl -u rippled | grep "We validated"
```

Count should roughly match dashboard over same time period.

**When to worry:**
- Consistently 0 validations → Check rippled is validating
- Sudden drop to 0 → Check collector/rippled connection
- Consistently >20% variance → Check clock sync on server (NTP)

### Docker Compose won't start

**Error: "command not found: docker compose"**

**Cause:** Docker Compose plugin not installed

**Solution (Ubuntu):**
```bash
sudo apt-get update
sudo apt-get install docker-compose-plugin

# Verify
docker compose version
```

**Error: "permission denied"**

**Cause:** User not in docker group

**Solution:**
```bash
sudo usermod -aG docker $USER

# Log out and back in, then verify:
docker ps
```

**Error: "network xrpl-monitor-network already exists"**

**Cause:** Previous installation not fully removed

**Solution:**
```bash
docker compose down --volumes --remove-orphans
docker network rm xrpl-monitor-network
docker compose up -d
```

---

## Still Have Questions?

- **Documentation:** [README.md](../README.md), [METRICS.md](../METRICS.md), [INSTALLATION.md](../INSTALLATION.md)
- **Issues:** [GitHub Issues](https://github.com/realgrapedrop/xrpl-validator-dashboard/issues)
- **Discussions:** [GitHub Discussions](https://github.com/realgrapedrop/xrpl-validator-dashboard/discussions)
- **XRPL Community:** Discord `#validators` channel

---

**Last Updated:** 2025-11-11
**Version:** 3.0.0
