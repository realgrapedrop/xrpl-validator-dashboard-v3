# Step 2: OCI Compute Incoming Port Requirements

**Date:** November 28, 2025
**Status:** 📋 ANALYSIS COMPLETE

---

## Executive Summary

For Claude Code to work directly on OCI Compute and for the monitoring system to function properly, the following incoming ports must be accessible:

**Required for User Access:**
- ✅ **Port 22 (SSH)** - Already configured for Claude/user access
- ✅ **Port 3000 (Grafana)** - Web UI access to monitoring dashboard

**Optional for Development/Debugging:**
- 🔧 **Port 8428 (VictoriaMetrics)** - Direct API access for metrics debugging

**NOT Required (Internal Only):**
- ❌ Port 9100, 9102, 9103, 8090 - These are localhost-only services
- ❌ Port 5005, 6006 - rippled admin APIs (localhost-only for security)

---

## Detailed Port Analysis

### 1. Port 22 - SSH (REQUIRED)

**Service:** OpenSSH Server
**Direction:** Incoming
**Required:** YES
**Current Status:** ✅ Already configured

**Purpose:**
- Claude Code SSH access to OCI Compute instance
- User SSH access for administration
- SCP/rsync for file transfers

**Security:**
- Key-based authentication only (no password)
- Restricted to authorized keys
- Standard security practice

**Action Required:** None (already configured)

---

### 2. Port 3000 - Grafana Web UI (REQUIRED)

**Service:** Grafana Dashboard
**Direction:** Incoming
**Required:** YES
**Current Status:** ❓ Needs verification

**Purpose:**
- Primary monitoring dashboard access
- User interface for viewing metrics, alerts, and system status
- Email alert configuration
- Dashboard customization

**Security Considerations:**
- Basic authentication (admin/admin by default - should be changed)
- Consider restricting to specific IP ranges for production
- HTTPS recommended for production (currently HTTP)

**Docker Configuration:**
```yaml
grafana:
  network_mode: "host"
  # Grafana binds to 0.0.0.0:3000 (all interfaces)
```

**Action Required:**
- ✅ Verify OCI Security List includes ingress rule for TCP port 3000
- ⚠️ Change default Grafana password (admin/admin)
- 💡 Consider IP allowlist for production deployment

---

### 3. Port 8428 - VictoriaMetrics API (OPTIONAL)

**Service:** VictoriaMetrics HTTP API
**Direction:** Incoming
**Required:** OPTIONAL (for debugging only)
**Current Status:** ❓ Probably not exposed (and shouldn't be for security)

**Purpose:**
- Direct metrics query API access
- Debugging collector/exporter issues
- Manual metric inspection
- Performance testing

**Security Considerations:**
- ⚠️ **NOT recommended for production exposure**
- No built-in authentication
- Contains sensitive validator metrics
- If needed, use SSH tunnel instead:
  ```bash
  ssh -L 8428:localhost:8428 ubuntu@64.181.206.190
  ```

**Docker Configuration:**
```yaml
victoria-metrics:
  ports:
    - "8428:8428"
  networks:
    - xrpl-monitor-network
  # NOTE: victoria-metrics is NOT using host networking
  # Port 8428 is exposed but only accessible from other containers on bridge network
```

**Action Required:**
- ❌ DO NOT add ingress rule for port 8428 (security risk)
- ✅ Use SSH tunnel if direct API access needed during debugging

---

## Internal-Only Ports (No Ingress Rules Needed)

These services run on localhost and are accessed internally by the monitoring stack. They do NOT require incoming firewall rules.

### Port 9100 - Node Exporter

**Service:** System metrics exporter
**Network:** Host networking (localhost:9100)
**Accessed by:** vmagent container (via host network)
**Ingress Required:** NO

### Port 9102 - Uptime Exporter

**Service:** rippled uptime metrics
**Network:** Host networking (localhost:9102)
**Accessed by:** vmagent container (via host network)
**Ingress Required:** NO

### Port 9103 - State Exporter

**Service:** Real-time rippled state metrics
**Network:** Host networking (localhost:9103)
**Accessed by:** Grafana StateExporter datasource (via host network)
**Ingress Required:** NO

### Port 8090 - Collector Health Endpoint

**Service:** Collector application health check
**Network:** Host networking (localhost:8090)
**Accessed by:** Docker healthcheck
**Ingress Required:** NO

### Port 5005 - rippled HTTP API

**Service:** rippled HTTP admin API
**Network:** localhost only (security requirement)
**Accessed by:** collector, state-exporter, uptime-exporter (via host network)
**Ingress Required:** NO
**Security:** MUST remain localhost-only (admin API access)

### Port 6006 - rippled WebSocket API

**Service:** rippled WebSocket admin API
**Network:** localhost only (security requirement)
**Accessed by:** collector, uptime-exporter (via host network)
**Ingress Required:** NO
**Security:** MUST remain localhost-only (admin API access)

---

## OCI Security List Configuration

### Current Required Rules

**Ingress Rules:**
```
Protocol  Source         Port Range  Description
--------  ------         ----------  -----------
TCP       0.0.0.0/0      22          SSH access
TCP       0.0.0.0/0      3000        Grafana dashboard
```

**Notes:**
- Port 22 should already be configured (SSH access is working)
- Port 3000 needs verification/configuration for Grafana access

### Recommended Production Rules

**Ingress Rules (Production):**
```
Protocol  Source              Port Range  Description
--------  ------              ----------  -----------
TCP       YOUR_IP/32          22          SSH access (restricted)
TCP       YOUR_NETWORK/24     3000        Grafana dashboard (restricted)
```

**Security Best Practices:**
1. Restrict port 22 to known administrator IP addresses
2. Restrict port 3000 to authorized monitoring users
3. Never expose VictoriaMetrics (8428) or rippled admin APIs (5005, 6006) to internet
4. Consider using VPN or bastion host for production access
5. Enable HTTPS for Grafana in production

---

## Verification Commands

Run these commands on OCI Compute to verify port configuration:

### Check which ports are listening

```bash
# Check all listening ports
sudo ss -tlnp | grep -E ":(22|3000|8428|9100|9102|9103|8090|5005|6006)"
```

Expected output:
```
0.0.0.0:22    (sshd)
0.0.0.0:3000  (grafana) or 127.0.0.1:3000 (needs investigation)
0.0.0.0:8428  (victoria-metrics) - should NOT be 0.0.0.0, should be container IP
127.0.0.1:9100  (node-exporter)
127.0.0.1:9102  (uptime-exporter)
127.0.0.1:9103  (state-exporter)
127.0.0.1:8090  (collector)
127.0.0.1:5005  (rippled)
127.0.0.1:6006  (rippled)
```

### Check OCI Security List

```bash
# From local machine, test if ports are accessible
nc -zv 64.181.206.190 22    # Should succeed (SSH)
nc -zv 64.181.206.190 3000  # Should succeed (Grafana)
nc -zv 64.181.206.190 8428  # Should FAIL (not exposed)
nc -zv 64.181.206.190 9100  # Should FAIL (localhost only)
```

### Check Grafana accessibility

```bash
# From local machine
curl -I http://64.181.206.190:3000

# Expected: HTTP 200 or 302 (redirect to login)
# If connection refused: Port 3000 not in OCI Security List
# If timeout: Firewall blocking or service not listening
```

---

## Action Items for Step 2

### Required Actions

- [ ] **Verify Port 3000 in OCI Security List**
  - Check OCI Console → Networking → Security Lists → Ingress Rules
  - Add rule if missing: `TCP 0.0.0.0/0 3000 "Grafana Dashboard"`

- [ ] **Verify Grafana is listening on correct interface**
  - Run: `ssh ubuntu@64.181.206.190 'docker exec xrpl-monitor-grafana netstat -tln | grep 3000'`
  - Should show: `0.0.0.0:3000` or `:::3000` (all interfaces)
  - If shows `127.0.0.1:3000`, network_mode: host may not be working correctly

- [ ] **Test Grafana access from external machine**
  - Run: `curl -I http://64.181.206.190:3000`
  - If fails, troubleshoot OCI Security List or instance firewall

### Recommended Actions (Security)

- [ ] **Change default Grafana password**
  - Current: admin/admin
  - Change via Grafana UI or environment variable

- [ ] **Review IP restrictions for production**
  - Restrict SSH (port 22) to admin IPs
  - Restrict Grafana (port 3000) to monitoring user IPs

- [ ] **Document firewall rules**
  - Add to PRODUCTION-DEPLOYMENT-PLAN.md
  - Include in deployment checklist

---

## Architecture Diagram: Port Flow

```
EXTERNAL                    OCI COMPUTE (64.181.206.190)                    INTERNAL
┌─────────────┐            ┌─────────────────────────────────────┐
│             │            │                                     │
│ User/Claude │            │         OCI Security List           │
│             │            │    ┌──────────────────────────┐     │
└──────┬──────┘            │    │ ✅ Port 22  (SSH)        │     │
       │                   │    │ ❓ Port 3000 (Grafana)   │     │
       │  SSH (22)         │    │ ❌ Port 8428 (BLOCKED)   │     │
       ├───────────────────┼────┤ ❌ Port 9100 (BLOCKED)   │     │
       │                   │    └──────────────────────────┘     │
       │  Grafana (3000)   │                                     │
       ├───────────────────┼──────────┐                          │
       │                   │          │                          │
       │                   │          ▼                          │
       │                   │  ┌──────────────────┐              │
       │                   │  │ Grafana :3000    │              │
       │                   │  │ (network: host)  │              │
       │                   │  └────────┬─────────┘              │
       │                   │           │                         │
       │                   │           │ Query metrics           │
       │                   │           ▼                         │
       │                   │  ┌──────────────────┐              │
       │                   │  │ VictoriaMetrics  │              │
       │                   │  │ :8428 (internal) │              │
       │                   │  └────────┬─────────┘              │
       │                   │           │                         │
       │                   │           │ Scrape                  │
       │                   │           ▼                         │
       │                   │  ┌─────────────────────────┐       │
       │                   │  │ Exporters (localhost)   │       │
       │                   │  │  - node-exporter :9100  │       │
       │                   │  │  - uptime-exp :9102     │       │
       │                   │  │  - state-exp :9103      │       │
       │                   │  │  - collector :8090      │       │
       │                   │  └───────────┬─────────────┘       │
       │                   │              │                      │
       │                   │              │ Poll                 │
       │                   │              ▼                      │
       │                   │  ┌─────────────────────┐           │
       │                   │  │ rippled (localhost) │           │
       │                   │  │  HTTP :5005         │           │
       │                   │  │  WS   :6006         │           │
       │                   │  └─────────────────────┘           │
       │                   │                                     │
       │                   └─────────────────────────────────────┘
       │
       │  VictoriaMetrics API (8428)
       ├───────────────────X  BLOCKED (security)
                              Use SSH tunnel instead:
                              ssh -L 8428:localhost:8428 ubuntu@64.181.206.190
```

---

## Summary

**Ports Required for Claude to Work on OCI Compute:**

1. ✅ **Port 22 (SSH)** - Already configured
2. ❓ **Port 3000 (Grafana)** - Needs verification in OCI Security List

**All other ports are localhost-only and do not require incoming firewall rules.**

**Next Step:** Verify port 3000 accessibility and add OCI Security List rule if needed.

---

## Ready for Step 3

Once port 3000 is verified/configured, we'll be ready to:
- Install Claude Code on OCI Compute instance
- Begin working directly on the instance
- Have full access to monitoring dashboard and metrics
