# Project Structure - v3.0

This document describes the directory structure and file organization.

## Directory Tree

```
xrpl-validator-dashboard-v3/
├── .git/                       # Git repository
├── .github/
│   └── workflows/              # GitHub Actions CI/CD (future)
├── config/
│   ├── config.example.yaml     # Configuration template
│   └── grafana/
│       └── datasources.yaml    # Grafana datasource provisioning
├── dashboards/                 # Grafana dashboard JSON files
├── data/                       # Runtime data (gitignored)
│   ├── victoria-metrics/       # VictoriaMetrics data
│   └── grafana/                # Grafana data
├── docs/
│   ├── architecture/
│   │   └── OVERVIEW.md         # System architecture documentation
│   ├── decisions/              # Architecture decision records
│   ├── guides/                 # User guides
│   │   ├── INSTALLATION.md     # Installation guide (future)
│   │   ├── MIGRATION.md        # Migration from v2.0 (future)
│   │   ├── CONFIGURATION.md    # Configuration guide (future)
│   │   ├── TROUBLESHOOTING.md  # Troubleshooting guide (future)
│   │   └── DEVELOPMENT.md      # Development guide (future)
│   └── METRICS.md              # Metrics reference (future)
├── logs/                       # Application logs (gitignored)
├── scripts/                    # Utility scripts
├── src/
│   ├── monitor/
│   │   ├── __init__.py
│   │   ├── async_monitor.py    # Main monitoring application (future)
│   │   ├── websocket_handler.py # WebSocket stream handler (future)
│   │   ├── http_poller.py      # HTTP polling handler (future)
│   │   └── event_processor.py  # Event processing logic (future)
│   ├── clients/
│   │   ├── __init__.py
│   │   ├── xrpl_client.py      # xrpl-py wrapper (future)
│   │   └── victoria_client.py  # VictoriaMetrics client (future)
│   ├── models/
│   │   ├── __init__.py
│   │   ├── metrics.py          # Metric definitions (future)
│   │   └── events.py           # Event models (future)
│   ├── alerts/
│   │   ├── __init__.py
│   │   └── alerter.py          # Alert handling (future)
│   ├── exporters/
│   │   ├── __init__.py
│   │   ├── state_exporter.py   # Real-time state exporter (bypasses VictoriaMetrics)
│   │   └── uptime_exporter.py  # Dedicated uptime metrics exporter
│   └── utils/
│       ├── __init__.py
│       ├── config.py            # Configuration loader (future)
│       └── logging.py           # Logging setup (future)
├── tests/
│   ├── unit/                   # Unit tests (future)
│   ├── integration/            # Integration tests (future)
│   └── conftest.py             # Pytest configuration (future)
├── .gitignore                  # Git ignore patterns
├── CHANGELOG.md                # Version history
├── docker-compose.yml          # Docker Compose configuration
├── Dockerfile                  # Monitor service Dockerfile
├── LICENSE                     # MIT License
├── PROJECT_STRUCTURE.md        # This file
├── README.md                   # Project README
├── requirements.txt            # Production dependencies
└── requirements-dev.txt        # Development dependencies
```

## File Descriptions

### Root Files

- **README.md** - Project overview, installation, usage
- **CHANGELOG.md** - Version history and release notes
- **LICENSE** - MIT License
- **PROJECT_STRUCTURE.md** - This file
- **.gitignore** - Files and directories to ignore in git
- **docker-compose.yml** - Docker service orchestration
- **Dockerfile** - Monitor service container definition
- **requirements.txt** - Python production dependencies
- **requirements-dev.txt** - Python development dependencies

### Configuration Files

- **config/config.example.yaml** - Configuration template (copy to config.yaml)
- **config/grafana/datasources.yaml** - Auto-provision VictoriaMetrics datasource

### Source Code Structure

**src/monitor/** - Main monitoring application
- `async_monitor.py` - Entry point, orchestrates all monitoring tasks
- `websocket_handler.py` - Handles WebSocket subscriptions and events
- `http_poller.py` - Handles HTTP polling tasks
- `event_processor.py` - Processes events and calculates metrics

**src/clients/** - External service clients
- `xrpl_client.py` - Wrapper for xrpl-py AsyncWebsocketClient and AsyncJsonRpcClient
- `victoria_client.py` - VictoriaMetrics write client

**src/models/** - Data models
- `metrics.py` - Metric definitions and formatting
- `events.py` - Event type definitions

**src/alerts/** - Alert handling
- `alerter.py` - Alert logic and delivery (Grafana integration)

**src/utils/** - Utility modules
- `config.py` - Configuration loading and validation
- `logging.py` - Logging setup and formatters

### Documentation

**docs/architecture/** - Architecture documentation
- `OVERVIEW.md` - System architecture, component descriptions, data flow

**docs/guides/** - User and developer guides (future)
- Installation, migration, configuration, troubleshooting, development

**docs/decisions/** - Architecture decision records (future)

### Tests

**tests/** - Test suite (future)
- `unit/` - Unit tests for individual components
- `integration/` - Integration tests with live services
- `conftest.py` - Pytest fixtures and configuration

### Dashboards

**dashboards/** - Grafana dashboard JSON files (future)
- Auto-provisioned dashboards for Grafana

### Scripts

**scripts/** - Utility scripts (future)
- Installation, data export, maintenance scripts

---

## Development Workflow

### Initial Setup

```bash
# Clone repository
git clone <repository-url>
cd xrpl-validator-dashboard-v3

# Create virtual environment
python3 -m venv .venv
source .venv/bin/activate

# Install dependencies
pip install -r requirements.txt
pip install -r requirements-dev.txt

# Copy config template
cp config/config.example.yaml config/config.yaml
# Edit config.yaml for your environment

# Start services
docker compose up -d
```

### Development Process

1. Create feature branch
2. Write code in `src/`
3. Write tests in `tests/`
4. Run tests: `pytest`
5. Run linting: `black src/ && mypy src/`
6. Create pull request

### Testing

```bash
# Run all tests
pytest

# Run with coverage
pytest --cov=src --cov-report=html

# Run specific test file
pytest tests/unit/test_websocket_handler.py
```

### Code Quality

```bash
# Format code
black src/ tests/

# Type checking
mypy src/

# Linting
pylint src/
flake8 src/
```

---

## Deployment

### Docker Compose (Recommended)

```bash
# Start all services
docker compose up -d

# View logs
docker compose logs -f monitor

# Stop services
docker compose down
```

### Manual Deployment

```bash
# Install dependencies
pip install -r requirements.txt

# Configure
cp config/config.example.yaml config/config.yaml
# Edit config.yaml

# Start VictoriaMetrics (separate process)
docker run -d -p 8428:8428 victoriametrics/victoria-metrics

# Start Grafana (separate process)
docker run -d -p 3000:3000 grafana/grafana

# Run monitor
python -m src.monitor.async_monitor
```

---

## Status

**Current Phase:** Initial project setup

**Completed:**
- [x] Project structure created
- [x] Documentation framework
- [x] Docker Compose configuration
- [x] Git repository initialized

**In Progress:**
- [ ] Core monitoring implementation
- [ ] WebSocket stream handlers
- [ ] HTTP polling
- [ ] VictoriaMetrics integration
- [ ] Grafana dashboards

**Next Steps:**
1. Implement VictoriaMetrics client
2. Implement basic async monitor skeleton
3. Implement WebSocket subscription
4. Test with live rippled

---

**Last Updated:** 2025-11-09
**Version:** 1.0
