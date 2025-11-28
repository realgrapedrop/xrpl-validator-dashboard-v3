# Development Workflow

This document describes the development workflow for the XRPL Validator Dashboard v3 project.

## Development Environment

The primary development and testing environment is:
- **OCI Compute Instance** (`ubuntu@64.181.206.190`)
- Running native rippled for realistic testing
- Full monitoring stack (VictoriaMetrics, Grafana, collectors)

## Workflow

### Standard Development Flow

```
1. DEVELOP on OCI:
   ssh to OCI → edit files → test with native rippled

2. ITERATE:
   restart containers → restart rippled → verify → repeat

3. COPY BACK:
   scp from OCI → local machine

4. COMMIT:
   local → git add → git commit → git push → GitHub
```

### Why This Approach?

✅ **Benefits:**
- Real rippled environment for testing
- Can safely restart rippled as needed
- No risk to local development environment
- Quick iteration cycle
- Test against production-like conditions

### Step-by-Step Process

#### 1. Develop on OCI

SSH to OCI and edit files directly:
```bash
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190
cd /home/ubuntu/xrpl-validator-dashboard-v3
# Edit files with vim, nano, or your preferred editor
```

#### 2. Test Changes

After making changes, rebuild and restart containers:
```bash
# Rebuild image if code changed
docker compose build

# Restart services
docker compose down
docker compose up -d

# Watch logs
docker compose logs -f collector
```

Test with rippled restarts:
```bash
sudo systemctl restart rippled
# Monitor dashboard to verify behavior
```

#### 3. Copy Changes Back to Local

Once changes are working on OCI, copy them back:
```bash
# From local machine
scp -i ~/.oci/ssh-key-oci.key \
  ubuntu@64.181.206.190:/home/ubuntu/xrpl-validator-dashboard-v3/path/to/changed/file \
  /home/grapedrop/projects/xrpl-validator-dashboard-v3/path/to/changed/file
```

Or copy entire directory:
```bash
rsync -avz -e "ssh -i ~/.oci/ssh-key-oci.key" \
  ubuntu@64.181.206.190:/home/ubuntu/xrpl-validator-dashboard-v3/src/ \
  /home/grapedrop/projects/xrpl-validator-dashboard-v3/src/
```

#### 4. Commit and Push

From local machine:
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v3
git add .
git commit -m "Description of changes"
git push origin main
```

## Testing Workflow

### Testing State Exporter (Current Development)

When testing the new State Exporter feature:

1. **Start monitoring before restart:**
```bash
# Monitor state exporter metrics
watch -n 1 'curl -s http://localhost:9103/metrics | grep xrpl_state'

# Or check from Grafana
curl -s http://localhost:3006/api/datasources/proxy/*/api/v1/query?query=xrpl_state_realtime_value
```

2. **Restart rippled:**
```bash
sudo systemctl restart rippled
```

3. **Measure latency:**
- Time how long it takes for dashboard to reflect state change
- Goal: < 3 seconds from rippled state change to dashboard update

4. **Verify metrics:**
```bash
# Check state exporter is running
docker ps | grep state-exporter

# Check logs
docker logs xrpl-monitor-state-exporter

# Verify metrics endpoint
curl http://localhost:9103/metrics
```

## Project Structure

```
xrpl-validator-dashboard-v3/
├── src/
│   ├── exporters/
│   │   ├── uptime_exporter.py    # Uptime metrics (existing)
│   │   └── state_exporter.py     # State metrics (NEW)
│   ├── handlers/                  # WebSocket stream handlers
│   ├── clients/                   # VictoriaMetrics, XRPL clients
│   └── monitor/                   # Main monitoring application
├── config/
│   └── grafana/
│       └── provisioning/
│           └── datasources/       # Grafana datasource configs
├── docker-compose.yml             # Container orchestration
├── Dockerfile                     # Container image
└── DEVELOPMENT.md                 # This file
```

## Common Tasks

### Rebuild Container After Code Changes

```bash
docker compose build
docker compose up -d
```

### View Logs

```bash
# All containers
docker compose logs -f

# Specific service
docker compose logs -f state-exporter
docker compose logs -f collector
docker compose logs -f grafana
```

### Restart Single Service

```bash
docker compose restart state-exporter
```

### Clean Rebuild

```bash
docker compose down
docker compose build --no-cache
docker compose up -d
```

## SSH Access

### OCI Instance

```bash
ssh -i ~/.oci/ssh-key-oci.key ubuntu@64.181.206.190
```

### SSH Tunnel for Grafana

```bash
ssh -i ~/.oci/ssh-key-oci.key -L 3006:localhost:3006 ubuntu@64.181.206.190
```

Then access Grafana at: http://localhost:3006

## Current Development Status

### Active Feature: State Exporter

**Goal:** Reduce dashboard state update latency from 20-30s to 2-3s

**Approach:**
- Create dedicated State Exporter that polls rippled HTTP API every 2s
- Expose metrics on port 9103
- Grafana queries State Exporter directly (bypasses VictoriaMetrics)
- No historical data storage needed (real-time only)

**Status:** In development on OCI

## Troubleshooting

### Container Won't Start

Check logs:
```bash
docker compose logs state-exporter
```

Check if port is already in use:
```bash
sudo netstat -tulpn | grep 9103
```

### Metrics Not Updating

1. Check exporter is running:
```bash
docker ps | grep state-exporter
```

2. Test metrics endpoint:
```bash
curl http://localhost:9103/metrics
```

3. Check rippled is accessible:
```bash
rippled server_info
```

### Grafana Can't Query Datasource

1. Check datasource configuration in Grafana UI
2. Verify datasource URL is correct: `http://localhost:9103`
3. Test from Grafana's datasource test button

## Best Practices

1. **Always test on OCI first** before committing to Git
2. **Document breaking changes** in commit messages
3. **Test with rippled restarts** to verify resilience
4. **Monitor resource usage** when adding new features
5. **Keep commits atomic** - one feature/fix per commit
6. **Update documentation** when adding new components

## Git Workflow

### Current State

- Main branch: Last known good stable (commit `15f2268`)
- All three repos synchronized:
  - Local machine
  - GitHub
  - OCI instance

### Making Changes

1. Develop and test on OCI
2. Copy to local when working
3. Commit from local
4. Push to GitHub
5. Pull on OCI to sync (if needed)

## Resources

- Grafana: http://64.181.206.190:3006 (or via SSH tunnel)
- VictoriaMetrics: http://64.181.206.190:8428
- State Exporter: http://64.181.206.190:9103/metrics (when running)
- Uptime Exporter: http://64.181.206.190:9102/metrics
- Node Exporter: http://64.181.206.190:9100/metrics

## Getting Help

- Check CLAUDE.md for project context
- Review README.md for setup instructions
- Examine existing exporter code (uptime_exporter.py) for patterns
