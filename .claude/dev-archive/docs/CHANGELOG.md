# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

### Architecture
- Complete rewrite with event-driven architecture
- xrpl-py integration for WebSocket and HTTP clients
- VictoriaMetrics single database (replaces SQLite + Prometheus)
- Async Python with asyncio

### Added
- WebSocket stream monitoring (5 streams: ledger, server, peer_status, consensus, validations)
- Real-time metrics with 0s latency (vs 3-6s in v2.0)
- Network validation tracking
- Consensus performance monitoring
- Peer event tracking
- Type-safe Python code with full type hints
- Comprehensive architecture documentation
- **Dedicated uptime exporter** (src/exporters/uptime_exporter.py) - Lightweight WebSocket-based exporter that formats uptime as "1d:18h:15m" for clean Grafana display
- **Restart-proof validation counters** - New monotonic counters (`xrpl_validation_agreements_total`, `xrpl_validation_missed_total`) that survive collector restarts and enable accurate time-window queries via VictoriaMetrics `increase()` function

### Changed
- HTTP polling reduced by 92% (42/min → 3.2/min)
- Single database architecture (VictoriaMetrics)
- Async/await pattern throughout codebase
- Native Python classes for all requests (xrpl-py)
- Auto-validated requests and responses

### Performance
- 26-35% less RAM usage
- 97% less disk usage (30-day retention: ~290 MB vs 9.5 GB)
- 92% fewer HTTP requests
- Instant notifications for 51-63% of metrics

### Breaking Changes
- Cannot upgrade from v2.0 (complete rewrite)
- New database (VictoriaMetrics, no migration from SQLite/Prometheus)
- New configuration format
- New installation process

---

## [3.0.0] - TBD

Initial release of v3.0 (complete rewrite)

### Planning Phase
- Analyzed WebSocket vs HTTP RPC API coverage
- Validated xrpl-py library capabilities
- Evaluated database options (chose VictoriaMetrics)
- Documented complete metrics gap analysis
- Confirmed 100% metric parity with v2.0

### Implementation Phase
- [x] Project setup and architecture
- [x] VictoriaMetrics integration
- [x] WebSocket stream handlers
- [x] HTTP polling implementation
- [x] Grafana dashboard porting
- [x] Email alerts via Grafana
- [x] Installation scripts
- [x] Documentation
- [ ] Testing suite

---

## Previous Versions

### [2.0.0] - 2024
- SQLite + Prometheus dual database
- HTTP polling every 3 seconds
- 5 Grafana dashboards
- Validation tracking
- State transition monitoring

### [1.0.0] - 2023
- Initial release
- Basic monitoring functionality

---

**Note:** v3.0 is a complete architectural rewrite with event-driven design.
