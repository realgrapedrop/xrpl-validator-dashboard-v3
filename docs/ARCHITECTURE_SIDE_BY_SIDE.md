# XRPL Monitor System Architecture Comparison

## v2.0 Architecture: HTTP Polling (Hybrid Deployment)

```
┌──────────────────────────────────────────────────────────────────┐
│  Docker Containers                                               │
│                                                                  │
│  ┌──────────────────┐         ┌────────────────────┐             │
│  │ Grafana          │         │ Prometheus         │             │
│  │ :3000            │◄────────│ :9090              │             │
│  └──────────────────┘         └────────────────────┘             │
│                                         ▲                        │
└─────────────────────────────────────────┼────────────────────────┘
                                          │ (scrapes :9100/metrics)
┌─────────────────────────────────────────┼────────────────────────┐
│  Filesystem (Host)                      │                        │
│                                         │                        │
│  ┌──────────────────────────────────────┴──────────────────┐     │
│  │ Python Monitor                                          │     │
│  │ :9100 (exposes /metrics)                                │     │
│  │ • Requires Python 3.8+ installed on host                │     │
│  │ • Virtual environment setup                             │     │
│  │ • Manual dependency management                          │     │
│  └─────────────────────────────────────────────────────────┘     │
│         │                              │                         │
│         │ HTTP polling (10-30s)        │ Filesystem read (5m)    │
│         │ • server_info, peers,        │ • db size, nudb size    │
│         │   server_state, validations  │                         │
│         │                              │                         │
│  ┌──────────────────┐                  │                         │
│  │ Node Exporter    │                  │                         │
│  │ :9100            │                  │                         │
│  └──────────────────┘                  │                         │
│                                        │                         │
└───────────────────────┬────────────────┼─────────────────────────┘
                        │                │
                        ▼ HTTP :5005     ▼ /var/lib/rippled
               ┌─────────────────────────────────────┐
               │  rippled (External)                 │
               │  :5005 (HTTP Admin API)             │
               │  :6006 (WebSocket - not used)       │
               │  /var/lib/rippled (data directory)  │
               └─────────────────────────────────────┘
```

### Issues:
- ❌ Mixed deployment (Docker + filesystem)
- ❌ Manual Python environment setup required
- ❌ Dependency conflicts with host Python
- ❌ No isolation for collector service
- ❌ Harder to upgrade/rollback
- ❌ Only uses HTTP polling (high latency)
- ❌ 3-6 second latency for state changes
- ❌ High HTTP request overhead (42/min)
- ❌ Two databases to maintain
- ❌ Manual JSON parsing, no type safety
- ❌ Prometheus scrape adds 15s delay

---

## v3.0 Architecture: Event-Driven WebSocket + Selective Polling (Fully Containerized)

```
┌────────────────────────────────────────────────────────────────┐
│  Docker Containers (All Services)                              │
│                                                                │
│  ┌──────────────────┐         ┌────────────────────┐           │
│  │ Grafana          │         │ VictoriaMetrics    │           │
│  │ :3000            │◄────────│ :8428              │           │
│  └──────────────────┘         └────────────────────┘           │
│                                          ▲                     │
│                                          │ writes metrics      │
│  ┌───────────────────────────────────────┴──────────┐          │
│  │ Collector (Python app - xrpl-py)                 │          │
│  │                                                  │          │
│  │                                                  │          │
│  │ ┌─────────────────────┐  ┌─────────────────────┐ │          │
│  │ │ AsyncWebsocketClient│  │ AsyncJsonRpcClient  │ │          │
│  │ │ • ledger stream     │  │ • server_info (5s)  │ │          │
│  │ │ • server stream     │  │ • peers (60s)       │ │          │
│  │ │ • peer_status       │  │ • server_state (5m) │ │          │
│  │ │ • validations       │  │                     │ │          │
│  │ │ • consensus         │  │                     │ │          │
│  │ └─────────────────────┘  └─────────────────────┘ │          │
│  │                                                  │          │
│  │ Filesystem: Docker volume mount /rippled-data    │          │
│  │ • db size, nudb size (every 5m)                  │          │
│  └──────────┬──────────────────────┬────────────────┘          │
│             │                      │                           │
│  ┌──────────┴──────────┐   ┌───────┴─────────────┐             │
│  │ vmagent             │   │ Node Exporter       │             │
│  │ (scrapes :9103,     │──►│ :9103               │             │
│  │  :9102)             │   └─────────────────────┘             │
│  └─────────────────────┘             │                         │
│             │                        │                         │
│             │                   ┌────┴────────────────┐         │
│             └──────────────────►│ Uptime Exporter     │         │
│                                 │ :9102               │         │
│                                 │ • WebSocket uptime  │         │
│                                 │ • Formatted display │         │
│                                 └─────────────────────┘         │
│                                         │                       │
└──────────┬─────────────────────┬────────┴───────┬──────────────┘
           │                     │                │
           │ WebSocket :6006     │ HTTP :5005     │ WebSocket :6006
           ▼                     ▼                ▼
      ┌──────────────────────────────────────────────────┐
      │  rippled (External)                              │
      │  :6006 (WebSocket Admin API)                     │
      │  :5005 (HTTP Admin API)                          │
      │  /var/lib/rippled (data → /rippled-data in ctr)  │
      └──────────────────────────────────────────────────┘
```

### Benefits:
- ✅ Fully containerized (single docker compose up)
- ✅ No Python installation required on host
- ✅ Isolated dependencies per container
- ✅ Easy upgrades and rollbacks
- ✅ Consistent deployment across environments
- ✅ Better resource isolation and limits
- ✅ Real-time WebSocket streams (0s latency)
- ✅ Dual protocol support (WebSocket + HTTP)
- ✅ <100ms latency for events
- ✅ 92% fewer HTTP requests (3.2/min)
- ✅ Single database (VictoriaMetrics)
- ✅ xrpl-py type-safe classes
- ✅ Event-driven efficiency
