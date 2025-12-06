# Hybrid Deployment Architecture

**Status:** Planning / Future Enhancement
**Created:** 2025-11-29
**Priority:** After alert testing complete

---

## Overview

This document describes a **hybrid deployment model** where the XRPL Monitor dashboard stack runs on a **separate remote server** from the rippled validator. This approach is useful for:

- Reducing resource usage on the validator server
- Centralizing monitoring for multiple validators
- Isolating monitoring infrastructure from production validator
- Running dashboard on a cheaper/smaller instance

---

## Architecture Diagram

See: `images/xrpl-monitor-architecture-hybrid.jpg`

```
┌─────────────────────────────────────────────┐          ┌─────────────────────────────────────────────┐
│         VALIDATOR SERVER (rippled host)     │          │         DASHBOARD SERVER (remote)           │
│                                             │          │                                             │
│  ┌───────────────────────────────────────┐  │          │  ┌───────────────────────────────────────┐  │
│  │              rippled                  │  │          │  │         Collector (Python)            │  │
│  │                                       │  │          │  │                                       │  │
│  │   WebSocket API :6006                 │◄─┼──────────┼──┤   WebSocket client (subscribes)      │  │
│  │   HTTP JSON-RPC :5005                 │◄─┼──────────┼──┤   HTTP poller (server_info, peers)   │  │
│  └───────────┬───────────┬───────────────┘  │          │  └──────────────────┬────────────────────┘  │
│              │           │                  │          │                     │                       │
│         :5005│      :6006│ (local polling)  │          │                     │ HTTP POST             │
│              ▼           ▼                  │          │                     ▼                       │
│  ┌───────────────────────────────────────┐  │          │  ┌───────────────────────────────────────┐  │
│  │      Local Exporters                  │  │          │  │        VictoriaMetrics :8428          │  │
│  │                                       │  │          │  │                                       │  │
│  │  • state-exporter :9103 (1s polling)  │  │          │  │   Time-series database                │  │
│  │  • uptime-exporter :9102 (5s polling) │  │          │  │   365-day retention                   │  │
│  │  • node-exporter :9104 (system stats) │  │          │  │   PromQL API                          │  │
│  └───────────────────┬───────────────────┘  │          │  └──────────────────┬────────────────────┘  │
│                      │ scrapes              │          │                     │ PromQL queries        │
│                      ▼                      │          │                     ▼                       │
│  ┌───────────────────────────────────────┐  │          │  ┌───────────────────────────────────────┐  │
│  │     vmagent / Grafana Alloy           │  │          │  │          Grafana :3000                │  │
│  │                                       │  │          │  │                                       │  │
│  │   Scrapes local exporters             │──┼──────────┼──►   Dashboards & Visualization          │  │
│  │   Remote write to VictoriaMetrics     │  │ HTTPS    │  │   Alerting (Email/Slack/etc)          │  │
│  └───────────────────────────────────────┘  │ :8428    │  │   Web UI                              │  │
│                                             │          │  └───────────────────────────────────────┘  │
│  ┌───────────────────────────────────────┐  │          │                                             │
│  │     Cron Jobs                         │  │          └─────────────────────────────────────────────┘
│  │   • Log rotation                      │  │
│  │   • Backup scripts                    │  │
│  └───────────────────────────────────────┘  │
└─────────────────────────────────────────────┘
```

---

## Component Placement

### Validator Server (Minimal Footprint)

| Component | Port | Purpose | Resource Usage |
|-----------|------|---------|----------------|
| **rippled** | 6006, 5005 | Validator node | High (existing) |
| **node-exporter** | 9104 | System metrics (CPU, RAM, Disk) | ~20MB RAM |
| **state-exporter** | 9103 | Real-time state polling (1s) | ~22MB RAM |
| **uptime-exporter** | 9102 | Formatted uptime metrics | ~22MB RAM |
| **vmagent** | - | Scrapes exporters, remote write | ~50MB RAM |

**Total additional footprint:** ~115MB RAM, minimal CPU

### Dashboard Server (Remote)

| Component | Port | Purpose | Resource Usage |
|-----------|------|---------|----------------|
| **Collector** | 8090 | WebSocket/HTTP client to rippled | ~100MB RAM |
| **VictoriaMetrics** | 8428 | Time-series database | ~512MB RAM |
| **Grafana** | 3000 | Dashboards, alerting | ~200MB RAM |

**Total footprint:** ~800MB RAM

---

## Network Requirements

### Firewall Rules (Validator Server)

```bash
# Allow dashboard server to connect to rippled APIs
# Replace DASHBOARD_IP with your dashboard server IP
iptables -A INPUT -p tcp -s DASHBOARD_IP --dport 5005 -j ACCEPT  # HTTP RPC
iptables -A INPUT -p tcp -s DASHBOARD_IP --dport 6006 -j ACCEPT  # WebSocket
```

### Firewall Rules (Dashboard Server)

```bash
# Allow vmagent to push metrics
iptables -A INPUT -p tcp -s VALIDATOR_IP --dport 8428 -j ACCEPT  # Remote write

# Allow users to access Grafana (restrict as needed)
iptables -A INPUT -p tcp --dport 3000 -j ACCEPT  # Grafana UI
```

### Security Considerations

1. **Use HTTPS** for remote write (vmagent → VictoriaMetrics)
2. **Use WSS** for WebSocket connections if over public internet
3. **IP whitelist** rippled admin ports (5005, 6006) to dashboard server only
4. **VPN recommended** for production deployments over public internet
5. **Never expose** rippled admin ports to public internet

---

## Configuration Changes

### Validator Server - vmagent config

```yaml
# /etc/vmagent/scrape.yml
global:
  scrape_interval: 5s

scrape_configs:
  - job_name: 'node-exporter'
    static_configs:
      - targets: ['localhost:9104']
        labels:
          instance: 'validator'
          nodename: 'my-validator'

  - job_name: 'state-exporter'
    static_configs:
      - targets: ['localhost:9103']
        labels:
          instance: 'validator'

  - job_name: 'uptime-exporter'
    static_configs:
      - targets: ['localhost:9102']
        labels:
          instance: 'validator'
```

```bash
# vmagent startup command
vmagent \
  -promscrape.config=/etc/vmagent/scrape.yml \
  -remoteWrite.url=https://DASHBOARD_SERVER:8428/api/v1/write \
  -remoteWrite.basicAuth.username=vmagent \
  -remoteWrite.basicAuth.password=SECRET
```

### Dashboard Server - Collector .env

```bash
# .env on dashboard server
RIPPLED_WS_URL=ws://VALIDATOR_IP:6006
RIPPLED_HTTP_URL=http://VALIDATOR_IP:5005
VICTORIA_METRICS_URL=http://localhost:8428
```

### Dashboard Server - Grafana datasource

```yaml
# StateExporter datasource points to validator server
- name: StateExporter
  type: prometheus
  url: http://VALIDATOR_IP:9103
  access: proxy
```

---

## Data Flow Summary

1. **vmagent** on validator scrapes node-exporter, state-exporter, uptime-exporter locally
2. **vmagent** pushes metrics to remote VictoriaMetrics via HTTPS :8428 `/api/v1/write`
3. **Collector** on dashboard server connects remotely to rippled WebSocket :6006 and HTTP :5005
4. **Collector** writes processed metrics to local VictoriaMetrics
5. **Grafana** queries VictoriaMetrics and displays dashboards

---

## Deployment Options

### Option A: Grafana Alloy (Recommended)

Use Grafana Alloy instead of vmagent for a more integrated solution:

```hcl
# alloy config
prometheus.scrape "exporters" {
  targets = [
    {"__address__" = "localhost:9104", "job" = "node-exporter"},
    {"__address__" = "localhost:9103", "job" = "state-exporter"},
    {"__address__" = "localhost:9102", "job" = "uptime-exporter"},
  ]
  forward_to = [prometheus.remote_write.victoria.receiver]
}

prometheus.remote_write "victoria" {
  endpoint {
    url = "https://DASHBOARD_SERVER:8428/api/v1/write"
    basic_auth {
      username = "alloy"
      password = "SECRET"
    }
  }
}
```

### Option B: VictoriaMetrics vmagent

Simpler configuration, lighter weight:

```bash
docker run -d \
  --name vmagent \
  --network host \
  -v /etc/vmagent:/etc/vmagent:ro \
  victoriametrics/vmagent:latest \
  -promscrape.config=/etc/vmagent/scrape.yml \
  -remoteWrite.url=https://DASHBOARD_SERVER:8428/api/v1/write
```

---

## Implementation Checklist

When ready to implement:

- [ ] Set up dashboard server (VPS, cloud instance, etc.)
- [ ] Install Docker and docker-compose on dashboard server
- [ ] Configure firewall rules on both servers
- [ ] Deploy VictoriaMetrics + Grafana on dashboard server
- [ ] Deploy Collector on dashboard server (update .env with remote rippled URLs)
- [ ] Install vmagent/Alloy on validator server
- [ ] Configure vmagent to scrape local exporters
- [ ] Configure vmagent remote write to dashboard VictoriaMetrics
- [ ] Test metrics flow end-to-end
- [ ] Configure HTTPS/TLS for remote write (production)
- [ ] Set up VPN or IP whitelist (production)
- [ ] Update Grafana StateExporter datasource to point to validator
- [ ] Test alerts work correctly
- [ ] Document any validator-specific configurations

---

## Why Hybrid?

### Pros

- **Reduced validator load** - Only lightweight exporters run on validator
- **Centralized monitoring** - One dashboard for multiple validators
- **Easier maintenance** - Update dashboard without touching validator
- **Better security** - Dashboard can be on private network, only exporters exposed
- **Cost optimization** - Dashboard can run on cheaper instance

### Cons

- **Network dependency** - Dashboard needs reliable connection to validator
- **Added complexity** - Two servers to manage instead of one
- **Latency** - Remote connections add slight delay
- **Security surface** - rippled APIs exposed over network (mitigate with firewall/VPN)

---

## Related Files

- `images/xrpl-monitor-architecture-hybrid.jpg` - Architecture diagram
- `docker-compose.yml` - Current single-server deployment
- `docs/ARCHITECTURE.md` - Main architecture documentation
- `.claude/PROJECT.md` - Project tracker

---

**Last Updated:** 2025-11-29
