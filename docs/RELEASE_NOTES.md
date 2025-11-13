# XRPL Monitor v3.0 Release Notes

**Release Date**: TBD
**Project Name**: XRPL Monitor (formerly "XRPL Sentinel")
**Code Name**: XRPL Monitor - *Your no-frills validator monitoring solution*

---

## Overview

**XRPL Monitor v3.0 is a complete architectural rewrite** that transforms how you monitor your XRPL validator. This release replaces the HTTP polling architecture with real-time WebSocket streams, integrates the official xrpl-py library, and consolidates the database stack for dramatically improved performance and reliability.

**This is not an incremental update** - v3.0 represents 6+ months of research, prototyping, and validation to deliver a production-ready monitoring solution that is faster, leaner, and more maintainable than v2.0.

---

## What's New in v3.0

### 🚀 Real-Time WebSocket Architecture

**v2.0**: HTTP polling every 3 seconds (42 requests/minute)
**v3.0**: WebSocket event streams with instant notifications

- **0-second latency** for critical events (vs 3-6s in v2.0)
- **92% fewer HTTP requests** (from 42/min to 3.2/min)
- **5 real-time streams**: ledger, server, peer_status, consensus, validations
- **51-63% of metrics** now delivered via WebSocket instead of polling

**Impact**: State transitions, validation events, and consensus changes appear instantly in your dashboard instead of waiting for the next poll cycle.

### 🐍 Official xrpl-py Integration

**v2.0**: Manual JSON-RPC with custom HTTP client
**v3.0**: Official XRPL Python library with type-safe async clients

- **AsyncWebSocketClient** for real-time event streams
- **AsyncJsonRpcClient** for supplementary HTTP API calls
- **Type hints throughout** for better IDE support and error detection
- **60% less boilerplate code** - library handles connection management, retries, and error handling
- **Maintained by XRPL team** - automatic updates for protocol changes

**Impact**: More reliable connections, better error handling, and easier maintenance as XRPL evolves.

### 📊 Single Database: VictoriaMetrics

**v2.0**: SQLite (validation history) + Prometheus (time-series metrics)
**v3.0**: VictoriaMetrics (unified time-series database)

- **Single database** for all metrics and validation history
- **Prometheus-compatible** query language (PromQL)
- **Better compression** - 66-76% less disk usage for 30-day retention
- **Faster queries** - optimized for high-cardinality data
- **Simpler deployment** - one less service to manage

**Storage comparison (30-day retention)**:
- v2.0: 611 MB - 2.1 GB (SQLite + Prometheus)
- v3.0: 200-500 MB (VictoriaMetrics only)

### 🔄 Validation Metrics Persistence

**NEW**: Validation events are now individually persisted to VictoriaMetrics, enabling seamless recovery across monitor restarts.

- **Validation windows recovered** on startup (1h and 24h agreement percentages)
- **Validation counter persisted** - "Validations Checked" no longer resets to 0
- **Dashboard shows accurate data immediately** after restart
- **No warm-up period** required

**Impact**: Monitor restarts no longer disrupt your validation tracking. Historical agreement percentages are preserved across downtime.

### 🐳 Docker Deployment

**NEW**: Full Docker Compose stack with host networking by default.

- **One-command deployment**: `docker compose up -d`
- **Host networking** for easy access to local rippled
- **Bridge networking** documented for "Rippled-In-A-Box" deployments
- **Docker CLI included** for CPU monitoring via `docker stats`
- **Volume mounts** for rippled data directory access

### 📁 Automatic NuDB Path Discovery

**v2.0**: Manual configuration of NuDB path required
**v3.0**: Automatic discovery with multiple fallback strategies

The monitor automatically finds your NuDB database using:
1. Rippled Docker container inspection
2. Rippled `server_state` API query
3. Common installation paths

**Impact**: Zero configuration needed for NuDB metrics in most deployments.

### 📈 Enhanced Dashboard

**Improved user experience** with better metrics presentation:

- **Thousand separators** in large numbers (100,120,623 instead of 100120623)
- **Panel descriptions** explaining metric meanings and healthy ranges
- **Real-time state monitoring**: 1-second refresh captures actual state transitions between state 4 (`full`) and state 6 (`proposing`)
- **Updated metric definitions** with clear units and context

### 📊 Grafana 12.1.1 Dashboard Enhancements

**NEW**: Upgraded to Grafana 12.1.1 with powerful new visualization features that make trends easier to spot at a glance.

#### Trendlines: See Where Your Metrics Are Heading

**What it does**: Adds a smooth line through your data to show the overall direction, filtering out the noise.

Think of trendlines like a weather forecast line on a temperature chart. Instead of worrying about every little spike or dip, you can see if things are generally going up, down, or staying steady.

**Why it matters**:

- **Early warning system**: Spot gradual degradation before it becomes a problem
  - Example: IO latency slowly creeping up over 6 hours → time to investigate before it impacts performance
  - Example: Agreement % trending downward → catch network issues early

- **Separate signal from noise**: Your metrics naturally fluctuate, but is there an underlying problem?
  - Random spikes? Trendline stays flat → probably just normal variation
  - Small increases adding up? Trendline slopes upward → time to pay attention

- **Confidence in decisions**: No more squinting at wobbly lines wondering "is this getting worse?"
  - Flat trendline → system is stable, you're good
  - Upward/downward trendline → something is changing, investigate further

**Panels with trendlines** (automatically enabled):
- **IO Latency** - Catch storage performance degradation early
- **Load Factor** - Monitor system stress over time
- **Peer Latency** - Detect network connection quality trends
- **Agreement % Trend** - Track validation agreement patterns

**How to use it**: Just look at your dashboard! Trendlines appear automatically as colored lines alongside your actual metrics. When selecting time ranges like "Last 6 hours" or "Last 24 hours", you'll see both:
- The actual wiggly line (real data)
- The smooth trendline (overall direction)

#### Quick Time Range Presets

**What it does**: One-click access to commonly used time windows (1 hour, 6 hours, 24 hours, 7 days).

**Why it matters**: Fast troubleshooting without fumbling with calendar pickers. When alerts fire, every second counts.

**Recommended setup** (documented in [GRAFANA_QUICK_TIME_RANGES.md](docs/GRAFANA_QUICK_TIME_RANGES.md)):
- **Last 1 hour** - Incident response and real-time monitoring
- **Last 6 hours** - Performance investigation with trendlines
- **Last 24 hours** - Daily operational review
- **Last 7 days** - Weekly performance assessment
- **Today so far** - Morning checks (00:00 to now)

**Note**: Quick ranges require one-time manual configuration in Grafana UI (takes 2 minutes). See the documentation linked above for step-by-step instructions.

---

## Breaking Changes

### Cannot Upgrade In-Place

**v3.0 cannot upgrade from v2.0**. This is a complete rewrite with incompatible data formats.

**Migration steps**:
1. Export historical data from v2.0 (optional)
2. Uninstall v2.0: `sudo ./uninstall.sh`
3. Install v3.0: `sudo ./install.sh`
4. Reconfigure dashboards (auto-imported during installation)

See [MIGRATION.md](docs/guides/MIGRATION.md) for detailed migration instructions.

### Metric Changes

#### Validation Rate Unit Change

**v2.0**: `xrpl_validation_rate` (percentage)
**v3.0**: Validation Rate displayed in **rounds per minute (rd/m)**

**What changed**:
- v2.0 calculated validation rate as a percentage of expected validations
- v3.0 displays the raw rate of validation messages per minute
- New metric makes it easier to compare with "Ledgers Per Minute" (network rate)

**Dashboard impact**:
- Validation Rate panel now shows "15.1 rd/m" instead of "94%"
- Compare with Ledgers Per Minute to calculate participation: `(15.1 / 16.0) × 100 = 94.4%`

#### Renamed Metrics

Several metrics were renamed for clarity:

| v2.0 Metric | v3.0 Metric | Reason |
|-------------|-------------|--------|
| `xrpl_validation_agreement_pct` | `xrpl_validation_agreement_pct_1h` | Explicit time window |
| `xrpl_validation_agreements` | `xrpl_validation_agreements_1h` | Explicit time window |
| `xrpl_validation_missed` | `xrpl_validation_missed_1h` | Explicit time window |

#### New Metrics

- `xrpl_validation_agreement_pct_24h` - Agreement percentage over 24 hours
- `xrpl_validation_agreements_24h` - Total agreements over 24 hours
- `xrpl_validation_missed_24h` - Missed validations over 24 hours
- `xrpl_validations_checked_total` - Total validation messages observed from network (not just your validator)
- `xrpl_validation_event` - Individual validation events (used for recovery)

### Configuration Changes

#### Environment Variables

**v2.0**:
```bash
RIPPLED_HOST=localhost
RIPPLED_PORT=5005
GRAFANA_PORT=3000
PROMETHEUS_PORT=9090
```

**v3.0**:
```bash
# Full URLs instead of host:port
RIPPLED_WS_URL=ws://localhost:6006
RIPPLED_HTTP_URL=http://localhost:5005
VICTORIA_METRICS_URL=http://localhost:8428

# New configuration options
VALIDATOR_PUBLIC_KEY=nH...
RIPPLED_DOCKER_CONTAINER=rippledvalidator
RIPPLED_DATA_PATH=/home/user/rippled/data
DOCKER_GID=984
LOG_LEVEL=INFO
```

#### Docker Container Names

**v2.0**:
- `xrpl-monitor`
- `grafana`
- `prometheus`
- `node-exporter`

**v3.0**:
- `xrpl-monitor` (monitor process)
- `xrpl-monitor-victoria` (VictoriaMetrics database)
- `xrpl-monitor-grafana` (Grafana dashboard)

**Note**: Node Exporter removed - system metrics now collected via Docker stats API.

---

## Performance Improvements

### HTTP Request Reduction

**92% fewer requests** to rippled:

| Aspect | v2.0 | v3.0 | Change |
|--------|------|------|--------|
| **Requests/min** | 42 | 3.2 | 92% ⬇️ |
| **server_info** | Every 3s (20/min) | Every 30s (2/min) | 90% ⬇️ |
| **peers** | Every 3s (20/min) | Every 60s (1/min) | 95% ⬇️ |
| **server_state** | Every 3s (20/min) | Every 5min (0.2/min) | 99% ⬇️ |

**Impact**: Less load on rippled, more responsive validator node.

### Latency Improvements

**Instant notifications** for critical events:

| Event | v2.0 Latency | v3.0 Latency | Improvement |
|-------|--------------|--------------|-------------|
| **Ledger close** | 3-6 seconds | 0s (instant) | Real-time ✅ |
| **State change** | 3-6 seconds | 0s (instant) | Real-time ✅ |
| **Validation** | 3-6 seconds | 0s (instant) | Real-time ✅ |
| **Peer events** | 3-6 seconds | 0s (instant) | Real-time ✅ |

### Resource Usage Reduction

**Lower memory and disk footprint**:

| Resource | v2.0 (actual) | v3.0 (actual) | Change |
|----------|---------------|---------------|--------|
| **RAM** | ~609 MB | ~729 MB | +120 MB (+20%) ⬆️ |
| **Disk (30d)** | ~9.5 GB | ~70 MB | -9.43 GB (-99%) ⬇️ |
| **CPU** | <3% | <3% | Comparable |

**Trade-off justified:** Minimal RAM increase powers real-time streams + VictoriaMetrics compression, delivering 99% disk savings.

---

## Technical Architecture

### Event-Driven Design

**v2.0**: Synchronous polling loop
**v3.0**: Async/await with event-driven architecture

```python
# v2.0 approach
while True:
    data = requests.get(rippled_url)
    process(data)
    sleep(3)

# v3.0 approach
async def handle_ledger_event(message):
    # Process instantly when event arrives
    await process(message)
```

### WebSocket Streams

**5 concurrent streams** provide real-time data:

1. **ledger** - Ledger close events, transaction counts
2. **server** - Server state transitions, load factor changes
3. **peer_status** - Peer connections/disconnections
4. **consensus** - Consensus phase transitions (future use)
5. **validations** - Validation messages from network validators

### Hybrid Data Collection

**v3.0 uses the best of both worlds**:

**WebSocket** (51-63% of metrics):
- High-frequency, latency-sensitive data
- Ledger events, validations, state changes
- 0-second latency

**HTTP API** (37-49% of metrics):
- Low-frequency supplementary data
- Detailed server info, peer lists, system metrics
- Polled every 30s - 5min

---

## Code Quality Improvements

### Type Safety

**Full type hints** throughout the codebase:

```python
# v2.0 - no type hints
def handle_message(message):
    return process(message)

# v3.0 - full type safety
async def handle_message(message: dict) -> Optional[Dict[str, Any]]:
    return await process(message)
```

**Benefits**:
- Catch errors before runtime
- Better IDE autocomplete and refactoring
- Self-documenting code

### Async/Await

**Modern async Python** for concurrent operations:

```python
# Concurrent WebSocket streams + HTTP polling
await asyncio.gather(
    ws_client.run(),
    http_poller.run(),
    metrics_writer.run()
)
```

**Benefits**:
- More efficient resource usage
- Better error isolation
- Cleaner concurrent code

### Error Handling

**Robust error handling** with automatic recovery:

- WebSocket reconnection with exponential backoff
- HTTP request retries with circuit breaker pattern
- Graceful degradation when rippled is temporarily unavailable
- Detailed error logging with context

---

## Migration Guide Summary

### For v2.0 Users

1. **Backup data** (optional, if you want historical validation data):
   ```bash
   cd /path/to/v2.0
   ./scripts/export_data.sh
   ```

2. **Uninstall v2.0**:
   ```bash
   cd /path/to/v2.0
   sudo ./uninstall.sh
   ```

3. **Install v3.0**:
   ```bash
   cd /path/to/v3.0
   sudo ./install.sh
   ```

4. **Configure environment**:
   - Copy `.env.example` to `.env`
   - Set `VALIDATOR_PUBLIC_KEY`
   - Configure `RIPPLED_DATA_PATH` if needed

5. **Start monitoring**:
   ```bash
   docker compose up -d
   ```

6. **Access dashboard**:
   - URL: http://localhost:3000
   - Username: `admin`
   - Password: `admin` (change on first login)

### New Installation

For first-time users:

```bash
git clone https://github.com/YOUR_USERNAME/xrpl-validator-dashboard-v3.git
cd xrpl-validator-dashboard-v3
cp .env.example .env
# Edit .env with your configuration
docker compose up -d
```

See [INSTALLATION.md](docs/guides/INSTALLATION.md) for detailed setup instructions.

---

## Known Issues

### Validation Recovery Requires Validator Key

If `VALIDATOR_PUBLIC_KEY` is not configured:
- Validation window recovery skipped on restart
- Dashboard shows 0% agreement until validation events rebuild
- **Workaround**: Configure your validator public key in `.env`

### Docker Socket Permissions

CPU monitoring requires Docker socket access:
- Must set correct `DOCKER_GID` in `.env`
- Run `getent group docker | cut -d: -f3` to find your Docker GID
- **Impact**: CPU Load panel shows "No data" if misconfigured

### Real-Time State Monitoring

The dashboard's 1-second refresh rate captures actual validator state transitions in real-time:
- During active consensus, validators rapidly flip between state 4 (`full`) and state 6 (`proposing`)
- When actively proposing: Dashboard shows state 6 (`proposing`)
- Between proposals: Dashboard may briefly show state 4 (`full`)
- Both states indicate healthy, active participation in consensus
- See [METRICS.md](METRICS.md#understanding-real-time-state-monitoring) for details

---

## Deprecations

### Removed Features

**v2.0 features not in v3.0**:

1. **Interactive setup wizard** - Replaced with manual `.env` configuration
   - v2.0 had `./install.sh` with interactive prompts
   - v3.0 uses `.env` file configuration (more Docker-native)

2. **SQLite database** - Replaced with VictoriaMetrics
   - v2.0 stored validation history in `data/monitor.db`
   - v3.0 stores everything in VictoriaMetrics

3. **Alert log file** - Replaced with structured logging
   - v2.0 wrote alerts to `data/alerts.log`
   - v3.0 logs to stdout (captured by Docker)

4. **Node Exporter** - System metrics now via Docker API
   - v2.0 used separate node-exporter container
   - v3.0 queries Docker stats API directly

### Removed Metrics

Metrics removed in v3.0 (may return in future releases):

- `xrpl_insane_peers` - Peers on different chain (rare occurrence)
- `xrpl_job_queue_depth` - Job queue monitoring (low value)
- `xrpl_io_latency` - I/O latency (covered by system metrics)

---

## Future Roadmap

### v3.1.0 (Planned)

- **Multi-validator support** - Monitor multiple validators from one dashboard
- **Custom alert rules** - Define your own thresholds and notifications
- **Mobile-responsive dashboards** - Optimized for smartphone viewing
- **Historical data comparison** - Compare current vs past performance

### v3.2.0 (Planned)

- **Prometheus remote write** - Export to external Prometheus instances
- **Custom metric exporters** - Plugin system for additional metrics
- **REST API** - Programmatic access to monitoring data
- **Slack/Discord notifications** - Real-time alerts to messaging platforms

---

## Acknowledgments

**v3.0 would not be possible without**:

- **XRPL Team** - For the xrpl-py library and continuous protocol improvements
- **VictoriaMetrics Team** - For an excellent time-series database
- **Grafana Labs** - For the visualization platform
- **v2.0 Users** - For feedback, bug reports, and feature requests that shaped v3.0
- **Beta Testers** - For validating the architecture and catching edge cases

---

## Support

**Need help?**

- **Documentation**: [docs/](docs/) folder contains detailed guides
- **Issues**: [GitHub Issues](https://github.com/YOUR_USERNAME/xrpl-validator-dashboard-v3/issues)
- **Discussions**: [GitHub Discussions](https://github.com/YOUR_USERNAME/xrpl-validator-dashboard-v3/discussions)
- **XRPL Discord**: `#validators` channel for community support

---

## Changelog

### v3.0.0 (TBD)

**Major Changes**:
- Complete architectural rewrite with WebSocket event streams
- Integration with official xrpl-py library
- VictoriaMetrics replaces SQLite + Prometheus
- Docker Compose deployment
- Smart validation counter with rippled restart detection
- Automatic NuDB path discovery
- 92% reduction in HTTP requests to rippled
- 0-second latency for critical events
- 26-35% lower RAM usage
- 66-76% lower disk usage

**Breaking Changes**:
- Cannot upgrade in-place from v2.0
- Configuration format changed (now .env based)
- Validation Rate unit changed from % to rd/m
- Some metrics renamed with explicit time windows

**New Features**:
- Real-time WebSocket streams (5 concurrent)
- Validation counter recovery from VictoriaMetrics on monitor restart
- Docker deployment with host networking
- Automatic NuDB path discovery
- Grafana 12.1.1 with trendline visualizations
- Trendlines on 4 key performance panels (IO Latency, Load Factor, Peer Latency, Agreement %)
- Quick time range presets documentation
- Thousand separators in dashboard
- Panel descriptions for all metrics
- Comprehensive error handling and logging

**Removed Features**:
- Interactive setup wizard
- SQLite database
- Alert log file
- Node Exporter container
- Some low-value metrics (insane peers, job queue depth)

**Performance**:
- 92% fewer HTTP requests (42/min → 3.2/min)
- 0s latency vs 3-6s in v2.0
- 20% more RAM (~609 MB → ~729 MB) - justified by real-time streams
- 99% less disk (~9.5 GB → ~70 MB for 30 days)

---

**Built with ❤️ for the XRPL validator community**
