# XRPL Validator Dashboard - Metrics Components Comparison

This document provides a comprehensive comparison of the four metric-providing components in the XRPL validator dashboard.

## Architecture Overview

This architecture uses a **multi-layer approach** to metrics collection:
- **Collector** handles real-time WebSocket streams for sub-second event capture
- **State Exporter** provides a fast-path bypass to Grafana, avoiding VictoriaMetrics storage lag
- **Node Exporter** is the standard Prometheus system metrics exporter
- **vmagent** acts as the scraper/forwarder, pulling from exporters and pushing to VictoriaMetrics

---

## High-Level Comparison

| Aspect | **Collector** | **State Exporter** | **Node Exporter** | **vmagent** |
|--------|---------------|-------------------|-------------------|-------------|
| **Purpose** | Main orchestrator - WebSocket streams + HTTP polling | Real-time state bypass for Grafana | System-level metrics | Scraper & forwarder |
| **Data Source** | rippled WS + HTTP | rippled HTTP only | Host `/proc`, `/sys` | Scrapes other exporters |
| **Port** | 8090 (health only) | 9102 | 9100 | 8427 |
| **Update Latency** | 0-100ms (WS), 5s-5min (HTTP) | 1-5 seconds | 15 seconds | N/A (passes through) |
| **Writes To** | VictoriaMetrics directly | Grafana directly + scraped by vmagent | Scraped by vmagent | VictoriaMetrics |
| **Custom Code?** | Yes (`src/monitor/main.py`) | Yes (`src/exporters/state_exporter.py`) | No (official image) | No (official image) |

---

## Detailed Metrics by Component

### 1. Collector Metrics

**Source:** `src/monitor/main.py`

| Category | Metric | Description | Update Interval |
|----------|--------|-------------|-----------------|
| **State** | `xrpl_validator_state_value` | Numeric state (0-6) | Real-time (WS) |
| | `xrpl_time_in_current_state_seconds` | Time in current state | Real-time (WS) |
| | `xrpl_state_changes_total` | State transition counter | Real-time (WS) |
| **Ledger** | `xrpl_ledger_sequence` | Current ledger index | ~3-5s (WS) |
| | `xrpl_ledger_age_seconds` | Age of last validated ledger | ~3-5s (WS) |
| | `xrpl_base_fee_xrp` | Base transaction fee | ~3-5s (WS) |
| | `xrpl_reserve_base_xrp` | Account reserve | ~3-5s (WS) |
| | `xrpl_reserve_inc_xrp` | Owner reserve increment | ~3-5s (WS) |
| | `xrpl_transaction_rate` | Transactions per second | ~3-5s (WS) |
| | `xrpl_ledgers_closed_total` | Closed ledger counter | ~3-5s (WS) |
| **Validations** | `xrpl_validation_agreement_pct_1h` | Agreement % (1 hour) | Real-time (WS) |
| | `xrpl_validation_agreement_pct_24h` | Agreement % (24 hours) | Real-time (WS) |
| | `xrpl_validation_agreements_1h/24h` | Total agreements | Real-time (WS) |
| | `xrpl_validation_missed_1h/24h` | Missed validations | Real-time (WS) |
| | `xrpl_validations_total` | Total validations counter | Real-time (WS) |
| **Server** | `xrpl_peer_count` | Total peer connections | 60s (HTTP) |
| | `xrpl_peers_inbound/outbound` | Peer direction counts | 60s (HTTP) |
| | `xrpl_peers_insane` | Peers on wrong fork | 60s (HTTP) |
| | `xrpl_peer_latency_p90_ms` | P90 peer latency | 60s (HTTP) |
| | `xrpl_load_factor` | Server load multiplier | 5s (HTTP) |
| | `xrpl_io_latency_ms` | Disk I/O latency | 5s (HTTP) |
| | `xrpl_validation_quorum` | Validation quorum | 5s (HTTP) |
| | `xrpl_proposers` | Number of proposers | 5s (HTTP) |
| | `xrpl_validator_uptime_seconds` | rippled uptime | 5s (HTTP) |
| **Database** | `xrpl_ledger_db_bytes` | Ledger DB size | 5min (HTTP) |
| | `xrpl_ledger_nudb_bytes` | NuDB store size | 5min (HTTP) |
| **State Accounting** | `xrpl_state_accounting_duration_seconds` | Time per state | 5min (HTTP) |
| | `xrpl_state_accounting_transitions` | Transitions per state | 5min (HTTP) |
| **CPU** | `xrpl_rippled_cpu_percent` | CPU usage % | 5s |
| | `xrpl_rippled_cpu_cores` | Available CPU cores | 5s |
| **Health** | `xrpl_websocket_connected` | WS connection state | Real-time |
| | `xrpl_monitor_uptime_seconds` | Collector uptime | Continuous |

---

### 2. State Exporter Metrics

**Source:** `src/exporters/state_exporter.py`

| Category | Metric | Description | Update Interval |
|----------|--------|-------------|-----------------|
| **State** | `xrpl_state_realtime_value` | Numeric state (0-7) | 1-2s |
| | `xrpl_state_realtime{state="..."}` | Per-state gauge | 1-2s |
| | `xrpl_build_version_realtime` | rippled version | 1-2s |
| | `xrpl_pubkey_realtime` | Validator public key | 1-2s |
| **Ledger** | `xrpl_ledger_sequence_realtime` | Current ledger | 1-2s |
| | `xrpl_ledger_age_realtime` | Ledger age (seconds) | 1-2s |
| | `xrpl_base_fee_xrp_realtime` | Base fee (XRP) | 1-2s |
| | `xrpl_reserve_base_xrp_realtime` | Base reserve (XRP) | 1-2s |
| | `xrpl_reserve_inc_xrp_realtime` | Reserve increment (XRP) | 1-2s |
| **Server** | `xrpl_load_factor_realtime` | Load factor | 1-2s |
| | `xrpl_validation_quorum_realtime` | Validation quorum | 1-2s |
| | `xrpl_proposers_realtime` | Proposer count | 1-2s |
| | `xrpl_unl_expiry_days_realtime` | Days until UNL expires | 1-2s |
| **Peers** | `xrpl_peer_count_realtime` | Total peers | 5s |
| | `xrpl_peers_inbound_realtime` | Inbound peers | 5s |
| | `xrpl_peers_outbound_realtime` | Outbound peers | 5s |
| | `xrpl_peers_insane_realtime` | Insane peers | 5s |
| | `xrpl_peer_latency_p90_realtime` | P90 latency (ms) | 5s |

---

### 3. Node Exporter Metrics

**Source:** Official `prom/node-exporter:v1.10.2` image

| Category | Metric | Description |
|----------|--------|-------------|
| **CPU** | `node_cpu_seconds_total` | CPU time per core/mode |
| | `node_load1/5/15` | System load averages |
| **Memory** | `node_memory_MemTotal_bytes` | Total RAM |
| | `node_memory_MemAvailable_bytes` | Available RAM |
| | `node_memory_Cached_bytes` | Cached memory |
| | `node_memory_SwapTotal/Free_bytes` | Swap usage |
| **Disk** | `node_filesystem_size_bytes` | Filesystem size |
| | `node_filesystem_avail_bytes` | Available space |
| | `node_disk_read/written_bytes_total` | Disk I/O bytes |
| | `node_disk_reads/writes_completed_total` | Disk I/O operations |
| **Network** | `node_network_receive_bytes_total` | Bytes received |
| | `node_network_transmit_bytes_total` | Bytes transmitted |
| | `node_network_receive/transmit_packets_total` | Packet counts |
| **System** | `node_boot_time_seconds` | Boot timestamp |
| | `node_uname_info` | Kernel/OS info |

---

### 4. vmagent Scrape Configuration

**Source:** `config/vmagent/scrape.yml.template`

| Scrape Job | Target | Interval | Labels Added |
|------------|--------|----------|--------------|
| `node-exporter` | `:9100` | 15s | `instance=xrpl-validator, job=node` |
| `uptime-exporter` | `:9101` | 10s | `instance=validator, job=rippled-uptime` |
| `state-exporter` | `:9102` | 5s | `instance=validator, job=rippled-state` |

**Global labels applied to all metrics:** `cluster=xrpl-monitor-v3`, `env=production`

---

## Architecture Data Flow

```
┌─────────────────────────────────────────────────────────────────────┐
│                           rippled                                    │
│                    (WS :6006, HTTP :5005)                           │
└───────────┬──────────────────┬──────────────────┬───────────────────┘
            │                  │                  │
            ▼                  ▼                  ▼
    ┌───────────────┐  ┌───────────────┐  ┌───────────────┐
    │   Collector   │  │State Exporter │  │Uptime Exporter│
    │   (WS+HTTP)   │  │  (HTTP poll)  │  │  (WS poll)    │
    │    :8090      │  │    :9102      │  │    :9101      │
    └───────┬───────┘  └───────┬───────┘  └───────┬───────┘
            │                  │                  │
            │ Direct Write     │ Scraped         │ Scraped
            ▼                  ▼                  ▼
    ┌───────────────┐  ┌───────────────┐  ┌───────────────┐
    │VictoriaMetrics│  │    vmagent    │←─│ Node Exporter │
    │    :8428      │←─│    :8427      │  │    :9100      │
    └───────────────┘  └───────────────┘  └───────────────┘
            │                  │
            └────────┬─────────┘
                     ▼
              ┌───────────┐
              │  Grafana  │←──── Also queries State Exporter
              │   :3000   │      directly for real-time data
              └───────────┘
```

---

## Why Two Paths to VictoriaMetrics?

- **Collector writes directly** because it processes WebSocket streams in real-time - there's no `/metrics` endpoint to scrape
- **vmagent scrapes exporters** that expose standard Prometheus endpoints (`/metrics`)
- **State Exporter has dual purpose**: scraped by vmagent for storage, BUT also queried directly by Grafana via `/api/v1/query` to bypass the 20-30s VictoriaMetrics storage lag

---

## Metric Collection Layers

1. **Real-time WebSocket (0-100ms latency)** - Collector ingests ledger, server, validation events
2. **Fast HTTP Polling (5s)** - Collector & State Exporter poll server_info
3. **Medium HTTP Polling (60s)** - Collector & HTTPPoller poll peers
4. **Slow HTTP Polling (5min)** - Collector polls server_state for database sizes
5. **System Metrics (15s)** - Node Exporter provides CPU, disk, network data
6. **Real-time State Bypass** - State Exporter provides instant state/peers to Grafana (skips VictoriaMetrics)

---

*Document generated: December 2024*
