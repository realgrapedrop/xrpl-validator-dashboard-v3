# Getting Started with v4.0 Development

**Welcome to the XRPL Validator Dashboard v4.0!** 🎉

This guide will help you start developing v4.0.

---

## What We've Created

### ✅ Project Foundation

The v4.0 project is now set up with:

- **Clean directory structure** - Organized for professional development
- **Git repository** - Initialized with initial commit
- **Documentation** - Architecture overview and project structure
- **Docker setup** - VictoriaMetrics + Grafana configuration
- **Python packaging** - Proper package structure with __init__.py files
- **Configuration templates** - Example configs for customization
- **Development tools** - Requirements files for production and dev

### 📁 Directory Structure

```
xrpl-validator-dashboard-v4/
├── src/                       # Python source code (TO BE IMPLEMENTED)
│   ├── monitor/               # Main monitoring app
│   ├── clients/               # xrpl-py and VictoriaMetrics clients
│   ├── models/                # Data models
│   ├── alerts/                # Alert handling
│   └── utils/                 # Utilities
├── config/                    # Configuration files
├── docs/                      # Documentation
│   ├── architecture/          # Architecture docs
│   ├── decisions/             # ADRs
│   └── guides/                # User guides
├── tests/                     # Test suite (TO BE IMPLEMENTED)
├── dashboards/                # Grafana dashboards (TO BE CREATED)
├── docker-compose.yml         # Service orchestration
├── Dockerfile                 # Monitor container
├── README.md                  # Project overview
└── ...
```

---

## Development Roadmap

### Phase 1: VictoriaMetrics Integration (NEXT) ⏭️

**Goal:** Get metrics writing to VictoriaMetrics

**Tasks:**
1. Implement `src/clients/victoria_client.py`
   - Write metrics in Prometheus format
   - Batch writes
   - Error handling
2. Create simple test script
3. Verify metrics appear in VictoriaMetrics

**Deliverable:** Can write test metrics to VictoriaMetrics

---

### Phase 2: Async Monitor Skeleton

**Goal:** Basic async application structure

**Tasks:**
1. Implement `src/monitor/async_monitor.py`
   - Main event loop
   - Signal handling
   - Health check endpoint
2. Implement `src/utils/config.py`
   - Load YAML configuration
3. Implement `src/utils/logging.py`
   - JSON logging

**Deliverable:** Monitor starts, runs, and stops cleanly

---

### Phase 3: xrpl-py Client Wrapper

**Goal:** Wrap xrpl-py for easier use

**Tasks:**
1. Implement `src/clients/xrpl_client.py`
   - AsyncWebsocketClient wrapper
   - AsyncJsonRpcClient wrapper
   - Connection management
2. Create test connection script

**Deliverable:** Can connect to rippled via xrpl-py

---

### Phase 4: WebSocket Stream Handler

**Goal:** Subscribe to streams and process events

**Tasks:**
1. Implement `src/monitor/websocket_handler.py`
   - Subscribe to 5 streams
   - Route events by type
   - Extract metrics from events
2. Implement `src/models/events.py`
   - Event type definitions
3. Test with live rippled

**Deliverable:** Real-time metrics from WebSocket streams

---

### Phase 5: HTTP Poller

**Goal:** Supplementary metric collection

**Tasks:**
1. Implement `src/monitor/http_poller.py`
   - server_info (30s)
   - peers (60s)
   - server_state (5min)
2. Implement `src/models/metrics.py`
   - Metric definitions
3. Test with live rippled

**Deliverable:** All 43 metrics collected

---

### Phase 6: Grafana Dashboards

**Goal:** Visualize metrics

**Tasks:**
1. Port v2.0 dashboards to VictoriaMetrics
2. Create new panels for WebSocket data
3. Test dashboard rendering

**Deliverable:** Complete dashboard suite

---

### Phase 7: Email Alerts

**Goal:** Production-ready alerting

**Tasks:**
1. Configure Grafana SMTP
2. Create alert rules
3. Test alert delivery

**Deliverable:** Working email alerts

---

### Phase 8: Installation & Documentation

**Goal:** Release-ready

**Tasks:**
1. Write install.sh
2. Write user documentation
3. Write migration guide
4. Create release

**Deliverable:** v4.0.0 release

---

## Quick Start Development

### 1. Set Up Environment

```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v4

# Create virtual environment
python3 -m venv .venv
source .venv/bin/activate

# Install dependencies
pip install -r requirements.txt
pip install -r requirements-dev.txt
```

### 2. Start Services

```bash
# Start VictoriaMetrics and Grafana
docker compose up -d victoria-metrics grafana

# Check services are running
docker compose ps
```

### 3. Verify Services

**VictoriaMetrics:** http://localhost:8428
**Grafana:** http://localhost:3000 (admin/admin)

**Note:** If default ports are in use, the installer will prompt for alternatives.

### 4. Start Coding!

Begin with **Phase 1: VictoriaMetrics Integration**

Create `src/clients/victoria_client.py`:

```python
"""VictoriaMetrics client for writing metrics"""
import httpx
from typing import Dict, List

class VictoriaMetricsClient:
    def __init__(self, url: str):
        self.url = url
        self.write_endpoint = f"{url}/api/v1/import/prometheus"

    async def write_metrics(self, metrics: List[str]) -> bool:
        """Write metrics in Prometheus format"""
        # TODO: Implement
        pass
```

---

## Testing Your Work

### Unit Tests

```bash
# Create test file
touch tests/unit/test_victoria_client.py

# Write test
# Run test
pytest tests/unit/test_victoria_client.py
```

### Integration Test

```bash
# Test with real VictoriaMetrics
python -m src.clients.victoria_client
```

### Manual Test

```bash
# Write test metric manually
curl -X POST http://localhost:8428/api/v1/import/prometheus \
  -d 'test_metric{label="value"} 123'

# Query it back
curl http://localhost:8428/api/v1/query \
  -d 'query=test_metric'
```

---

## Git Workflow

### Creating Feature Branch

```bash
git checkout -b feature/victoria-metrics-client
```

### Committing Work

```bash
git add src/clients/victoria_client.py
git commit -m "feat: implement VictoriaMetrics client

- Write metrics in Prometheus format
- Batch writing support
- Error handling and retries
"
```

### Merging to Main

```bash
git checkout main
git merge feature/victoria-metrics-client
```

---

## Resources

### Documentation

- [xrpl-py docs](https://xrpl-py.readthedocs.io/)
- [VictoriaMetrics docs](https://docs.victoriametrics.com/)
- [Grafana docs](https://grafana.com/docs/)
- [Python asyncio docs](https://docs.python.org/3/library/asyncio.html)

### v3 Planning Reference

Location: `/home/grapedrop/projects/xrpl-validator-dashboard-v3/docs/`

Key documents:
- `XRPL_PY_VALIDATION_SUMMARY.md` - xrpl-py validation results
- `METRICS_COMPARISON_TABLE.md` - All 43 metrics breakdown
- `WEBSOCKET_VS_HTTP_ANALYSIS.md` - Hybrid architecture rationale
- `V3_REWRITE_ANALYSIS.md` - Why we're doing a rewrite

### v2.0 Reference Code

Location: `/home/grapedrop/projects/xrpl-validator-dashboard/`

Reference for:
- Metric names and formats
- Grafana dashboard layouts
- Alert conditions
- Configuration patterns

**Note:** Don't copy v2.0 code directly - reference for understanding only!

---

## Tips for Success

### 1. Start Small
Don't try to implement everything at once. Build incrementally.

### 2. Test Continuously
Test each component as you build it. Don't wait until the end.

### 3. Use Type Hints
Python type hints help catch errors early:

```python
async def write_metrics(self, metrics: List[str]) -> bool:
    ...
```

### 4. Document As You Go
Add docstrings to every function:

```python
async def write_metrics(self, metrics: List[str]) -> bool:
    """
    Write metrics to VictoriaMetrics

    Args:
        metrics: List of metrics in Prometheus format

    Returns:
        True if successful, False otherwise
    """
```

### 5. Handle Errors Gracefully
Always anticipate and handle errors:

```python
try:
    await client.write(metrics)
except httpx.TimeoutError:
    logger.error("VictoriaMetrics write timeout")
    return False
```

---

## Getting Help

- **Architecture questions:** See `docs/architecture/OVERVIEW.md`
- **v3 planning:** See `/home/grapedrop/projects/xrpl-validator-dashboard-v3/`
- **v2.0 reference:** See `/home/grapedrop/projects/xrpl-validator-dashboard/`

---

## What's Next?

**Immediate next step:** Implement VictoriaMetrics client (Phase 1)

Ready to start? Let's build this! 🚀

---

**Created:** 2025-11-09
**Status:** Ready for development
**Current Phase:** Phase 1 - VictoriaMetrics Integration
