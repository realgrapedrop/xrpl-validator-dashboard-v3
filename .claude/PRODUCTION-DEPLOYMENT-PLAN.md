# Production Deployment Plan - Cloudflare Public Dashboard

**Status:** Planning Complete - Ready for Implementation
**Created:** November 13, 2025
**Purpose:** Deploy public-facing XRPL Validator Monitor at https://xrpl-monitor.grapedrop.xyz

---

## Table of Contents

- [Overview](#overview)
- [Architecture Summary](#architecture-summary)
- [Configuration Decisions](#configuration-decisions)
- [Directory Structure](#directory-structure)
- [Resource Allocation](#resource-allocation)
- [Deployment Sequence](#deployment-sequence)
- [Verification Checklist](#verification-checklist)
- [Rollback Plan](#rollback-plan)
- [Post-Deployment Tasks](#post-deployment-tasks)

---

## Overview

This document captures the complete plan for deploying a production XRPL Validator Monitor stack that will be publicly accessible via Cloudflare. The production stack runs completely independently from the development stack on the same machine.

**Key Principles:**
- **Self-contained:** Prod is fully isolated in `/home/grapedrop/projects/xrpl-validator-monitor-prod/`
- **Production-grade:** Higher resource limits, 90-day retention, monitoring, backups
- **Verified steps:** Must verify each step before proceeding to next
- **Same validator:** Both dev and prod monitor the same validator (only one available)
- **Public demo:** Clean dashboard with only XRPL Validator metrics, time range links

---

## Architecture Summary

```
┌─────────────────────────────────────────────────────────┐
│                  Public Internet                        │
│              https://xrpl-monitor.grapedrop.xyz         │
└────────────────────────┬────────────────────────────────┘
                         │
                         │ HTTPS
                         ↓
┌─────────────────────────────────────────────────────────┐
│              Cloudflare Worker (Edge)                   │
│  • Clean URL with embedded iframe                       │
│  • Kiosk mode parameters                                │
│  • /health endpoint                                     │
└────────────────────────┬────────────────────────────────┘
                         │
                         │ Cloudflare Tunnel (encrypted)
                         ↓
┌─────────────────────────────────────────────────────────┐
│              Cloudflare Tunnel (cloudflared)            │
│  • Systemd service: cloudflared-xrpl-monitor            │
│  • Routes to localhost:3004                             │
└────────────────────────┬────────────────────────────────┘
                         │
                         │ localhost:3004
                         ↓
┌─────────────────────────────────────────────────────────┐
│              Grafana Container                          │
│  • Container: xrpl-monitor-grafana-prod                 │
│  • Port: 3004                                           │
│  • Anonymous auth (after step 13)                       │
│  • Custom CSS for clean kiosk (after step 13)           │
└────────────────────────┬────────────────────────────────┘
                         │
                         │ localhost:8429
                         ↓
┌─────────────────────────────────────────────────────────┐
│              VictoriaMetrics Container                  │
│  • Container: xrpl-monitor-victoriametrics-prod         │
│  • Port: 8429                                           │
│  • Retention: 90 days                                   │
│  • Memory: 512MB (2x dev)                               │
└─────────────────────────────────────────────────────────┘
                         ↑
                         │ Writes metrics
┌─────────────────────────────────────────────────────────┐
│              Collectors + Exporters                     │
│  • Collector: xrpl-monitor-collector-prod               │
│  • Uptime Exporter: xrpl-monitor-uptime-exporter-prod   │
│  • Node Exporter: xrpl-monitor-node-exporter-prod       │
│  • vmagent: xrpl-monitor-vmagent-prod                   │
└─────────────────────────────────────────────────────────┘
```

**Three-tier public access:**
1. **Cloudflare Worker** - Clean URLs, iframe embedding
2. **Cloudflare Tunnel** - Secure tunnel (no port forwarding)
3. **Grafana** - Dashboard backend with anonymous read-only access

---

## Configuration Decisions

### Q&A Summary

| Question | Decision | Rationale |
|----------|----------|-----------|
| **VictoriaMetrics Port** | 8429 | Follows multi-instance pattern (dev: 8428, prod: 8429) |
| **Grafana Port** | 3004 | Follows multi-instance pattern (dev: 3003, prod: 3004) |
| **Validator Source** | Same as dev | Only one validator available |
| **Collector Intervals** | Same as dev (HTTP: 5s, WS: real-time) | Dev is our testing ground with proven settings |
| **Dashboard Template** | Opaque theme | Production demo uses opaque only |
| **Dashboard Filename** | `xrpl-validator-dashboard.json` | No need for multiple templates in prod |
| **Dashboard UID** | `xrpl-validator-monitor-prod` | Changed before deployment to avoid confusion |
| **Custom CSS** | Create in advance | Prepare during planning phase |
| **Directory Structure** | `/home/grapedrop/projects/xrpl-validator-monitor-prod/` | Self-contained prod stack |
| **Container Naming** | All containers end with `-prod` suffix | Clear distinction from dev |
| **Environment File** | Separate `.env.prod` | Clear organization, independent config |
| **Data Source** | Separate VictoriaMetrics instance | Independent from dev (can nuke dev without affecting prod) |
| **VictoriaMetrics Retention** | 90 days | Better historical data for public demo (3x dev) |
| **Time Range Links** | Yes (5m, 1h, 24h, 7d, 30d, 60d) | Limited ranges for public demo |
| **Dashboard Rows** | XRPL Validator only | Remove System/Docker rows for clean public view |
| **Cloudflare Domain** | xrpl-monitor.grapedrop.xyz | CNAME: xrpl-monitor, A: grapedrop.xyz |
| **Deployment Approach** | Staged, verify each step | Production requires careful validation |
| **Sync Script** | Leverage switch script | Easy promotion from dev to prod |
| **Monitoring** | Yes (health checks, after stable) | This is the star monitor for prod validator |
| **Backup Strategy** | Yes (Grafana DB + VictoriaMetrics data) | Production requires backups |

### Resource Allocation

#### Development Stack (Current - Optimized)

| Component | CPU | Memory | Retention | Notes |
|-----------|-----|--------|-----------|-------|
| VictoriaMetrics | None | 512MB | 30 days | High-performance cache (98.6% hit rate) |
| Grafana | 2.0 | 1GB | - | - |
| Node Exporter | 0.2 | 128MB | - | - |
| Uptime Exporter | 0.1 | 128MB | - | Increased from 64MB (eliminated thrashing) |
| Collector | None | None | - | - |
| vmagent | None | None | - | - |

**Dev Performance (Measured):**
- Total CPU: ~22%
- Total Memory: ~654 MB
- VictoriaMetrics cache hit rate: 98.6%
- VictoriaMetrics CPU: 1.95% (51% reduction from baseline)

#### Production Stack (Planned)

| Component | CPU | Memory | Retention | Notes |
|-----------|-----|--------|-----------|-------|
| VictoriaMetrics | 1.0 | 512MB | 90 days | Same optimized cache as dev (proven performance) |
| Grafana | 2.0 | 2GB | - | Public-facing, multiple concurrent viewers |
| Node Exporter | 0.2 | 128MB | - | Same as dev |
| Uptime Exporter | 0.1 | 128MB | - | Same as dev (optimized) |
| Collector | 0.5 | 256MB | - | Safe buffer |
| vmagent | 0.2 | 128MB | - | Standard allocation |

**Total Production Resources:**
- **CPU:** ~4.1 cores
- **Memory:** ~3.2 GB
- **Disk:** ~70 MB initial + ~3x dev growth (90-day retention)

**Performance Benefits:**
- VictoriaMetrics: 98.6% cache hit rate (proven in dev)
- 51% lower CPU vs baseline configuration
- 3.2% fewer disk reads for queries
- Only 27 MB additional memory cost for 2x cache size

---

## Directory Structure

```
/home/grapedrop/projects/xrpl-validator-monitor-prod/
├── compose/
│   ├── docker-compose.yml          # Main compose file with prod configs
│   ├── custom.css                  # Hide panel menus for clean kiosk
│   └── index.html                  # Modified to load custom.css
├── data/
│   ├── victoria-metrics/           # VictoriaMetrics data (90-day retention)
│   ├── grafana/                    # Grafana database (dashboards, settings)
│   └── vmagent/                    # vmagent cache
├── provisioning/
│   ├── dashboards/
│   │   ├── dashboards.yaml         # Dashboard provisioning config
│   │   └── xrpl-validator-dashboard.json  # Opaque theme, UID: xrpl-validator-monitor-prod
│   └── datasources/
│       └── victoriametrics.yaml    # Points to localhost:8429
├── workers/
│   ├── src/
│   │   └── index.js                # Cloudflare Worker code
│   └── wrangler.toml               # Worker configuration
├── logs/                           # Collector logs
├── .env.prod                       # Production environment variables
└── README.md                       # Production deployment notes
```

**Key Differences from Dev:**
- All container names end with `-prod`
- VictoriaMetrics port: 8429 (dev uses 8428)
- Grafana port: 3004 (dev uses 3003)
- Dashboard UID: `xrpl-validator-monitor-prod`
- Separate `.env.prod` file
- Custom CSS and modified index.html for kiosk mode
- Workers directory for Cloudflare Worker code

---

## Deployment Sequence

**CRITICAL RULE:** Verify each step before proceeding to the next. This is production.

### Step 1: Create Production Directory Structure
**Action:**
```bash
mkdir -p /home/grapedrop/projects/xrpl-validator-monitor-prod/{compose,data,provisioning/{dashboards,datasources},workers/src,logs}
```

**Verification:**
```bash
tree -L 2 /home/grapedrop/projects/xrpl-validator-monitor-prod/
```

**Expected:** Directory structure matches plan above

---

### Step 2: Create .env.prod File
**Action:**
- Copy dev `.env` to `.env.prod`
- Update `VICTORIA_METRICS_URL=http://localhost:8429`
- Keep all other settings same as dev (same validator)

**Verification:**
```bash
cat /home/grapedrop/projects/xrpl-validator-monitor-prod/.env.prod | grep VICTORIA_METRICS_URL
```

**Expected:** `VICTORIA_METRICS_URL=http://localhost:8429`

---

### Step 3: Create custom.css
**Action:**
- Create `compose/custom.css` with panel menu hiding CSS
- Reference: `/home/grapedrop/projects/xrpl-validator-dashboard-v3/docs/CLOUDFLARE-GUIDE-XRPL-MONITOR.md` lines 272-333

**Verification:**
```bash
wc -l /home/grapedrop/projects/xrpl-validator-monitor-prod/compose/custom.css
```

**Expected:** ~60 lines of CSS

---

### Step 4: Create Modified index.html
**Action:**
- Extract from Grafana 12.1.1 container (or latest version)
- Add custom CSS link after `<base>` tag
- Reference: CLOUDFLARE-GUIDE lines 346-383

**Verification:**
```bash
grep "custom.css" /home/grapedrop/projects/xrpl-validator-monitor-prod/compose/index.html
```

**Expected:** `<link rel="stylesheet" href="public/css/custom.css?v=2" />`

---

### Step 5: Copy and Update Dashboard JSON
**Action:**
- Copy `dashboards/xrpl-validator-dark-opaque.json` to prod provisioning
- Rename to `xrpl-validator-dashboard.json`
- Update `"uid": "xrpl-validator-monitor-prod"`
- Keep `"title"` as is (will change manually later)

**Verification:**
```bash
jq -r '.uid' /home/grapedrop/projects/xrpl-validator-monitor-prod/provisioning/dashboards/xrpl-validator-dashboard.json
```

**Expected:** `xrpl-validator-monitor-prod`

---

### Step 6: Create Dashboard Provisioning Config
**Action:**
- Create `provisioning/dashboards/dashboards.yaml`
- Reference: CLOUDFLARE-GUIDE lines 391-402

**Verification:**
```bash
cat /home/grapedrop/projects/xrpl-validator-monitor-prod/provisioning/dashboards/dashboards.yaml
```

**Expected:** Contains `name: 'XRPL Monitor'` and correct path

---

### Step 7: Create Datasource Provisioning Config
**Action:**
- Create `provisioning/datasources/victoriametrics.yaml`
- Point to `http://localhost:8429` (prod VictoriaMetrics)

**Verification:**
```bash
grep "url:" /home/grapedrop/projects/xrpl-validator-monitor-prod/provisioning/datasources/victoriametrics.yaml
```

**Expected:** `url: http://localhost:8429`

---

### Step 8: Create docker-compose.yml
**Action:**
- Copy dev docker-compose.yml
- Update all container names with `-prod` suffix
- Update all ports (Grafana: 3004, VictoriaMetrics: 8429)
- Apply production resource limits (see Resource Allocation table)
- Update VictoriaMetrics retention to 90 days
- Update volume names with `-prod` suffix
- **DO NOT** enable anonymous auth yet (step 13)
- **DO NOT** mount custom.css and index.html yet (step 13)
- Update volume mounts to use prod paths

**Verification:**
```bash
docker compose -f /home/grapedrop/projects/xrpl-validator-monitor-prod/compose/docker-compose.yml config | grep container_name
```

**Expected:** All containers have `-prod` suffix

---

### Step 9: Deploy Production Stack (Edit Mode)
**Action:**
```bash
cd /home/grapedrop/projects/xrpl-validator-monitor-prod/compose
docker compose up -d
```

**Verification:**
```bash
docker ps | grep prod
curl http://localhost:3004/api/health
curl http://localhost:8429/metrics
```

**Expected:**
- All 6 containers running (victoria-metrics, grafana, node-exporter, uptime-exporter, vmagent, collector)
- Grafana health returns `{"database":"ok"}`
- VictoriaMetrics returns metrics

**Login to Grafana:**
```bash
# Access: http://localhost:3004
# User: admin
# Pass: admin (from docker-compose.yml)
```

**Wait 2-3 minutes for data collection to start**

---

### Step 10: Verify Data Flow
**Action:**
- Open Grafana at http://localhost:3004
- Check datasource connection (Configuration → Data Sources)
- Open provisioned dashboard
- Verify panels are loading data

**Verification Checklist:**
- [ ] Grafana accessible at localhost:3004
- [ ] VictoriaMetrics datasource shows "Data source is working"
- [ ] Dashboard loads without errors
- [ ] At least 5 panels showing data (not "No data")
- [ ] Validation metrics incrementing

**If no data:** Check collector logs, vmagent logs, VictoriaMetrics logs

---

### Step 11: Manually Reorganize Dashboard
**Action:**
- In Grafana UI (edit mode):
  1. Delete all rows except "XRPL Validator"
  2. Expand "XRPL Validator" row
  3. Move all 40 panels to dashboard root (out of row)
  4. Delete the now-empty "XRPL Validator" row
  5. Reorganize panels for optimal layout
  6. Add Time Range Quick Links panel (Text panel with HTML)
     - Panel height: 2
     - Panel width: 24 (full width)
     - Mode: HTML
     - Position: Top of dashboard
     - Links: 5m, 1h, 24h, 7d, 30d, 60d
     - Update URLs to use `xrpl-validator-monitor-prod` UID
  7. Save dashboard

**Verification:**
- [ ] Only XRPL Validator metrics visible (40 panels)
- [ ] Time Range Quick Links panel at top
- [ ] All panels displaying data
- [ ] Layout looks clean and organized

---

### Step 12: Export and Re-Provision Dashboard
**Action:**
```bash
# Export dashboard from Grafana
curl -s http://localhost:3004/api/dashboards/uid/xrpl-validator-monitor-prod | \
  jq '.dashboard' > /home/grapedrop/projects/xrpl-validator-monitor-prod/provisioning/dashboards/xrpl-validator-dashboard.json

# Restart Grafana to reload provisioned dashboard
cd /home/grapedrop/projects/xrpl-validator-monitor-prod/compose
docker compose restart grafana
```

**Verification:**
```bash
# Wait 30 seconds for Grafana to start
curl http://localhost:3004/api/health

# Verify dashboard still loads correctly
# Open: http://localhost:3004/d/xrpl-validator-monitor-prod
```

**Expected:** Dashboard looks identical to manually edited version

---

### Step 13: Deploy Cloudflare Tunnel
**Action:**
```bash
# Create tunnel
cloudflared tunnel create xrpl-monitor

# Save tunnel ID (will be shown in output)
# Example: a1aec802-96a1-4b36-b87f-0bfcf169c213

# Configure DNS
cloudflared tunnel route dns xrpl-monitor xrpl-monitor.grapedrop.xyz

# Create tunnel config
cat > ~/.cloudflared/config-xrpl-monitor.yml <<'EOF'
tunnel: <TUNNEL_ID>
credentials-file: /home/grapedrop/.cloudflared/<TUNNEL_ID>.json
connections: 4

ingress:
  - hostname: xrpl-monitor.grapedrop.xyz
    service: http://127.0.0.1:3004
  - service: http_status:404
EOF

# Install systemd service
sudo tee /etc/systemd/system/cloudflared-xrpl-monitor.service > /dev/null <<'EOF'
[Unit]
Description=Cloudflare Tunnel (xrpl-monitor)
After=network-online.target
Wants=network-online.target

[Service]
User=grapedrop
Group=grapedrop
ExecStart=/usr/local/bin/cloudflared tunnel --config /home/grapedrop/.cloudflared/config-xrpl-monitor.yml run
Restart=always
RestartSec=3
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
EOF

# Start service
sudo systemctl daemon-reload
sudo systemctl enable cloudflared-xrpl-monitor
sudo systemctl start cloudflared-xrpl-monitor
```

**Verification:**
```bash
# Check service status
systemctl status cloudflared-xrpl-monitor

# Should show:
# - Active: active (running)
# - 4 "Registered tunnel connection" messages

# Check tunnel list
cloudflared tunnel list

# Test DNS resolution (may take 5-10 minutes for DNS propagation)
dig xrpl-monitor.grapedrop.xyz

# Test tunnel access (after DNS propagates)
curl -I https://xrpl-monitor.grapedrop.xyz
```

**Expected:**
- Systemd service active and running
- 4 tunnel connections registered
- DNS resolves to Cloudflare tunnel CNAME
- HTTPS access returns 200 OK (Grafana login page)

---

### Step 14: Deploy Cloudflare Worker
**Action:**
```bash
cd /home/grapedrop/projects/xrpl-validator-monitor-prod/workers

# Create worker code
cat > src/index.js <<'EOF'
export default {
  async fetch(req, env, ctx) {
    const url = new URL(req.url);

    // Health check endpoint
    if (url.pathname === "/health") {
      return new Response(JSON.stringify({ status: "ok" }), {
        status: 200,
        headers: {
          "content-type": "application/json; charset=utf-8",
          "cache-control": "no-store"
        }
      });
    }

    // Root path - return HTML with iframe
    if (url.pathname === "/" || url.pathname === "/index.html") {
      const dashboardPath = "/d/xrpl-validator-monitor-prod/xrpl-validator-dashboard";
      const kioskParams = "?kiosk&refresh=10s";
      const kiosk = `${dashboardPath}${kioskParams}`;

      const html = `<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8"/>
    <meta name="viewport" content="width=device-width,initial-scale=1"/>
    <title>XRPL Validator Monitor</title>
    <style>
      html,body,iframe{margin:0;padding:0;height:100%;width:100%;border:0;background:#000}
      body{overflow:hidden}
    </style>
  </head>
  <body>
    <iframe src="${kiosk}" allow="fullscreen" sandbox="allow-same-origin allow-scripts allow-popups allow-forms"></iframe>
  </body>
</html>`;

      return new Response(html, {
        headers: {
          "content-type": "text/html; charset=utf-8",
          "cache-control": "no-store"
        }
      });
    }

    // All other requests - pass through to Grafana
    return fetch(req);
  }
}
EOF

# Create wrangler config
cat > wrangler.toml <<'EOF'
name = "xrpl-monitor-kiosk"
main = "src/index.js"
compatibility_date = "2025-11-13"

routes = [
  { pattern = "xrpl-monitor.grapedrop.xyz/*", zone_name = "grapedrop.xyz" }
]
EOF

# Deploy worker
wrangler deploy
```

**Verification:**
```bash
# Check deployment
wrangler deployments list

# Test health endpoint
curl https://xrpl-monitor.grapedrop.xyz/health

# Test HTML response
curl https://xrpl-monitor.grapedrop.xyz/ | grep iframe

# Browser test
# Open: https://xrpl-monitor.grapedrop.xyz
# Should show dashboard in kiosk mode
```

**Expected:**
- Worker deployed successfully
- Health endpoint returns `{"status":"ok"}`
- Root path returns HTML with iframe
- Browser shows dashboard (may still have menus visible - we'll hide in step 15)

---

### Step 15: Enable Anonymous Auth and Custom CSS
**Action:**
```bash
cd /home/grapedrop/projects/xrpl-validator-monitor-prod/compose

# Update docker-compose.yml to add:
# 1. Anonymous auth environment variables:
#    - GF_AUTH_ANONYMOUS_ENABLED=true
#    - GF_AUTH_ANONYMOUS_ORG_ROLE=Viewer
#    - GF_AUTH_DISABLE_LOGIN_FORM=true
#    - GF_AUTH_BASIC_ENABLED=false
#    - GF_SECURITY_ALLOW_EMBEDDING=true
#    - GF_PANELS_DISABLE_SANITIZE_HTML=true
#
# 2. Custom CSS volume mounts:
#    - ./custom.css:/usr/share/grafana/public/css/custom.css:ro
#    - ./index.html:/usr/share/grafana/public/views/index.html:ro

# Restart Grafana
docker compose restart grafana
```

**Verification:**
```bash
# Wait 30 seconds for Grafana to restart
curl http://localhost:3004/api/health

# Check anonymous auth
curl http://localhost:3004/api/user | jq .

# Test public access
curl -I https://xrpl-monitor.grapedrop.xyz

# Browser test
# Open: https://xrpl-monitor.grapedrop.xyz
# Should show:
# - Dashboard in full kiosk mode
# - No panel menus visible
# - No login form
# - Clean, public-ready view
```

**Expected:**
- Anonymous user has "Viewer" role
- No login prompt when accessing URL
- Panel menus hidden by CSS
- Clean kiosk experience

---

### Step 16: Final Verification
**Action:**
- Open https://xrpl-monitor.grapedrop.xyz in multiple browsers
- Test time range links (5m, 1h, 24h, 7d, 30d, 60d)
- Verify data refreshes every 10 seconds
- Check panel tooltips work
- Verify no admin UI visible

**Final Checklist:**
- [ ] URL loads without login prompt
- [ ] Dashboard displays in full kiosk mode
- [ ] All 40 XRPL Validator panels showing data
- [ ] Time range links work correctly
- [ ] Auto-refresh working (every 10s)
- [ ] No panel menus visible
- [ ] No Grafana sidebar
- [ ] Clean, professional appearance
- [ ] Responsive on mobile devices
- [ ] No errors in browser console

**If all checks pass:** Production deployment complete! 🎉

---

## Verification Checklist

### Pre-Deployment Checks
- [ ] Dev stack is healthy and running
- [ ] .env file has correct validator URLs
- [ ] Dashboard in dev has all 40 panels working
- [ ] Cloudflared installed and authenticated
- [ ] Wrangler installed and authenticated
- [ ] Domain DNS managed by Cloudflare

### Post-Deployment Checks
- [ ] All 6 prod containers running
- [ ] Grafana health check passes
- [ ] VictoriaMetrics health check passes
- [ ] Collectors writing data (check metrics in Grafana)
- [ ] Dashboard accessible at localhost:3004
- [ ] Cloudflare Tunnel connected (4 connections)
- [ ] DNS resolves correctly
- [ ] HTTPS certificate valid
- [ ] Worker deployed and routing correctly
- [ ] Anonymous access working
- [ ] Custom CSS hiding menus
- [ ] Time range links functional
- [ ] Auto-refresh working

---

## Rollback Plan

### If Deployment Fails at Any Step

**Steps 1-12 (Before Cloudflare):**
```bash
# Stop and remove prod stack
cd /home/grapedrop/projects/xrpl-validator-monitor-prod/compose
docker compose down -v

# Remove prod directory if needed
rm -rf /home/grapedrop/projects/xrpl-validator-monitor-prod

# Dev stack remains unaffected
```

**Steps 13-14 (Cloudflare Tunnel/Worker):**
```bash
# Stop tunnel service
sudo systemctl stop cloudflared-xrpl-monitor
sudo systemctl disable cloudflared-xrpl-monitor

# Delete tunnel
cloudflared tunnel delete xrpl-monitor

# Remove DNS record (Cloudflare dashboard or CLI)
# Remove systemd service file
sudo rm /etc/systemd/system/cloudflared-xrpl-monitor.service
sudo systemctl daemon-reload

# Delete worker
cd /home/grapedrop/projects/xrpl-validator-monitor-prod/workers
wrangler delete

# Prod stack can remain running locally
```

**Step 15 (Anonymous Auth):**
```bash
# Revert docker-compose.yml changes
# Remove anonymous auth env vars
# Remove custom CSS mounts
# Restart Grafana
docker compose restart grafana

# Dashboard still accessible locally with login
```

---

## Post-Deployment Tasks

### Immediate (After Successful Deployment)

1. **Create Backup Script**
   ```bash
   # Script to backup Grafana DB and VictoriaMetrics data
   # Schedule with cron: daily at 2 AM
   ```

2. **Create Sync Script**
   ```bash
   # Leverage switch-theme.sh to create deploy-to-prod.sh
   # Syncs dashboard changes from dev to prod
   ```

3. **Document Production URLs**
   - Public URL: https://xrpl-monitor.grapedrop.xyz
   - Grafana local: http://localhost:3004
   - VictoriaMetrics: http://localhost:8429

### Short-term (Within 1 Week)

4. **Set Up Monitoring**
   - Health check endpoints for Grafana, VictoriaMetrics, collectors
   - Uptime monitoring (e.g., UptimeRobot, Pingdom)
   - Alerts for service failures

5. **Monitor Resource Usage**
   ```bash
   # Check if resource limits are adequate
   docker stats --no-stream | grep prod

   # Adjust limits if needed
   ```

6. **Test Backup/Restore**
   - Verify backup script works
   - Test restore procedure
   - Document restore steps

### Long-term (After Stable Operation)

7. **Performance Optimization**
   - Review query performance
   - Adjust VictoriaMetrics cache settings if needed
   - Consider CDN for static assets

8. **Security Audit**
   - Review anonymous access permissions
   - Check for exposed credentials
   - Verify firewall rules

9. **Create Promotion Workflow**
   - Dev → Prod deployment checklist
   - Testing requirements before promotion
   - Change management process

---

## Reference Information

### Container Names
- `xrpl-monitor-victoria-prod` - VictoriaMetrics
- `xrpl-monitor-grafana-prod` - Grafana
- `xrpl-monitor-node-exporter-prod` - Node Exporter
- `xrpl-monitor-uptime-exporter-prod` - Uptime Exporter
- `xrpl-monitor-vmagent-prod` - vmagent
- `xrpl-monitor-collector-prod` - Collector

### Port Mapping
- Grafana: localhost:3004
- VictoriaMetrics: localhost:8429
- Node Exporter: localhost:9103 (shared with dev)
- Uptime Exporter: localhost:9102 (shared with dev)

### Important Files
- Docker Compose: `/home/grapedrop/projects/xrpl-validator-monitor-prod/compose/docker-compose.yml`
- Environment: `/home/grapedrop/projects/xrpl-validator-monitor-prod/.env.prod`
- Dashboard: `/home/grapedrop/projects/xrpl-validator-monitor-prod/provisioning/dashboards/xrpl-validator-dashboard.json`
- Datasource: `/home/grapedrop/projects/xrpl-validator-monitor-prod/provisioning/datasources/victoriametrics.yaml`
- Custom CSS: `/home/grapedrop/projects/xrpl-validator-monitor-prod/compose/custom.css`
- Index HTML: `/home/grapedrop/projects/xrpl-validator-monitor-prod/compose/index.html`
- Tunnel Config: `~/.cloudflared/config-xrpl-monitor.yml`
- Worker: `/home/grapedrop/projects/xrpl-validator-monitor-prod/workers/src/index.js`

### Useful Commands
```bash
# View all prod containers
docker ps | grep prod

# View prod logs
docker logs xrpl-monitor-grafana-prod -f
docker logs xrpl-monitor-collector-prod -f

# Check tunnel status
systemctl status cloudflared-xrpl-monitor
sudo journalctl -u cloudflared-xrpl-monitor -f

# Check worker status
wrangler deployments list
wrangler tail  # Stream worker logs

# Restart entire prod stack
cd /home/grapedrop/projects/xrpl-validator-monitor-prod/compose
docker compose restart

# Stop prod stack (dev unaffected)
docker compose down

# Start prod stack
docker compose up -d
```

---

## Notes

- This deployment is completely independent from dev
- Dev can be shut down without affecting prod
- Prod monitors same validator as dev (only one available)
- Both stacks can run simultaneously on the same machine
- Port conflicts avoided by using different ports (3003/3004, 8428/8429)
- Custom CSS and anonymous auth only applied after manual dashboard cleanup
- Time range links use limited ranges appropriate for public demo
- 90-day retention provides good historical data for public viewing

---

**Last Updated:** November 13, 2025
**Status:** Ready for implementation when user signals
