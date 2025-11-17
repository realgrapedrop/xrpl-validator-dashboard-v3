# XRPL Validator Dashboard - Project Context

## Project Overview

A comprehensive, self-contained monitoring dashboard for XRP Ledger (XRPL) validator nodes with automated setup wizard. This project provides real-time monitoring, historical analysis, and proactive alerting for XRPL validators with minimal overhead (~1% CPU, ~280 MB RAM).

**Purpose**: Enable XRPL validator operators to continuously monitor validator health, catch state transitions instantly, detect validation issues in real-time, and maintain 30-day metric history for troubleshooting.

**Key Features**:
- One-command setup via interactive wizard
- Real-time monitoring with 3-second polling
- Self-contained deployment (Grafana, Prometheus, metrics exporter)
- Pre-built Grafana dashboard with 40+ metrics
- Systemd integration for reliability
- Automatic state change and validation alerts

## Technology Stack

### Core Languages
- **Python 3.6+**: Main monitoring service and setup wizard
  - Standard library only (subprocess, sqlite3, json, datetime, logging)
  - Single external dependency: `prometheus-client>=0.19.0`

### Infrastructure
- **Docker & Docker Compose v2.0+**: Container orchestration
  - Grafana 11.2.0
  - Prometheus v2.54.1
  - Node Exporter v1.8.2
- **Systemd**: Service management for monitoring daemon

### Data Storage
- **SQLite**: Persistent local storage
  - Validation history tracking
  - State transition records
  - Historical metrics (30-day default)
  - Database location: `data/monitor.db`

- **Prometheus**: Time-series metrics database
  - 30-day retention period
  - 5-second scrape interval
  - In-memory + disk persistence
  - Volume: `prometheus_data`

### Monitoring & Visualization
- **Prometheus Client (Python)**: Metrics export library
  - Gauges for current values
  - Counters for cumulative totals
  - Info metrics for metadata
  - HTTP endpoint on port 9094 (default)

- **Grafana**: Dashboard and visualization
  - Pre-configured data source
  - Auto-imported dashboard
  - Port 3003 (default)
  - Volume: `grafana_data`

- **Node Exporter**: System metrics collector
  - CPU, memory, disk, network
  - Port 9102 (default)

### External Dependencies
- **rippled**: XRP Ledger validator (Docker or native)
  - Accessed via Docker exec commands (Docker mode)
  - Accessed via HTTP API at localhost:5005 (native mode)
  - Read-only operations only

## Architecture

### System Components

```
┌──────────────────────────────────────┐
│   XRPL Validator (rippled)           │
│   - Docker container OR native       │
│   - Admin API: localhost:5005        │
└──────────────────────────────────────┘
              │
              │ Docker exec OR HTTP API
              ▼
┌──────────────────────────────────────┐
│   Monitor Service (fast_poller.py)   │
│   - Systemd service                  │
│   - Polls every 3 seconds            │
│   - Dual storage: SQLite + Prom      │
│   - Port 9094: Metrics endpoint      │
└──────────────────────────────────────┘
              │
              │ HTTP scrape every 5s
              ▼
┌──────────────────────────────────────┐
│   Prometheus Container               │
│   - Port 9092: Query interface       │
│   - 30-day retention                 │
│   - Scrapes monitor + node-exporter  │
└──────────────────────────────────────┘
              │
              │ PromQL queries
              ▼
┌──────────────────────────────────────┐
│   Grafana Container                  │
│   - Port 3003: Web UI                │
│   - Pre-built dashboard              │
│   - Auto-provisioned datasource      │
└──────────────────────────────────────┘
```

### Data Flow

1. **Collection** (every 3 seconds):
   - `fast_poller.py` polls rippled API
   - Extracts 40+ metrics from server_info, peers, ledger data
   - Detects state transitions and validation events

2. **Storage** (dual-write):
   - **SQLite**: Persistent records for historical analysis
     - `validator_metrics`: Basic metrics (state, ledger, peers)
     - `state_transitions`: State change events with duration
     - `ledger_validations`: Per-ledger validation tracking
   - **Prometheus**: In-memory gauges/counters for real-time display
     - Updated via prometheus_client library
     - Exposed on HTTP /metrics endpoint

3. **Aggregation**:
   - Prometheus scrapes monitor endpoint (5s interval)
   - Prometheus scrapes node-exporter (system metrics)
   - 30-day time-series retention with compression

4. **Visualization**:
   - Grafana queries Prometheus via PromQL
   - Real-time dashboard updates (5s refresh)
   - Historical trend analysis (30-day range)

### Alert Flow

1. **Detection** (fast_poller.py):
   - State change detection (proposing → tracking)
   - Validation disagreement detection
   - Missed validation detection
   - API connectivity issues

2. **Alerting** (alerter.py):
   - Severity levels: INFO, WARNING, CRITICAL
   - Written to `data/alerts.log`
   - Displayed in systemd journal
   - Color-coded console output with emojis

3. **Optional Grafana Alerts**:
   - Configure via Grafana UI
   - Support for email, Slack, Discord, PagerDuty
   - Custom thresholds and conditions

## Key Components

### 1. Fast Poller (`src/collectors/fast_poller.py`)

**Purpose**: Main monitoring loop that polls validator and manages all data collection.

**Responsibilities**:
- Poll rippled API every 3 seconds (configurable)
- Track validator state transitions
- Monitor validation performance per ledger
- Update Prometheus metrics
- Write to SQLite database
- Trigger alerts on state changes
- Calculate derived metrics (TPS, P90 latency, etc.)

**Key Metrics Collected**:
- Validator state (proposing, full, tracking, syncing, etc.)
- Ledger sequence and age
- Peer counts (total, inbound, outbound, insane)
- Validation quorum and proposer count
- Load factor and I/O latency
- Consensus convergence time
- Transaction rate
- Database sizes

**State Tracking**:
- Maintains `last_state` and `state_entered_at` for duration calculation
- Records transitions to `state_transitions` table
- Sends alerts on state changes

### 2. Validation Tracker (`src/collectors/validation_tracker.py`)

**Purpose**: Track ledger-by-ledger validation participation and agreement.

**Responsibilities**:
- Determine if validator should have validated each ledger
- Check if validator actually submitted validation
- Verify validation agreement with network consensus
- Calculate 24-hour agreement rates
- Detect missed validations and disagreements
- Trigger alerts for validation issues

**Algorithm**:
```python
for ledger in new_ledgers:
    should_validate = (state == "proposing")
    did_validate = check_validations_api(ledger)
    agreed = (validation_hash == network_consensus_hash)

    db.write_ledger_validation(...)

    if should_validate and not did_validate:
        alerter.alert("Missed validation")
    if did_validate and not agreed:
        alerter.alert("Validation disagreement")
```

### 3. Prometheus Exporter (`src/exporters/prometheus_exporter.py`)

**Purpose**: Export metrics in Prometheus format via HTTP endpoint.

**Metric Types**:
- **Gauges**: Current values (state, ledger, peers, load)
- **Counters**: Cumulative totals (validations checked, state changes, errors)
- **Info**: Metadata (server version, validator pubkey)

**Endpoint**: `http://localhost:9094/metrics` (default)

**Example Metrics**:
```
xrpl_validator_state_value{} 6.0
xrpl_ledger_sequence{} 87654321
xrpl_peer_count{} 15
xrpl_validation_agreement_pct_24h{} 99.87
xrpl_state_changes_total{} 42
```

### 4. Database Layer (`src/storage/database.py`)

**Purpose**: SQLite persistence layer for historical data.

**Tables**:

1. **validator_metrics**: Basic metrics snapshot
   - Fields: timestamp, server_state, ledger_seq, peers, load_factor
   - Indexes: timestamp, ledger_seq
   - Retention: Indefinite (manual cleanup required)

2. **state_transitions**: State change events
   - Fields: timestamp, old_state, new_state, duration_in_old_state, ledger_seq, peers, load_factor
   - Indexes: timestamp, (old_state, new_state)
   - Use case: Analyze state stability over time

3. **ledger_validations**: Per-ledger validation tracking
   - Fields: timestamp, ledger_seq (UNIQUE), server_state, was_proposing, should_validate, did_validate, agreed, peers, load_factor
   - Indexes: timestamp, ledger_seq, (should_validate, did_validate)
   - Use case: Calculate agreement rates, detect missed validations

**Context Manager Pattern**:
```python
with self.get_connection() as conn:
    cursor = conn.cursor()
    cursor.execute(...)
    # Auto-commit on success, rollback on exception
```

### 5. Rippled API Client (`src/utils/rippled_api.py`)

**Purpose**: Interface to rippled validator via Docker exec or HTTP.

**Supported Modes**:
- **Docker mode**: `docker exec <container> rippled <command>`
- **Native mode**: HTTP POST to `http://localhost:5005` (future)

**Key Methods**:
- `get_server_state()`: Comprehensive server info (server_info)
- `get_peers()`: Peer list with latency details
- `get_ledger(seq)`: Ledger data by sequence
- `get_validations(seq)`: Validations for specific ledger
- `get_validator_info()`: Validator keys and configuration
- `get_fee()`: Fee info and current ledger size

**Error Handling**:
- Raises `RippledAPIError` on failures
- 10-second timeout per command
- JSON parsing validation

### 6. Alerter (`src/alerts/alerter.py`)

**Purpose**: Generate and log alerts for important events.

**Alert Types**:
1. **State Changes**:
   - CRITICAL: → disconnected, → syncing
   - WARNING: → tracking
   - INFO: → proposing

2. **Validation Issues**:
   - CRITICAL: Disagreement with network
   - WARNING: Missed validation

3. **Connectivity**:
   - CRITICAL: Validator unreachable

**Output**:
- File: `data/alerts.log`
- Systemd journal: `journalctl -u xrpl-validator-dashboard`
- Console: Color-coded with emojis

### 7. Setup Wizard (`setup.py`)

**Purpose**: Interactive setup wizard for one-command deployment.

**Checks**:
1. Prerequisites: Docker, Python, pip
2. Rippled container detection
3. Port availability (3003, 9092, 9094, 9102)
4. Python dependencies
5. Config file validation

**Actions**:
1. Detect rippled container name
2. Test rippled API connectivity
3. Generate `config.yaml`
4. Update `docker-compose.yml` with detected ports
5. Install Python dependencies
6. Optionally start services
7. Optionally install systemd service
8. Optionally import Grafana dashboard

**Smart Features**:
- Port conflict detection with suggestions
- Rippled mode detection (Docker vs native)
- Idempotent (safe to run multiple times)
- Graceful error handling with helpful messages

### 8. Configuration (`config.yaml`)

**Generated by setup wizard**:

```yaml
monitoring:
  poll_interval: 3                    # Seconds between polls
  rippled_mode: docker                # docker or native
  container_name: rippledvalidator    # Docker mode
  rippled_host: localhost             # Native mode
  rippled_port: 5005                  # Native mode

prometheus:
  enabled: true
  port: 9094
  host: 0.0.0.0

database:
  path: ./data/monitor.db

logging:
  level: INFO
  file: ./logs/monitor.log
```

### 9. Service Installation (`install-service.sh`)

**Purpose**: Install monitoring service as systemd daemon.

**Service Unit**:
- Name: `xrpl-validator-dashboard.service`
- Type: simple
- Restart: always
- Working directory: Project root
- ExecStart: `python3 src/collectors/fast_poller.py`

**Commands**:
```bash
sudo systemctl status xrpl-validator-dashboard
sudo systemctl restart xrpl-validator-dashboard
sudo journalctl -u xrpl-validator-dashboard -f
```

## Directory Structure

```
xrpl-validator-dashboard/
├── setup.py                      # Interactive setup wizard
├── cleanup.sh                    # Uninstall script
├── install-service.sh            # Systemd service installer
├── requirements.txt              # Python dependencies
├── config.yaml                   # Main configuration (generated)
├── docker-compose.yml            # Container definitions
│
├── src/                          # Python source code
│   ├── collectors/               # Data collection
│   │   ├── fast_poller.py        # Main monitoring loop (entry point)
│   │   └── validation_tracker.py # Validation tracking logic
│   ├── exporters/                # Metrics exporters
│   │   └── prometheus_exporter.py # Prometheus HTTP endpoint
│   ├── storage/                  # Persistence layer
│   │   └── database.py           # SQLite wrapper
│   ├── utils/                    # Utilities
│   │   ├── config.py             # Config file parser
│   │   └── rippled_api.py        # Rippled API client
│   └── alerts/                   # Alerting
│       └── alerter.py            # Alert handler
│
├── compose/                      # Docker configurations
│   ├── grafana/
│   │   ├── grafana.ini           # Grafana settings
│   │   ├── provisioning/
│   │   │   ├── datasources/      # Prometheus datasource config
│   │   │   └── dashboards/       # Dashboard auto-import config
│   │   └── custom.css            # Custom styling
│   └── prometheus/
│       ├── prometheus.yml        # Scrape configuration
│       ├── alert.rules.yml       # Alert rules
│       ├── recording.rules.yml   # Recording rules
│       └── rules/                # Additional rules
│
├── dashboards/                   # Grafana dashboard JSONs
│   └── generate_all_dashboards.py # Dashboard generator
│
├── data/                         # Runtime data (gitignored)
│   ├── monitor.db                # SQLite database
│   └── alerts.log                # Alert log file
│
├── logs/                         # Application logs (gitignored)
│   └── monitor.log               # Service log
│
└── .project/                     # Project metadata
    └── PROJECT.md                # This file
```

## Deployment Architecture

### Port Allocation (Defaults)

| Service | Internal | External | Purpose |
|---------|----------|----------|---------|
| Grafana | 3000 | 3003 | Dashboard UI |
| Prometheus | 9090 | 9092 | Metrics DB |
| Node Exporter | 9100 | 9102 | System metrics |
| XRPL Monitor | 9094 | 9094 | Validator metrics |

All ports are configurable via setup wizard with automatic conflict detection.

### Resource Limits

**Docker Containers**:
- **Grafana**: 0.5 CPU, 1GB RAM limit
- **Prometheus**: 1.0 CPU, 2GB RAM limit (GOMEMLIMIT)
- **Node Exporter**: 0.2 CPU, 128MB RAM limit

**Monitor Service**: ~0.3-0.5% CPU, ~50 MB RAM

**Total Overhead**: ~1% CPU, ~280 MB RAM, ~20 KB/s disk I/O

### Persistence

**Docker Volumes**:
- `prometheus_data`: Prometheus TSDB (30-day retention)
- `grafana_data`: Grafana dashboards, users, settings

**Local Files**:
- `data/monitor.db`: SQLite database (indefinite retention)
- `data/alerts.log`: Alert history
- `logs/monitor.log`: Service logs

## Development Notes

### Adding New Metrics

1. **Collect** in `fast_poller.py`:
   ```python
   new_metric = state_info.get('new_field', 0)
   ```

2. **Store** in `prometheus_exporter.py`:
   ```python
   self.new_metric = Gauge('xrpl_new_metric', 'Description')
   ```

3. **Update** in polling loop:
   ```python
   if self.prometheus:
       self.prometheus.update_new_metric(new_metric)
   ```

4. **Query** in Grafana:
   ```promql
   xrpl_new_metric{}
   ```

### Testing

**Manual Tests**:
- `tests/manual/test_api.py`: Rippled API connectivity
- `tests/manual/test_database.py`: SQLite operations
- `tests/manual/test_poller_5min.py`: 5-minute integration test

**Validation**:
```bash
# Check metrics endpoint
curl http://localhost:9094/metrics | grep xrpl

# Query database
sqlite3 data/monitor.db "SELECT COUNT(*) FROM validator_metrics;"

# Check service status
sudo systemctl status xrpl-validator-dashboard
```

### Customization Points

1. **Poll Interval**: `config.yaml → monitoring.poll_interval`
2. **Retention Period**: `docker-compose.yml → --storage.tsdb.retention.time`
3. **Alert Thresholds**: `src/alerts/alerter.py`
4. **Dashboard Panels**: Grafana UI → Export to `dashboards/`
5. **Scrape Interval**: `compose/prometheus/prometheus.yml`

## Git Commit Guidelines

### Commit Message Format

Use conventional commits for clear, semantic version history:

- `feat:` New features or functionality
- `fix:` Bug fixes
- `docs:` Documentation changes
- `refactor:` Code refactoring without behavior changes
- `test:` Adding or updating tests
- `chore:` Maintenance, dependencies, configuration
- `perf:` Performance improvements

**Examples**:
```
feat: add validation disagreement detection
fix: correct peer count calculation in fast_poller
docs: update installation instructions in README
refactor: extract database operations into separate module
chore: update prometheus-client to 0.20.0
```

### AI Attribution Policy

**CRITICAL - NO AI ATTRIBUTION IN COMMITS**

To maintain clean git history and proper project ownership:

- ❌ **DO NOT** include `Co-Authored-By: Claude <noreply@anthropic.com>`
- ❌ **DO NOT** add "🤖 Generated with Claude Code" or similar AI attribution
- ❌ **DO NOT** reference AI tools in commit message bodies
- ✅ **DO** attribute all commits solely to the project owner (Grapedrop)

**Why this matters**:
- Maintains professional git history
- Ensures clear project ownership
- Prevents GitHub contributor graph pollution
- Protects privacy and security
- GitHub caches contributor data aggressively (can take days/weeks to fix)

**AI tools like Claude Code are development aids** - use them freely for coding, debugging, and problem-solving. This `.project/PROJECT.md` file helps AI understand project context. Just don't add AI attribution to commits pushed to GitHub.

### Code Style

- Follow PEP 8 for Python code
- Use type hints where beneficial
- Write clear, self-documenting code with descriptive variable names
- Add comments for complex logic or non-obvious decisions
- Keep functions focused and single-purpose

### Testing Before Commits

- Test new features locally before committing
- Run manual tests in `tests/manual/` for affected components
- Verify metrics endpoint: `curl http://localhost:9094/metrics`
- Check systemd service status if modifying collector code
- Validate configuration changes don't break setup wizard

## Performance Characteristics

### Polling Overhead

- **3-second interval**: Captures state changes within 3-6 seconds
- **API call latency**: ~50-200ms per poll (Docker exec overhead)
- **Database writes**: ~10-20 KB/s sustained
- **Memory growth**: ~1-2 MB/day (SQLite)

### Scalability Limits

- **SQLite**: Millions of records supported, no cleanup implemented
- **Prometheus**: 30-day retention at 5s scrape = ~500k samples/metric
- **Dashboard**: 40+ panels, 5s refresh = manageable load

### Bottlenecks

1. **Docker exec latency**: Native HTTP mode would be 10x faster
2. **SQLite write contention**: Not an issue at 3s interval
3. **Prometheus scrape interval**: 5s minimum for dashboard responsiveness

## Security Considerations

### Access Control

- **Grafana**: Default admin/admin (prompt to change on first login)
- **Prometheus**: No authentication, localhost binding only
- **Monitor**: No authentication, 0.0.0.0 binding for container access

### Network Exposure

- All services bind to localhost by default
- Reverse proxy required for remote access
- No TLS/SSL configured

### Rippled Access

- **Docker mode**: Requires Docker socket access (sudo/docker group)
- **Native mode**: Requires rippled admin API access (localhost:5005)
- **Read-only**: No write operations to validator

### Data Privacy

- No external network calls
- All data stored locally
- Validator pubkey visible in metrics

## Operational Characteristics

### Startup Sequence

1. Docker Compose starts Prometheus, Grafana, Node Exporter
2. Grafana auto-provisions Prometheus datasource
3. Systemd starts `xrpl-validator-dashboard.service`
4. Monitor service polls rippled and begins metric export
5. Prometheus scrapes monitor endpoint
6. Dashboard displays data (24h panels populate after 5-10 min)

### Failure Modes

1. **Rippled unreachable**:
   - Alert: "Validator Unreachable" (after 2 failed attempts)
   - State: Changed to "unreachable"
   - Recovery: Automatic on rippled restart

2. **Database write failure**:
   - Error logged, polling continues
   - Prometheus metrics unaffected

3. **Prometheus down**:
   - Monitor continues collecting to SQLite
   - Metrics lost during downtime (no backfill)

4. **Grafana down**:
   - No impact on monitoring
   - Dashboard inaccessible

### Maintenance

**Regular**:
- Monitor systemd service status
- Check disk space for SQLite growth
- Review alerts.log for issues

**Periodic**:
- Update Docker images (docker compose pull)
- Backup SQLite database
- Clean old alert logs

**Optional**:
- Implement SQLite retention policy
- Export Grafana dashboards as backup
- Configure remote alerting (email, Slack)

## v3.0 Enhancements

This section documents all planned enhancements for v3.0, analyzed for feasibility, effort, and value. Each enhancement follows a consistent evaluation framework before implementation.

### Enhancement Status Legend
- **APPROVED-CRITICAL** - Must implement first (foundational architecture change)
- **APPROVED** - Decision made to implement
- **ANALYZING** - Currently evaluating pros/cons
- **DEFERRED** - Good idea, implement in future version
- **PENDING** - Not yet analyzed
- **REJECTED** - Decision made not to implement
- **OBSOLETE** - Superseded by another enhancement

---

## v3.0 Enhancement Priority Summary

**Revised based on VictoriaMetrics database decision (2025-11-09)**

### Implementation Order

1. **VictoriaMetrics Migration** [CRITICAL] - 12-18h
   - Replace SQLite + Prometheus with single VictoriaMetrics database
   - Simplifies architecture, reduces resources by 26-35% RAM, 66-76% disk
   - Makes all other enhancements simpler to implement

2. **WebSocket Multi-Stream Integration** [HIGH] - 22-30h
   - Replace HTTP polling with WebSocket streams for real-time events
   - Instant notifications, 90% fewer HTTP requests
   - Simpler to implement with single VictoriaMetrics database

3. **Native rippled HTTP API Support** [MEDIUM-HIGH] - 3-5h
   - Eliminate docker exec overhead (200ms → 10ms per call)
   - Simplifies codebase, better security
   - Quick win after WebSocket

4. **Email Alerts via Grafana** [HIGH] - 4-6h
   - Auto-provisioned SMTP alerts for critical events
   - Professional monitoring capability
   - Works cleanly with VictoriaMetrics datasource

**Total estimated effort:** 41-59 hours

### Why VictoriaMetrics First?

The decision to use VictoriaMetrics transforms v3.0 from "add features to dual-database system" to "rebuild on simpler, more efficient foundation":

- **Lower resources**: 100-150 MB RAM vs 180-230 MB (saves 30-80 MB)
- **Less disk**: 200-500 MB vs 611 MB - 2.1 GB (saves 66-76%)
- **Simpler code**: Single database write path instead of dual-write
- **Better foundation**: All subsequent features built on cleaner architecture
- **PromQL compatible**: Zero Grafana dashboard changes required

**Original plan** (obsolete): SQLite auto-purge → WebSocket → HTTP API → Alerts
**Revised plan**: VictoriaMetrics → WebSocket → HTTP API → Alerts

---

### 1. ~~SQLite Data Retention & Auto-Purge~~ [OBSOLETE]

**Status**: Superseded by Enhancement #1 (VictoriaMetrics Migration)

This enhancement is no longer needed because we're replacing SQLite + Prometheus with a single VictoriaMetrics database that has built-in retention management.

**Original intent**: Auto-delete old SQLite records after 30 days to prevent unlimited growth.

**Why obsolete**: VictoriaMetrics replaces both SQLite AND Prometheus, eliminating the dual-database architecture entirely. VictoriaMetrics has native retention configuration via `--retentionPeriod` flag.

See Enhancement #1 (VictoriaMetrics Migration) below for the replacement solution.

---

### 1. VictoriaMetrics Migration [APPROVED-CRITICAL]

**Category**: Architecture / Database
**Status**: Approved - Implement FIRST (Critical)
**Priority**: CRITICAL

#### What
Replace the dual-database architecture (SQLite + Prometheus) with a single VictoriaMetrics time-series database. VictoriaMetrics will store ALL metrics with built-in retention management (default: 30 days).

#### Why - The Problem
**Current dual-database architecture has multiple issues:**
- **Complexity**: Managing two separate databases (SQLite + Prometheus)
- **Higher resources**: Combined 180-230 MB RAM, 611 MB - 2.1 GB disk (30 days)
- **SQLite grows indefinitely**: No cleanup = 15 MB/day = 5.4 GB/year
- **Redundant data**: Both databases store overlapping metrics
- **Two retention policies**: Must configure and maintain separately
- **Two backups**: More complex backup/restore strategy

**VictoriaMetrics solves all of these problems with a single database.**

#### User Impact: HIGH (CRITICAL)

**Who this helps:**
- ALL v3.0 users (simpler architecture from day 1)
- Existing v2.0 users migrating to v3.0 (cleaner architecture)
- Users with limited resources (26-35% less RAM, 66-76% less disk)
- Users wanting long-term stability (no SQLite growth issues)

**Benefits:**
- **Simplified operations**: One database instead of two
- **Lower resources**: 100-150 MB RAM (vs 180-230 MB), 200-500 MB disk (vs 611 MB - 2.1 GB)
- **Better performance**: VictoriaMetrics optimized for time-series queries
- **Built-in retention**: Native `--retentionPeriod=30d` configuration
- **PromQL compatible**: All existing Grafana dashboards work without changes
- **Better compression**: 7x better than Prometheus

#### Technical Details

**Current Architecture (v2.0):**
```
Monitor → SQLite (detailed history) → 111 MB after 26 days
       → Prometheus (metrics) → 500 MB - 2 GB

Total: 2 databases, 611 MB - 2.1 GB, 180-230 MB RAM
```

**New Architecture (v3.0):**
```
Monitor → VictoriaMetrics (all metrics) → 200-500 MB

Total: 1 database, 200-500 MB, 100-150 MB RAM
```

**Docker Compose Changes:**

Replace Prometheus container with VictoriaMetrics:

```yaml
victoria-metrics:
  image: victoriametrics/victoria-metrics:v1.129.1
  container_name: xrpl-dashboard-victoria-metrics
  network_mode: host
  command:
    - '--storageDataPath=/victoria-metrics-data'
    - '--retentionPeriod=30d'
    - '--httpListenAddr=:8428'
  volumes:
    - victoria_data:/victoria-metrics-data
  restart: unless-stopped
```

**Monitor Integration:**

Update monitor to write to VictoriaMetrics instead of Prometheus metrics format:

```python
# Instead of prometheus_client
from victoriametrics import VictoriaMetrics

vm = VictoriaMetrics('http://localhost:8428')

# Write metrics
vm.write({
    'xrpl_server_state': 6,
    'xrpl_total_peers': 53,
    'xrpl_ledger_sequence': 85000000,
    # ... all metrics
})
```

**Grafana Datasource:**

Update from Prometheus to VictoriaMetrics (PromQL compatible):

```yaml
datasources:
  - name: VictoriaMetrics
    type: prometheus  # Uses Prometheus datasource type (PromQL compatible!)
    url: http://localhost:8428
    isDefault: true
```

**Configuration:**
```yaml
database:
  type: victoriametrics
  url: http://localhost:8428
  retention_days: 30  # Single retention setting
```

**Migration Path:**

For users upgrading from v2.0:
1. Export critical data from Prometheus (optional, for historical comparison)
2. Deploy VictoriaMetrics container
3. Update monitor configuration
4. Remove SQLite and Prometheus containers
5. Update Grafana datasource

**Data handled by VictoriaMetrics:**
- All real-time metrics (currently in Prometheus)
- All historical metrics (currently in SQLite)
- State transitions, validation events, peer events
- System metrics from Node Exporter

#### Implementation Complexity: MEDIUM

**Development Work (estimated 12-18 hours):**

1. Docker Compose changes (2-3h)
   - Add VictoriaMetrics container
   - Remove Prometheus container
   - Update volumes and ports
   - Test container startup

2. Monitor refactoring (4-6h)
   - Remove SQLite code (database.py)
   - Replace Prometheus client with VictoriaMetrics writer
   - Update all metric writes
   - Remove dual-write logic

3. Grafana integration (2-3h)
   - Update datasource configuration
   - Verify all dashboards work (PromQL compatible, should work unchanged)
   - Test queries

4. Configuration updates (1-2h)
   - Update config.yaml schema
   - Single retention_days setting
   - Validation

5. Migration script (1-2h)
   - Optional: Export Prometheus data
   - Script to help users upgrade from v2.0

6. Testing (2-3h)
   - Test metric collection
   - Test dashboard rendering
   - Test retention enforcement
   - Performance benchmarking

7. Documentation (1-2h)
   - Update architecture docs
   - Migration guide for v2.0 users
   - Configuration reference

#### Effort: 12-18 hours

#### Risk: LOW-MEDIUM

**Low risk factors:**
- PromQL compatibility = Grafana dashboards work unchanged
- VictoriaMetrics production-proven at scale
- Simpler architecture (removing complexity is safer)
- Single database reduces failure points

**Medium risk factors:**
- Major architecture change (dual-DB → single-DB)
- New dependency (VictoriaMetrics)
- Data migration considerations for v2.0 users

**Mitigations:**
- PromQL compatibility eliminates dashboard rewrite risk
- VictoriaMetrics is stable, mature project
- Comprehensive testing before release
- Clear migration documentation
- Optional Prometheus data export for historical comparison

#### Dependencies

**New:**
- VictoriaMetrics Docker image (~50 MB)
- VictoriaMetrics Python client library (optional, or use direct HTTP)

**Removed:**
- SQLite database code
- Prometheus container
- prometheus_client Python library

**Modified:**
- docker-compose.yml - Replace Prometheus with VictoriaMetrics
- src/collectors/fast_poller.py - Update metric writes
- src/storage/database.py - Remove (no longer needed!)
- compose/grafana/provisioning/datasources/ - Update datasource config
- config.yaml - Single retention_days setting

#### Decision Rationale
**APPROVED-CRITICAL - Implement FIRST**

This is the foundational change that simplifies everything:

**Architectural improvement:**
- Eliminates dual-database complexity
- Single retention policy
- Lower resources (26-35% less RAM, 66-76% less disk)
- Better performance (VictoriaMetrics optimized for time-series)

**Makes other enhancements easier:**
- WebSocket streams (#2): Only one database to write to
- Native HTTP API (#3): Simpler with one database
- Email alerts (#4): Single datasource for Grafana

**Low risk with high value:**
- PromQL compatibility = no dashboard rewrites
- Production-proven technology
- Removes complexity instead of adding it

**Priority order:** Do this FIRST, then implement other enhancements on cleaner architecture.

---

### 2. WebSocket Multi-Stream Integration [APPROVED]

**Category**: Architecture
**Status**: Approved - Implement After VictoriaMetrics Migration
**Priority**: High

#### What
Replace HTTP polling with WebSocket subscriptions to multiple rippled streams for real-time validator health monitoring. Hybrid approach: WebSocket streams for real-time events + minimal HTTP polling (30s+) for supplementary metrics.

#### Why
- Instant event notifications (0s lag vs 3s polling)
- 80-90% reduction in HTTP API calls
- Real-time validator health monitoring
- Never miss critical events (peer loss, state changes, consensus issues)
- Comprehensive network context (validation agreement, UNL health)

#### Streams Included

**1. `ledger` Stream** (Priority: HIGH)
- **Triggers:** Each ledger close (~3-5 seconds)
- **Data:** Ledger index/hash, txn count, fees, reserves, close time
- **Panels affected:** Current Ledger, Ledgers/Min, Transaction Rate, Ledger Age
- **Value:** Instant ledger updates (0s lag vs 3-6s)

**2. `peer_status` Stream** (Priority: HIGH)
- **Triggers:** Peer connect/disconnect events
- **Data:** Peer IP/port, connection state, type (inbound/outbound)
- **New panel:** "Peer Events Timeline" - Real-time peer connect/disconnect log
- **Value:** Instant peer loss alerts, connection stability tracking

**3. `server` Stream** (Priority: HIGH)
- **Triggers:** Server state changes (syncing → tracking → full → proposing)
- **Data:** State transitions, load factor changes
- **Panels affected:** Server State panel (instant updates)
- **Value:** Instant state change alerts (vs 3s polling delay)

**4. `consensus` Stream** (Priority: MEDIUM-HIGH)
- **Triggers:** Consensus phase changes per ledger
- **Data:** Consensus phase, proposal counts, round timing
- **New panel:** "Consensus Performance" - Round timing, proposals sent/received
- **Value:** Diagnose consensus delays, performance issues

**5. `validations` Stream** (Priority: MEDIUM)
- **Triggers:** Every validation message from network validators (~150-300 per ledger)
- **Data:** Validator pubkey, ledger validated, timestamp, full/partial flag, load fee
- **New panels (collapsible Grafana row, collapsed by default):**
  - "Validation Agreement" - Did THIS validator agree with network majority?
  - "UNL Health" - Track 35-40 UNL validators (active/offline status)
  - "Network Quorum Strength" - Validators per ledger graph (detect network degradation)
  - "Missing Validators Alert" - Which validators stopped validating recently
- **Value:**
  - Fork detection (THIS validator disagrees with majority)
  - Network context ("Is it just me or is the network down?")
  - UNL validator health monitoring
  - Validation timing comparison

#### User Impact: HIGH

**Core monitoring (always visible):**
- Instant ledger updates (ledger stream)
- Real-time peer events (peer_status stream)
- Instant state change alerts (server stream)
- Consensus performance tracking (consensus stream)

**Network context (collapsible section):**
- Validation agreement verification
- UNL validator health
- Network-wide issues vs local issues
- Fork detection

#### Technical Details

**Current (v2.0):**
- Every 3 seconds: HTTP poll server_info + peers → 40+ metrics
- End-to-end latency: 6-7s average, 13s worst case

**Proposed (v3.0):**
- WebSocket (persistent): Subscribe to 5 streams, instant event notifications
- HTTP Polling (30-60s): Supplementary metrics only (load_factor, validation_quorum, job queue)

**Data flow:**
```
WebSocket Subscriptions:
  ledger → Instant ledger metrics
  peer_status → Instant peer events
  server → Instant state changes
  consensus → Consensus performance
  validations → Network validation tracking (store last 1000 in SQLite)

HTTP Polling (30-60s):
  server_info → Supplementary metrics (load_factor, job queue, IO latency)
```

**Storage:**
- Validations: SQLite table (last 1000 validations, ~5 minutes history)
- UNL list: Config file or auto-detect from server_info
- Retention: 30 days (aligned with overall retention policy)

#### Implementation Complexity: MEDIUM-HIGH

**Development Work (estimated 22-30 hours):**
1. WebSocket client with multi-stream support (5-7h)
   - Connection management, reconnection logic
   - Subscribe to 5 streams
   - Message routing by stream type

2. Stream handlers (10-14h)
   - Ledger stream handler (2-3h)
   - Peer status handler (2-3h)
   - Server stream handler (1-2h)
   - Consensus stream handler (2-3h)
   - Validations stream handler (3-4h, includes SQLite storage, aggregation)

3. Hybrid architecture refactoring (2-3h)
   - Reduce HTTP polling to 30-60s
   - Separate WebSocket metrics from HTTP metrics

4. Grafana dashboards (3-4h)
   - Update existing panels (ledger, state)
   - New panels: Peer Events, Consensus Performance
   - New collapsible row: Network Validation Metrics (5 panels)

5. Testing (2-3h)
   - Test each stream
   - Test reconnection logic
   - Verify fallback to HTTP polling

6. Documentation (1-2h)

#### Effort: 22-30 hours

#### Risk: MEDIUM-HIGH
- WebSocket connection instability (5 streams = higher failure surface)
- Validations stream high volume (~150-300 messages per ledger)
- SQLite write performance (validations inserts)
- Complex message routing

**Mitigations:**
- Graceful fallback to full HTTP polling if WebSocket fails
- Validations stream optional (can disable via config)
- Batch SQLite inserts (every 10 validations)
- Per-stream error handling (one stream failure doesn't kill all)
- Comprehensive logging

#### Dependencies
**New:**
- websockets Python library (~1MB)
- rippled WebSocket API enabled
- SQLite table for validations storage

**Modified:**
- src/collectors/fast_poller.py - WebSocket integration
- src/storage/database.py - Add validations table
- Grafana dashboard JSON - New panels

#### Decision Rationale
**APPROVED - Implement After VictoriaMetrics Migration**

Transforms dashboard into comprehensive real-time validator monitoring:
- Instant alerts (peer loss, state changes, consensus issues)
- Network context (validation agreement, UNL health)
- Professional real-time monitoring with fallback safety

**Validations stream justification:**
- Detects forks (THIS validator disagrees with network)
- Answers: "Is it just me or is the network down?"
- UNL validator health critical for quorum understanding
- Collapsible UI keeps dashboard uncluttered

**Benefit of doing AFTER VictoriaMetrics:**
- Simpler: Only one database to write WebSocket events to
- Faster development: No dual-write logic needed
- Lower risk: Building on cleaner architecture

**Priority:** Implement AFTER VictoriaMetrics migration (simpler with single database)

#### Resource Impact Analysis

**Predicted v2.0 vs v3.0 comparison:**

| Metric | v2.0 (HTTP Polling) | v3.0 (WebSocket) | Change |
|--------|---------------------|------------------|--------|
| **Network Traffic** | ~40-80 KB/min | ~60-100 KB/min | +50% |
| **HTTP Requests** | 20/min (every 3s) | 2/min (every 30-60s) | -90% |
| **Messages/Events** | 20/min | 200-400/min | +10-20x |
| **Latency** | 3-6s (polling lag) | 0s (instant push) | Instant |
| **Monitor CPU** | 0.3-0.5% | 0.4-0.6% | +0.1-0.2% |
| **Monitor Memory** | 50-80 MB | 70-100 MB | +20-30 MB |
| **Connections** | None (stateless) | 1 persistent WebSocket | +1 |
| **rippled Load** | 20 API calls/min | 2 API calls/min + streams | -90% HTTP |
| **SQLite Storage** | Minimal | +2-5 MB (validations) | +2-5 MB |

**Trade-off assessment:** Slightly higher monitor resource usage (+20-30 MB RAM, +0.1% CPU) for 90% reduction in rippled HTTP load and instant event notifications.

**Validation plan:**
1. ✅ **v2.0 Baseline Captured** (2025-11-09 15:33 EST)
2. Implement v3.0 WebSocket enhancement
3. Re-measure and compare actual vs predicted
4. Update comparison table with actual measurements

#### v2.0 Baseline Measurements (Actual)

**Captured: 2025-11-09 15:33 EST**
**System: Production XRPL validator running systemd service (not Docker)**
**Uptime: 26 days**

| Metric | Measured Value | Notes |
|--------|----------------|-------|
| **Monitor CPU** | 0.1% | Current usage (ps aux) |
| **Monitor Memory (RSS)** | 30 MB | Actual process memory (ps aux) |
| **Monitor Memory (Total)** | 198 MB | Including shared libs (systemd) |
| **SQLite Database** | 111 MB | After 26 days of operation |
| **Polling Interval** | 3 seconds | 20 polls/minute |
| **API Calls** | 42/min | server_info: 20/min, fee: 20/min, peers: 2/min (every 30s) |
| **API Method** | Docker exec | container: rippledvalidator |
| **Latency (observed)** | 1-5 seconds | Ledger age from monitor logs |
| **Prometheus Port** | 9091 | Metrics endpoint active |
| **Deployment** | systemd | xrpl-monitor.service |

**Key observations:**
- v2.0 uses systemd service (not Docker container)
- Docker exec mode for rippled communication
- Lower memory usage than predicted (30 MB vs predicted 50-80 MB)
- 42 API calls/min (higher than predicted 20/min due to fee calls)
- Database grew to 111 MB over 26 days (~4.3 MB/day)

**Prediction accuracy check:**
- ❌ API calls: Actual 42/min vs predicted 20/min (+110% higher)
- ✅ CPU: Actual 0.1% vs predicted 0.3-0.5% (lower)
- ✅ Memory: Actual 30 MB vs predicted 50-80 MB (lower)
- ⚠️ Latency: Actual 1-5s vs predicted 3-6s (similar range)

---

### 3. Native rippled HTTP API Support [APPROVED]

**Category**: Architecture
**Status**: Approved - Implement After VictoriaMetrics & WebSocket
**Priority**: Medium-High

#### What
Always use rippled's native HTTP JSON-RPC API (port 5005) for all communications, eliminating `docker exec` overhead entirely. Works for both Docker and Native rippled installations.

#### Why
**Performance gains (10-40x faster):**
- Docker exec overhead: 50-200ms per call (includes process spawn, JSON serialization, container communication)
- HTTP API direct: 5-10ms per call (simple HTTP POST to localhost:5005)
- With 3-second polling: reduces latency from 200ms to 10ms per poll cycle

**Simpler architecture:**
- One code path instead of two (removes `_call_docker()` and `_call_http()` functions)
- No Docker socket access needed
- No special container permissions required
- Easier to test and debug (standard HTTP debugging tools)

**Better security:**
- No Docker socket access (eliminates host escalation risk)
- Standard HTTP API authentication (if needed)
- Audit trail through rippled's API logs

#### User Impact: HIGH

**Performance improvement:**
- 10-40x faster API response times (200ms → 10ms)
- More responsive dashboard updates
- Reduced CPU overhead (no Docker exec processes)

**Simplified configuration:**
- Single communication method for all installations
- No Docker-specific configuration needed
- Works consistently across Docker and Native setups

**User requirement:**
- Must expose rippled HTTP admin port (5005) on localhost
- Most users already have this configured
- Easy to document in installation guide

#### Technical Details

**Current (v2.0) - Dual Code Path:**
```python
if mode == 'docker':
    result = _call_docker(['docker', 'exec', 'rippled', 'rippled', 'server_info'])
    # 50-200ms overhead
else:
    result = _call_http('http://127.0.0.1:5005', {'method': 'server_info'})
    # 5-10ms
```

**Proposed (v3.0) - Single HTTP Path:**
```python
# Always use HTTP API
result = _call_http('http://127.0.0.1:5005', {'method': 'server_info'})
# 5-10ms for all installations
```

**Configuration:**
```yaml
rippled:
  api_url: http://127.0.0.1:5005  # Default admin endpoint
```

**rippled.cfg requirement (most users already have this):**
```ini
[port_rpc_admin_local]
port = 5005
ip = 127.0.0.1
admin = 127.0.0.1
protocol = http
```

#### Implementation Complexity: LOW

**Development Work (estimated 3-5 hours):**
1. Remove Docker exec code path (1h)
   - Delete `_call_docker()` function
   - Remove Docker socket dependencies
   - Simplify error handling

2. Update configuration (1h)
   - Replace mode: docker/native with api_url setting
   - Update config.yaml schema
   - Add validation

3. Update installer auto-detection (1h)
   - Detect rippled HTTP port (5005)
   - Generate correct config.yaml
   - Add validation step

4. Testing (1-2h)
   - Test with Docker rippled installations
   - Test with Native rippled installations
   - Verify error handling

5. Documentation (1h)
   - Update installation guide with port 5005 requirement
   - Add troubleshooting for port configuration
   - Update HOW_IT_WORKS.md

#### Effort: 3-5 hours

#### Risk: LOW-MEDIUM

**Low risk factors:**
- Simpler code (removing complexity)
- Well-tested HTTP API (production-proven)
- No new dependencies
- Easy to validate (curl test before install)

**Medium risk factor:**
- Users must expose port 5005 (configuration barrier)
- Breaking change from v2.0 (docker exec users must reconfigure)

**Mitigations:**
- Installer validates port 5005 is accessible before proceeding
- Clear documentation with step-by-step port configuration
- Error messages provide specific troubleshooting guidance

#### Dependencies

**Removed:**
- Docker socket access (/var/run/docker.sock)
- Docker exec permissions

**Required:**
- rippled HTTP admin API enabled on port 5005

#### Decision Rationale
**APPROVED - Implement After VictoriaMetrics & WebSocket**

Significant performance improvement with simpler code. Trade-off is users must expose port 5005, but:
- Most validators already have this configured
- Easy to document in installation guide
- One-time configuration during install
- Standard rippled setup (not unusual)

**Benefits justify the requirement:**
- 10-40x faster API calls (200ms → 10ms)
- Removes entire code path (simpler codebase)
- Better security (no Docker socket access)
- Easier to debug and test

**Priority:** Implement after VictoriaMetrics and WebSocket (lower complexity, quick win)

---

### 4. Email Alerts via Grafana Native Alerting [APPROVED]

**Category**: Features
**Status**: Approved - Implement After VictoriaMetrics, WebSocket, & HTTP API
**Priority**: High

#### What
Configure Grafana's built-in email alerting system to send notifications when critical validator events occur. Uses Grafana's native SMTP integration and provisioned alert rules.

#### Why
**Proactive monitoring:**
- Users notified immediately when problems occur (don't need to watch dashboard)
- Critical for production validator operations
- Catches issues even when user is away from computer

**Professional operations:**
- Industry-standard monitoring practice (alerts are expected)
- Faster incident response (notification → dashboard → resolution)
- Audit trail of alert events

**Better than custom implementation:**
- Uses Grafana's proven SMTP implementation (no code to maintain)
- Rich alerting features (grouping, silencing, escalation, mute timings)
- Professional email templates with graphs
- Works even if monitor crashes (Grafana queries Prometheus directly)

#### User Impact: HIGH

**Who this helps:**
- ALL validator operators running production nodes
- Users who can't monitor dashboard 24/7
- Teams with on-call rotation

**Alert scenarios:**
- Validator disconnected from network → immediate email
- Validator syncing (not proposing) → email after 2min
- Low peer count (<10) → email after 5min
- High load factor (>1000) → email after 10min
- Ledger age high (>30s) → email after 2min

#### Technical Details

**Existing Framework (v2.0):**
v2.0 already has the infrastructure in place:
- Prometheus alert rules file: `compose/prometheus/alert.rules.yml` (mounted into Prometheus)
- Grafana provisioning directory: `compose/grafana/provisioning/` (mounted into Grafana)
- Just needs actual alert rules + Grafana alerting provisioning

**Implementation:**

**1. SMTP Configuration**
Add to `docker-compose.yml` Grafana environment:
```yaml
grafana:
  environment:
    # Existing vars...

    # SMTP settings (from .env file)
    GF_SMTP_ENABLED: "true"
    GF_SMTP_HOST: "${ALERT_SMTP_HOST:-smtp.gmail.com:587}"
    GF_SMTP_USER: "${ALERT_EMAIL_USER}"
    GF_SMTP_PASSWORD: "${ALERT_EMAIL_PASSWORD}"
    GF_SMTP_FROM_ADDRESS: "${ALERT_EMAIL_USER}"
    GF_SMTP_FROM_NAME: "XRPL Validator Alert"
```

**2. Grafana Contact Point Provisioning**
Create `compose/grafana/provisioning/alerting/contact-points.yaml`:
```yaml
apiVersion: 1
contactPoints:
  - name: email-admin
    receivers:
      - uid: email-admin
        type: email
        settings:
          addresses: "${ALERT_EMAIL_TO}"
          singleEmail: false
```

**3. Grafana Alert Rules Provisioning**
Create `compose/grafana/provisioning/alerting/alert-rules.yaml`:
```yaml
apiVersion: 1
groups:
  - name: validator_critical
    interval: 30s
    rules:
      - uid: validator_disconnected
        title: Validator Disconnected
        condition: A
        data:
          - refId: A
            queryType: prometheus
            expr: xrpl_server_state == 0
        for: 0m
        annotations:
          summary: Validator has disconnected from network
          description: Server state is 0 (disconnected). Immediate attention required.
        labels:
          severity: critical

      - uid: validator_syncing
        title: Validator Not Proposing
        condition: A
        data:
          - refId: A
            queryType: prometheus
            expr: xrpl_server_state < 5
        for: 2m
        annotations:
          summary: Validator is syncing or tracking (not proposing)
        labels:
          severity: warning

      - uid: low_peers
        title: Low Peer Count
        condition: A
        data:
          - refId: A
            queryType: prometheus
            expr: xrpl_total_peers < 10
        for: 5m
        annotations:
          summary: Peer count below 10
        labels:
          severity: warning

      - uid: high_load_factor
        title: High Load Factor
        condition: A
        data:
          - refId: A
            queryType: prometheus
            expr: xrpl_load_factor > 1000
        for: 10m
        annotations:
          summary: Load factor above 1000 for 10 minutes
        labels:
          severity: warning
```

**4. Notification Policy Provisioning**
Create `compose/grafana/provisioning/alerting/notification-policies.yaml`:
```yaml
apiVersion: 1
policies:
  - receiver: email-admin
    group_by: ['alertname']
    group_wait: 30s
    group_interval: 5m
    repeat_interval: 4h
```

**5. Installer Integration**
Update `install.sh` to prompt for email settings:
```bash
# Optional: Configure email alerts
read -p "Configure email alerts? (y/n): " configure_alerts
if [[ "$configure_alerts" == "y" ]]; then
    read -p "Email address for alerts: " alert_email
    read -p "SMTP server (smtp.gmail.com:587): " smtp_host
    smtp_host=${smtp_host:-smtp.gmail.com:587}
    read -p "SMTP username: " smtp_user
    read -sp "SMTP password: " smtp_password
    echo

    # Write to .env file
    cat >> .env <<EOF
ALERT_SMTP_HOST=$smtp_host
ALERT_EMAIL_USER=$smtp_user
ALERT_EMAIL_PASSWORD=$smtp_password
ALERT_EMAIL_TO=$alert_email
EOF
fi
```

**6. Email Template**
Grafana automatically includes:
- Alert title and severity
- Alert annotations (summary, description)
- Graph of metric triggering alert
- Link to dashboard
- Timestamp

Example email:
```
Subject: [CRITICAL] Validator Disconnected

Alert: Validator Disconnected
Severity: critical
Time: 2025-11-09 14:23:15 UTC

Summary: Validator has disconnected from network
Description: Server state is 0 (disconnected). Immediate attention required.

[Graph showing xrpl_server_state over time]

View Dashboard: http://localhost:3003/d/xrpl-validator
```

#### Implementation Complexity: LOW

**Development Work (estimated 4-6 hours):**
1. Create Grafana alerting provisioning files (2-3h)
   - Contact points YAML
   - Alert rules YAML (5-10 common rules)
   - Notification policies YAML

2. Update docker-compose.yml with SMTP env vars (30min)

3. Update installer to prompt for email settings (1h)
   - Interactive prompts
   - Write to .env file
   - Validate SMTP connection

4. Testing with Gmail/SendGrid (1-2h)
   - Test each alert rule
   - Verify email delivery
   - Check grouping and rate limiting

5. Documentation (1h)
   - Installation guide (email setup section)
   - Troubleshooting (Gmail app passwords, etc)
   - Example alert rules

#### Effort: 4-6 hours

#### Risk: LOW

**Why low risk:**
- No code changes to monitoring components
- Uses Grafana's built-in, proven SMTP implementation
- Provisioning is declarative (easy to test, version control)
- Alert evaluation separate from monitoring (doesn't affect metrics collection)
- Users can disable alerts entirely (optional feature)

**Failure modes:**
- SMTP misconfiguration → alerts logged but not emailed (monitoring continues)
- Bad alert rule → false positives (easily adjusted via YAML)
- Grafana down → monitoring still works (only alerting affected)

#### Dependencies

**Existing (v2.0):**
- Prometheus alert.rules.yml infrastructure ✅
- Grafana provisioning directory ✅
- Grafana 11.2.0 with native alerting ✅

**New:**
- User's SMTP credentials (Gmail app password, SendGrid API key, etc)
- Three new provisioning YAML files

**No new Python dependencies or code changes required**

#### Decision Rationale
**APPROVED - Implement After Native HTTP API**

Transforms dashboard from reactive (manual monitoring) to proactive (automatic alerts). Critical for production operations.

**Why this approach wins:**
- Leverages Grafana's proven alerting (no custom code to maintain)
- v2.0 already has infrastructure in place (alert.rules.yml, provisioning)
- Low effort (4-6h), low risk
- Professional feature users expect
- Works even if monitor crashes (Grafana queries Prometheus directly)

**User benefit:**
- Sleep peacefully knowing they'll be emailed if validator has issues
- Faster incident response (notification → dashboard → fix)
- Standard practice for production monitoring

**Priority:** Implement after Native HTTP API (quick high-value feature after performance improvements)

---

## Future Enhancements (v4.0+)

This section captures enhancement ideas for future consideration. These are **not planned for v3.0** but are documented for potential implementation in v4.0 or later.

**Status:** Back burner / Future consideration
**Priority:** To be determined based on v3.0 user feedback

---

### A. Validator Health Score [DEFERRED]

**Category:** Features / UX
**Status:** Future consideration
**Effort:** 8-12 hours
**Risk:** LOW

**What:**
Single A-F grade showing overall validator health based on multiple weighted factors.

**Why:**
- Quick answer to "How is my validator doing?"
- Non-technical stakeholders can understand single metric
- Trend over time shows improving/degrading health
- Gamification encourages best practices
- Executive summary for multi-validator operators

**How it works:**
```
Health Score = weighted average of:
- Uptime (30%): % time in "proposing" state (last 30 days)
- Agreement (25%): % validation agreement with network
- Peer Stability (20%): Low peer churn, consistent peer count
- Performance (15%): Low load factor, good consensus time
- Network Participation (10%): Consistent validation rate
```

**Grades:**
- A (90-100): Excellent - production-ready validator
- B (80-89): Good - minor optimization opportunities
- C (70-79): Fair - needs attention
- D (60-69): Poor - significant issues
- F (<60): Critical - validator not operational

**Dashboard Features:**
- Large health score display (e.g., "Health: A- (92/100)")
- Breakdown by category with individual scores
- 30-day trend graph
- Actionable suggestions to improve score
- Historical score tracking

**Dependencies:** VictoriaMetrics (historical data), WebSocket (#2 for validation agreement)

**Recommendation:** Implement after v3.0 core enhancements stable

---

### B. Automated Troubleshooting Assistant [DEFERRED]

**Category:** Features / Operations
**Status:** Future consideration
**Effort:** 10-15 hours
**Risk:** LOW

**What:**
Context-aware help system that suggests fixes when problems are detected.

**Why:**
- Faster incident resolution (self-service troubleshooting)
- Helps less experienced operators
- Reduces support requests
- Documents common issues and solutions
- Educational (explains why problems occur)

**Example Scenarios:**

**1. State = "syncing" for >10 minutes**
```
⚠️ Validator has been syncing for 12 minutes

Likely causes:
1. Network connectivity issues (check firewall, peer port 51235)
2. Disk I/O bottleneck (check disk latency panel)
3. Insufficient resources (check CPU/RAM panels)

Suggested actions:
→ Check rippled logs: docker logs rippled | tail -100
→ Check peer connections: rippled peers
→ Verify disk performance: iostat -x 1 5

Related docs: [Validator not proposing troubleshooting guide]
Auto-fix available: Restart rippled (use with caution)
```

**2. Peers < 10 for >5 minutes**
```
⚠️ Low peer count (7 peers, recommended: 30-50)

Likely causes:
1. Firewall blocking port 51235
2. Network connectivity issues
3. rippled.cfg peer configuration incomplete

Suggested actions:
→ Check firewall: sudo ufw status | grep 51235
→ Test connectivity: nc -zv validator.xrpl.org 51235
→ Check peer config: grep -A 10 "\[ips\]" /etc/rippled/rippled.cfg

Auto-diagnosis: Run connectivity test
```

**Features:**
- Pattern matching on metrics and state
- Contextual suggestions based on specific conditions
- Links to documentation
- Copy-paste commands for quick troubleshooting
- Optional auto-diagnosis tools (read-only checks)
- Learning from common support tickets

**Dependencies:** None (works with current architecture)

**Recommendation:** High value for user experience, implement in v4.0

---

### C. Backup & Disaster Recovery [DEFERRED]

**Category:** Operations / Reliability
**Status:** Future consideration
**Effort:** 6-8 hours
**Risk:** LOW

**What:**
Automated backups of VictoriaMetrics data and configuration with one-click restore.

**Why:**
- Protect against data loss (hardware failure, accidental deletion)
- Easy migration to new servers
- Disaster recovery capability
- Professional operations standard
- Compliance requirements for some organizations

**Features:**

**1. Automated VictoriaMetrics snapshots**
- Daily snapshots at 3 AM (configurable)
- Keep last 7 snapshots (configurable retention)
- Stored in `/opt/xrpl-dashboard/backups/`
- Incremental snapshots for efficiency

**2. Configuration backup**
- Backs up: config.yaml, docker-compose.yml, Grafana dashboards
- Version controlled (git-friendly format)
- Timestamp-based versioning

**3. One-click restore**
```bash
./restore.sh 2025-11-09
# Restores VictoriaMetrics data and config from specified date
```

**4. Optional remote backup**
- Upload to S3, Google Cloud Storage, or rsync to remote server
- Encrypted backups for sensitive data
- Bandwidth throttling for large backups
- Retention policies (keep daily for 7 days, weekly for 4 weeks, monthly for 12 months)

**5. Backup health monitoring**
- Dashboard panel showing last backup time
- Alerts if backup fails
- Backup size tracking

**Dependencies:** VictoriaMetrics (has native snapshot API)

**Recommendation:** Important for production use, consider for v4.0

---

### D. Network Context Panel [DEFERRED]

**Category:** Features / UX
**Status:** Future consideration
**Effort:** 5-8 hours
**Risk:** LOW

**What:**
"Is it just me or is the network having issues?" dashboard panel that distinguishes local vs network-wide problems.

**Why:**
- Faster troubleshooting (don't waste time on network-wide issues)
- Network health awareness
- Better incident response (escalate vs fix locally)
- Reduces unnecessary support tickets

**Features:**

**1. Compare to Network Average:**
```
Your Validator vs Network Average
- Ledgers/min: 12.5 (network avg: 12.3) ✅ Normal
- Validation agreement: 98.2% (network avg: 98.5%) ✅ Normal
- Active UNL validators: 34/35 ⚠️ (1 offline)
- Average peer count: 42 (network avg: 38) ✅ Good
```

**2. Network-Wide Issues Detected:**
```
🔴 Network degradation detected
- 8/35 UNL validators offline (23% of network)
- Network consensus: 76% (below 80% threshold)
- Ledger close time: 8.2s (normal: 3-4s)
- Your validator: HEALTHY (local issue ruled out)

This is a NETWORK issue, not specific to your validator.
Action: Monitor network status, no local action needed.
External: https://xrpl.org/network-status
```

**3. Network Health History:**
- 30-day network health graph
- Correlate local issues with network events
- Historical network degradation events

**Dependencies:** WebSocket validations stream (#2), UNL validator tracking

**Recommendation:** Medium value, consider for v4.0 after WebSocket implemented

---

### E. Configuration Validator & Security Audit [DEFERRED]

**Category:** Security / Operations
**Status:** Future consideration
**Effort:** 8-12 hours
**Risk:** LOW

**What:**
Analyze rippled.cfg for best practices, security issues, and performance optimization opportunities.

**Why:**
- Catch misconfigurations early (before they cause problems)
- Security hardening (prevent common vulnerabilities)
- Performance optimization (suggest improvements)
- Educational (explains why settings matter)
- Compliance checking (verify production readiness)

**Checks:**

**1. Security Audit:**
- ❌ Admin ports exposed to public internet (critical)
- ⚠️ No SSL/TLS configured for admin API
- ✅ Proper firewall rules detected
- ⚠️ Using example/default configurations
- ❌ Weak permissions on config files

**2. Performance Analysis:**
- ⚠️ node_size = "small" (recommend "medium" or "large" for production)
- ❌ online_delete = 0 (disk will grow unbounded, recommend 2000)
- ✅ Appropriate cache_mb for available RAM (2048 MB for 32 GB system)
- ⚠️ io_threads = 2 (recommend 4-8 for SSD/NVMe)

**3. Best Practices:**
- ✅ Using recommended validators.txt from XRPL Foundation
- ⚠️ Only 5 peers in [ips] section (recommend 10+)
- ✅ SNTP servers configured correctly
- ❌ [fetch_depth] not set (recommend "full" for validators)

**4. Resource Optimization:**
- Disk type detected: SSD → recommend io_threads=4-8
- RAM detected: 32 GB → recommend cache_mb=2048, node_size=large
- CPU cores detected: 8 → recommend network_threads=4

**Dashboard:**
```
Configuration Health Score: B (85/100)

✅ 12 checks passed
⚠️ 3 warnings (performance impact)
❌ 1 critical issue (security risk)

Critical Issues:
- Admin API exposed on 0.0.0.0 (should be 127.0.0.1)
  Risk: Unauthorized access to admin commands
  Fix: Change [port_rpc_admin_local] ip to 127.0.0.1
  Auto-fix: Update config and restart rippled

Warnings:
- online_delete not set (disk growth unbounded)
  Risk: Disk full after ~6-12 months
  Fix: Add online_delete=2000 to [node_db]
  Auto-fix: Update config and restart rippled
```

**Features:**
- Read-only analysis (safe, no changes made)
- Severity scoring (critical, warning, info)
- Auto-fix suggestions (with preview)
- Explanation of each check
- Historical audit reports

**Dependencies:** None (reads rippled.cfg)

**Recommendation:** Good security feature, consider for v4.0

---

## Future Enhancement Summary

| Enhancement | Value | Effort | Dependencies | Recommended Version |
|-------------|-------|--------|--------------|---------------------|
| **A. Health Score** | HIGH | 8-12h | VictoriaMetrics, WebSocket | v4.0 |
| **B. Troubleshooting Assistant** | HIGH | 10-15h | None | v4.0 |
| **C. Backup & Recovery** | HIGH | 6-8h | VictoriaMetrics | v4.0 |
| **D. Network Context Panel** | MEDIUM | 5-8h | WebSocket validations | v4.0 |
| **E. Config Validator** | MEDIUM | 8-12h | None | v4.0 |

**Total effort (all future enhancements):** 37-55 hours

**Decision:** Focus v3.0 on foundational improvements (VictoriaMetrics, WebSocket, HTTP API, Email Alerts). Evaluate future enhancements based on v3.0 user feedback and demand.

---

## Additional XRPL API Methods Reference

This section documents XRPL API methods that could enhance future versions of the dashboard. The rippled HTTP/WebSocket API provides extensive capabilities beyond what's currently used.

### Currently Used Methods

**Primary monitoring (called every 3 seconds):**
- `server_info` - Server state, peers, load_factor, ledger, validation_quorum, proposers
- `peers` - Detailed peer connection information
- `fee` - Current fee levels and ledger size

**Implemented but unused:**
- `validator_list_sites` - UNL (Unique Node List) information
- `validations` - Validation messages for specific ledgers
- `validator_info` - This validator's published keys and manifest
- `ledger` - Detailed ledger information with transactions
- `tx_history` - Recent transaction history

### High-Value Methods Not Yet Leveraged

#### 1. `consensus_info` - Real-time Consensus Performance

**What it provides:**
- Proposal counts sent/received per consensus round
- Consensus timing (how long each round takes)
- Current consensus phase (establish, accepted, etc)
- Disagreement tracking

**Potential dashboard use:**
- New panel: "Consensus Performance"
  - Average consensus round time (gauge)
  - Proposals sent/received per round (graph)
  - Consensus phase transitions (state diagram)
- Alert on consensus taking >5 seconds (network issues)

**Implementation effort:** 3-4 hours
- Add `get_consensus_info()` to API client
- New Prometheus metrics (consensus_round_time, proposals_sent, proposals_received)
- Grafana panel configuration

**Value:** MEDIUM - Useful for validators diagnosing consensus issues

---

#### 2. `ledger_current` - Faster Ledger Sequence Queries

**What it provides:**
- Current working ledger sequence (not yet validated)
- Minimal response (faster than server_info)

**Potential dashboard use:**
- Fallback for WebSocket stream failures
- Reduce server_info polling frequency (use this for ledger seq only)
- Detect ledger progression issues faster

**Implementation effort:** 1-2 hours
- Add `get_ledger_current()` to API client
- Hybrid polling: ledger_current every 3s, server_info every 10s

**Value:** LOW-MEDIUM - Performance optimization, useful if WebSocket unreliable

---

#### 3. `feature` - Amendment Tracking

**What it provides:**
- Active amendments on the network
- Amendment voting status (enabled, majority, vetoed)
- Validator's vote on each amendment

**Potential dashboard use:**
- New panel: "Network Amendments"
  - List of amendments gaining majority (warning)
  - This validator's voting status
  - Time until activation
- Alert when amendment reaches >80% support (upcoming activation)

**Implementation effort:** 4-6 hours
- Add `get_feature()` to API client
- Amendment state tracking in SQLite
- Grafana table panel showing amendments

**Value:** MEDIUM - Important for validators to track network upgrades

---

#### 4. `manifest` - Validator Ephemeral Key Tracking

**What it provides:**
- Validator's master and ephemeral keys
- Manifest sequence number
- Key rotation history

**Potential dashboard use:**
- New panel: "Validator Keys"
  - Current ephemeral key pubkey
  - Manifest sequence (increments on rotation)
  - Days since last rotation
- Alert if manifest sequence hasn't changed in >90 days (recommend rotation)

**Implementation effort:** 2-3 hours
- Add `get_manifest()` to API client
- Track manifest_seq in SQLite
- Simple Grafana stat panel

**Value:** LOW-MEDIUM - Operational hygiene for validators

---

#### 5. `peer_reservations` - Reserved Peer Slots

**What it provides:**
- List of reserved peer IP addresses
- Whether each reservation is currently connected

**Potential dashboard use:**
- New panel: "Reserved Peers"
  - Table showing reserved IPs and connection status
  - Alert if reserved peer offline >10 minutes
- Useful for validators with explicit peering agreements

**Implementation effort:** 2-3 hours
- Add `get_peer_reservations()` to API client
- Grafana table panel

**Value:** LOW - Only useful for validators with reserved peers

---

#### 6. `ledger` (with transactions) - Transaction Analysis

**What it provides:**
- Full ledger contents including all transactions
- Transaction metadata (fee charged, result)
- Account state changes

**Potential dashboard use:**
- New panel: "Recent Transactions"
  - Top transaction types in recent ledgers
  - Failed transaction rate (tesSUCCESS vs others)
  - Average fee per transaction type
- Network health indicator (high failure rate = issues)

**Implementation effort:** 6-8 hours
- Parse transaction types from ledgers
- Aggregate transaction statistics
- Grafana panels for transaction breakdown

**Value:** LOW-MEDIUM - Interesting but not critical for validator operations

---

#### 7. `subscribe` (WebSocket) - Additional Subscriptions

**What it provides (beyond ledger stream):**
- `validations` stream - Real-time validation messages from network
- `peer_status` stream - Peer connection/disconnection events
- `consensus` stream - Real-time consensus phase changes
- `transactions` stream - All transactions as they occur

**Potential dashboard use:**
- **Validations stream:**
  - Track which validators validated each ledger
  - Detect validators dropping offline (no validations)
  - UNL health monitoring
- **Peer status stream:**
  - Real-time peer connection events (no polling)
  - Instant alerts on peer disconnections
- **Consensus stream:**
  - Real-time consensus phase tracking
  - Detect consensus delays immediately

**Implementation effort:** 10-15 hours (per stream)
- Extend WebSocket client to handle multiple subscriptions
- Parse stream messages
- Update metrics in real-time

**Value:**
- Validations stream: HIGH (network health monitoring)
- Peer status stream: MEDIUM (real-time peer tracking)
- Consensus stream: MEDIUM (consensus diagnostics)
- Transactions stream: LOW (high volume, limited value for validators)

---

### Recommendation for v3.0

**Include in v3.0:**
- None - Focus on core enhancements (SQLite cleanup, WebSocket ledger stream, Native HTTP API, Email alerts)

**Consider for v3.1:**
- `consensus_info` - Consensus performance panel (3-4h, medium value)
- `feature` - Amendment tracking panel (4-6h, medium value)
- `subscribe` (validations stream) - UNL health monitoring (10-15h, high value)

**Consider for v3.2+:**
- `manifest` - Key rotation tracking
- `peer_reservations` - Reserved peer monitoring
- `ledger` (with txns) - Transaction analysis

**Lower priority:**
- `ledger_current` - Only if WebSocket proves unreliable
- `subscribe` (peer_status) - Marginal improvement over polling
- `subscribe` (consensus) - Consensus_info polling likely sufficient

---

### Future Considerations (Not Yet Planned)
- Multi-validator monitoring
- Network consensus tracking
- UNL validator health monitoring
- Amendment voting tracker
- Performance benchmarking tools

## Dependencies

### Runtime
- Python 3.6+ with standard library
- prometheus-client>=0.19.0
- Docker 20.10+
- Docker Compose v2.0+
- rippled (Docker container or native)
- systemd (for service management)

### Development
- bash (for setup scripts)
- SQLite3 CLI (for manual queries)
- curl (for endpoint testing)

## Compatibility

### Rippled Versions

**Tested and supported:**
- rippled 2.0.0+
- rippled 2.6.1 (current stable)

**API compatibility:**
- Requires `server_info`, `peers`, `ledger`, `validations` API methods
- Uses standard rippled admin API (no custom extensions)
- Should work with all rippled versions 2.0+

**Breaking changes to watch for:**
- Changes to server_state enum values
- Changes to validation tracking API
- Changes to peer latency metrics

### Operating Systems

**Officially supported:**
- Ubuntu 20.04 LTS
- Ubuntu 22.04 LTS
- Ubuntu 24.04 LTS

**Should work on:**
- Debian 11 (Bullseye)
- Debian 12 (Bookworm)
- Linux Mint 20+

**Partially tested:**
- CentOS 8+ (requires Docker Compose v2 manual install)
- Rocky Linux 8+
- Fedora 35+

**Requirements:**
- systemd-based init system
- Docker 20.10+
- Docker Compose v2.0+ (plugin-based, not standalone)
- Python 3.6+ (pre-installed on most distributions)

**Known OS-specific issues:**
- **CentOS/RHEL**: `docker compose` plugin may need manual installation
- **Older Ubuntu (<20.04)**: May have Python 3.6 incompatibility
- **Non-systemd systems**: Service installation will fail (can run manually)

### Architecture

**Supported:**
- x86_64 (amd64) - Primary platform
- aarch64 (arm64) - Docker images support ARM

**Not tested:**
- armv7 (32-bit ARM)
- Other architectures

## Known Limitations

### Docker Mode Limitations

1. **Docker exec overhead**: ~50-200ms latency per API call
   - Native HTTP mode would reduce this to ~5-10ms
   - Impact: Slight delay in state change detection

2. **Docker socket access required**: User must be in `docker` group or use sudo
   - Security consideration: Docker group = root equivalent
   - Alternative: Native mode (when implemented)

3. **Container restart detection**: Monitor service doesn't detect rippled container restarts
   - Workaround: Systemd restarts monitor automatically if it crashes

### Monitoring Limitations

1. **No historical backfill**: If monitor is stopped, metrics during downtime are lost
   - SQLite data is preserved
   - Prometheus metrics for downtime period are not recoverable

2. **3-second polling interval**: Not configurable below 1 second
   - Risk: May miss very brief state transitions (<3s)
   - Mitigation: 3s is sufficient for most validator operations

3. **24-hour metrics delayed**: Agreement rate panels require 5-10 minutes of data collection
   - First-time setup: Panels show "No data" initially
   - Recovery from long downtime: Same delay applies

### Database Limitations

1. **No automatic retention policy**: SQLite database grows indefinitely
   - Growth rate: ~50-100 MB/month
   - Mitigation: Manual cleanup or custom retention script

2. **No replication**: Single SQLite file, no built-in backup/HA
   - Risk: Disk failure = data loss
   - Mitigation: Regular backups (see Backup/Restore section)

3. **Write contention**: Single writer (fast_poller.py)
   - Not an issue at 3s interval
   - Concurrent reads supported via WAL mode

### Network Limitations

1. **Single validator only**: Does not support monitoring multiple validators
   - Each validator needs separate dashboard instance
   - No network-wide consensus view

2. **No remote access by default**: All services bind to localhost
   - Remote access requires reverse proxy setup
   - No TLS/SSL configuration included

3. **UNL validator tracking**: Does not track other UNL validator status
   - Only monitors peer connectivity, not validator-specific health

### Alert Limitations

1. **File-based only**: Alerts written to `data/alerts.log` and systemd journal
   - No email/Slack/Discord integration (yet)
   - Grafana alerting available but requires manual setup

2. **No alert aggregation**: Each state change triggers separate alert
   - Flapping states = alert spam
   - No deduplication or rate limiting

3. **Limited validation disagreement detection**: Detects disagreements after the fact
   - Cannot predict or prevent disagreements
   - Requires post-mortem analysis

## Backup and Restore Procedures

### What to Backup

**Critical data:**
- `data/monitor.db` - SQLite database (validation history, state transitions)
- `data/alerts.log` - Alert history

**Optional:**
- `config.yaml` - Configuration (easily regenerated)
- Docker volumes: `prometheus_data`, `grafana_data`

### Backup SQLite Database

**Simple backup (service running):**
```bash
# SQLite is in WAL mode, safe to copy while running
cp data/monitor.db data/monitor.db.backup
```

**Proper backup with integrity check:**
```bash
sqlite3 data/monitor.db ".backup data/monitor.db.backup"
```

**Automated daily backup:**
```bash
#!/bin/bash
# /usr/local/bin/backup-xrpl-dashboard.sh
DATE=$(date +%Y%m%d)
BACKUP_DIR="/var/backups/xrpl-dashboard"
mkdir -p "$BACKUP_DIR"

sqlite3 /home/grapedrop/projects/xrpl-validator-dashboard/data/monitor.db \
  ".backup $BACKUP_DIR/monitor-$DATE.db"

# Keep last 30 days
find "$BACKUP_DIR" -name "monitor-*.db" -mtime +30 -delete
```

**Add to crontab:**
```bash
0 2 * * * /usr/local/bin/backup-xrpl-dashboard.sh
```

### Backup Docker Volumes

**Backup Prometheus data (30-day metrics):**
```bash
docker run --rm \
  -v xrpl-validator-dashboard_prometheus_data:/data \
  -v $(pwd)/backups:/backup \
  alpine tar czf /backup/prometheus-data-$(date +%Y%m%d).tar.gz /data
```

**Backup Grafana data (dashboards, users):**
```bash
docker run --rm \
  -v xrpl-validator-dashboard_grafana_data:/data \
  -v $(pwd)/backups:/backup \
  alpine tar czf /backup/grafana-data-$(date +%Y%m%d).tar.gz /data
```

### Restore SQLite Database

**Stop service before restore:**
```bash
sudo systemctl stop xrpl-validator-dashboard
```

**Restore from backup:**
```bash
cp data/monitor.db.backup data/monitor.db
# or
cp /var/backups/xrpl-dashboard/monitor-20251108.db data/monitor.db
```

**Restart service:**
```bash
sudo systemctl start xrpl-validator-dashboard
```

### Restore Docker Volumes

**Restore Prometheus data:**
```bash
docker compose down
docker run --rm \
  -v xrpl-validator-dashboard_prometheus_data:/data \
  -v $(pwd)/backups:/backup \
  alpine tar xzf /backup/prometheus-data-20251108.tar.gz -C /
docker compose up -d
```

**Restore Grafana data:**
```bash
docker compose down
docker run --rm \
  -v xrpl-validator-dashboard_grafana_data:/data \
  -v $(pwd)/backups:/backup \
  alpine tar xzf /backup/grafana-data-20251108.tar.gz -C /
docker compose up -d
```

### Disaster Recovery

**Complete system rebuild:**
1. Install fresh Ubuntu/Debian system
2. Install Docker and Docker Compose
3. Clone repository: `git clone https://github.com/realgrapedrop/xrpl-validator-dashboard.git`
4. Restore `data/monitor.db` from backup
5. Run setup: `python3 setup.py`
6. Optionally restore Docker volumes
7. Verify dashboard displays historical data

**Data loss scenarios:**
- **SQLite lost, volumes intact**: Historical validation data lost, but recent Prometheus data (30 days) available
- **Volumes lost, SQLite intact**: Grafana configuration lost (easily re-imported), Prometheus metrics lost (SQLite has key data)
- **Everything lost**: Start fresh with `python3 setup.py` (historical data unrecoverable)

## Migration and Upgrade Path

### Upgrading Dashboard

**Minor updates (no breaking changes):**
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard
git pull origin main
sudo systemctl restart xrpl-validator-dashboard
docker compose pull
docker compose up -d
```

**Major updates (potential breaking changes):**
1. **Backup everything** (see Backup section)
2. Review CHANGELOG or commit messages for breaking changes
3. Stop services: `./cleanup.sh` (choose to preserve volumes)
4. Pull updates: `git pull origin main`
5. Re-run setup: `python3 setup.py`
6. Verify dashboard functionality

### Database Schema Migrations

**Currently:** No automated migrations. Schema changes rare.

**If schema changes:**
1. Stop service: `sudo systemctl stop xrpl-validator-dashboard`
2. Backup database: `sqlite3 data/monitor.db ".backup data/monitor.db.pre-migration"`
3. Apply migration script (provided in release notes)
4. Restart service: `sudo systemctl start xrpl-validator-dashboard`

### Config File Changes

**If config.yaml format changes:**
1. Backup existing: `cp config.yaml config.yaml.backup`
2. Re-run setup wizard: `python3 setup.py`
3. Review and merge custom settings from backup

### Dashboard Updates

**Grafana dashboard changes:**
1. Dashboard auto-reimports on setup
2. Manual import: Grafana UI → Dashboards → New → Import → Upload `dashboards/categories/xrpl-monitor-dashboard.json`
3. Customizations: Export your modified dashboard before upgrading

### Preserving Customizations

**Custom dashboard panels:**
- Export dashboard as JSON before upgrading
- After upgrade, manually merge panels from old JSON

**Custom alerts:**
- Grafana alerts stored in `grafana_data` volume (preserved if not removed)
- Export alert rules before major upgrades

**Custom config:**
- `config.yaml` regenerated by setup wizard
- Keep backup of custom settings (poll_interval, log_level, etc.)

### Downgrading

**If upgrade fails:**
```bash
git log --oneline  # Find previous commit
git checkout <commit-hash>
sudo systemctl restart xrpl-validator-dashboard
docker compose pull
docker compose up -d
```

**Restore database if schema changed:**
```bash
sudo systemctl stop xrpl-validator-dashboard
cp data/monitor.db.pre-migration data/monitor.db
sudo systemctl start xrpl-validator-dashboard
```

### Version Compatibility Matrix

| Dashboard Version | Rippled Version | Python | Docker Compose |
|-------------------|-----------------|--------|----------------|
| Current (main)    | 2.0.0+          | 3.6+   | v2.0+          |
| Future (native)   | 2.0.0+          | 3.8+   | v2.0+          |

**Note:** Project does not use semantic versioning. Main branch is always production-ready.

## License

MIT License - See LICENSE.md for details.

## Author

Created by Grapedrop ([@realGrapedrop](https://x.com/realGrapedrop))
Running XRPL validator since 2025
Website: https://xrp-validator.grapedrop.xyz
