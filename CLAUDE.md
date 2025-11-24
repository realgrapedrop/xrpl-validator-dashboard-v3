# XRPL Validator Dashboard v3 - Critical Guidelines

## STOP AND READ THIS BEFORE MAKING ANY CHANGES

This document exists because of a disaster on Nov 24, 2025 where a simple fix cascaded into breaking the entire dashboard due to:
- Not checking for shell environment variable overrides
- Not understanding the original working configuration
- Making changes without user approval
- No rollback plan

---

## MANDATORY PRE-CHANGE CHECKLIST

### 1. Check Shell Environment Variables FIRST
```bash
# ALWAYS run this before any docker compose commands
env | grep -E "VICTORIA|DOCKER_GID|RIPPLED|LOG_LEVEL"
```
If ANY variables are set, they will OVERRIDE the .env file. Either:
- `unset` them before running docker commands
- Or be aware they will take precedence

### 2. Understand Current Working State
Before changing ANYTHING:
```bash
# Document current container status
docker ps --filter name=xrpl-monitor --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Document current config
head -40 docker-compose.yml
cat .env
cat config/grafana/provisioning/datasources/victoriametrics.yaml
cat config/vmagent/scrape.yml
```

### 3. Check Last Known Good Backup
```bash
ls -la /home/grapedrop/backups/
# Compare current config with backup before making changes
diff docker-compose.yml /home/grapedrop/backups/counter-fix-complete-20251118-192030/docker-compose.yml
```

### 4. GET USER APPROVAL
- Summarize what you plan to change
- Explain WHY
- List potential impacts
- Wait for explicit approval before proceeding

---

## NETWORK ARCHITECTURE (DO NOT CHANGE WITHOUT APPROVAL)

```
┌─────────────────────────────────────────────────────────────────┐
│                        HOST NETWORK                              │
│                                                                  │
│  node-exporter:9103  uptime-exporter:9102  collector:8090       │
│         │                    │                   │               │
│         └────────────────────┼───────────────────┘               │
│                              │                                   │
│                         vmagent ──── localhost:8428 ────┐        │
│                                                         │        │
└─────────────────────────────────────────────────────────┼────────┘
                                                          │
                              Port mapping 8428:8428      │
                                                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                 BRIDGE NETWORK (xrpl-monitor-network)            │
│                                                                  │
│   VictoriaMetrics:8428 ◄──── Grafana (victoria-metrics:8428)    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### Why This Design:
- **Bridge network**: VictoriaMetrics + Grafana (isolated, use container DNS)
- **Host network**: node-exporter, uptime-exporter, collector, vmagent (need host/rippled access)
- **Port mapping 8428:8428**: Allows host-network services to reach Victoria via localhost

### NEVER:
- Change VictoriaMetrics to host network mode
- Use hardcoded IPs like 172.17.0.1 in Grafana datasource
- Change ports without updating ALL dependent configs

---

## CRITICAL CONFIGURATION VALUES

| Config File | Setting | Correct Value | Why |
|-------------|---------|---------------|-----|
| docker-compose.yml | Victoria ports | `8428:8428` | Consistent port, no confusion |
| docker-compose.yml | Victoria network | `xrpl-monitor-network` | Bridge for Grafana DNS |
| docker-compose.yml | node-exporter port | `:9103` | Must match scrape.yml |
| .env | VICTORIA_METRICS_URL | `http://localhost:8428` | Host network services |
| .env | DOCKER_GID | `984` (check with `stat -c '%g' /var/run/docker.sock`) | Docker socket access |
| victoriametrics.yaml | url | `http://victoria-metrics:8428` | Container DNS name |
| scrape.yml | node-exporter target | `localhost:9103` | Match node-exporter port |

---

## ROLLBACK PROCEDURE

If something breaks:

### 1. Don't Panic - Don't Make More Changes
Stop and assess before making additional "fixes"

### 2. Check Backup
```bash
ls /home/grapedrop/backups/counter-fix-complete-20251118-192030/
```

### 3. Restore Specific Files (NOT entire backup)
```bash
# Only restore config files, NOT src/ (contains code fixes)
cp /home/grapedrop/backups/counter-fix-complete-20251118-192030/docker-compose.yml .
cp /home/grapedrop/backups/counter-fix-complete-20251118-192030/config/grafana/provisioning/datasources/victoriametrics.yaml config/grafana/provisioning/datasources/
cp /home/grapedrop/backups/counter-fix-complete-20251118-192030/config/vmagent/scrape.yml config/vmagent/
```

### 4. Recreate Containers
```bash
unset VICTORIA_METRICS_URL DOCKER_GID  # Clear shell overrides
docker compose up -d --force-recreate
```

---

## COMMON PITFALLS

### Shell Environment Overrides
```bash
# BAD: Shell variable overrides .env
export VICTORIA_METRICS_URL=http://localhost:8428
docker compose up -d  # Uses shell value, ignores .env

# GOOD: Unset first or use explicit env file
unset VICTORIA_METRICS_URL
docker compose up -d
```

### docker compose restart vs recreate
```bash
# BAD: Doesn't pick up config/image changes
docker compose restart collector

# GOOD: Picks up all changes
docker compose up -d collector --force-recreate
```

### Grafana Volume Reset
- NEVER delete grafana volume unless absolutely necessary
- It contains dashboard customizations, alert rules, etc.
- If datasource needs fixing, update the provisioning file and restart

---

## GRAFANA DASHBOARD BEST PRACTICES

### Use Variables, Not Hardcoded Values
All dashboard panels MUST use variables for portability:

| Element | Variable | NOT Hardcoded |
|---------|----------|---------------|
| Datasource | `${DS_VICTORIAMETRICS}` | `victoria` or UID |
| Instance | `$node` | `xrpl-validator` |
| Job | `$job` | `node` |

### Check Dashboard Variables
```bash
# List all variables defined in dashboard
curl -s -u 'admin:admin2' 'http://localhost:3003/api/dashboards/uid/xrpl-validator-monitor-full' | jq '.dashboard.templating.list[].name'

# Check for hardcoded datasource UIDs (should ALL be ${DS_VICTORIAMETRICS})
curl -s -u 'admin:admin2' 'http://localhost:3003/api/dashboards/uid/xrpl-validator-monitor-full' | jq '[.dashboard.panels[].targets[]?.datasource.uid // empty] | unique'
```

### When Modifying Dashboard Panels
1. Always use `${DS_VICTORIAMETRICS}` for datasource
2. Use `$node`, `$job`, `$nodename` variables in queries where applicable
3. After changes, verify no hardcoded values crept in:
   ```bash
   # Should return ONLY "${DS_VICTORIAMETRICS}", no other values
   curl -s -u 'admin:admin2' 'http://localhost:3003/api/dashboards/uid/xrpl-validator-monitor-full' | \
     jq '[.dashboard.panels[].targets[]?.datasource.uid // empty] | unique'
   ```

### Why This Matters
- **Portability**: Dashboard works on any Grafana instance with any datasource name
- **Provisioning**: Auto-provisioned datasources may have different UIDs
- **Upgrades**: Datasource UIDs can change between versions

---

## BEFORE COMMITTING CHANGES

1. Verify all containers are healthy:
   ```bash
   docker ps --filter name=xrpl-monitor
   ```

2. Verify metrics are flowing:
   ```bash
   curl -s "http://localhost:8428/api/v1/query?query=up" | jq '.data.result'
   curl -s "http://localhost:8428/api/v1/query?query=xrpl_validation_agreements_24h" | jq '.data.result[0].value[1]'
   curl -s "http://localhost:8428/api/v1/query?query=node_load1" | jq '.data.result[0].value[1]'
   ```

3. Verify Grafana datasource works:
   ```bash
   curl -s -u 'admin:PASSWORD' "http://localhost:3004/api/datasources/proxy/uid/victoria/api/v1/query?query=up"
   ```

4. Get user confirmation that dashboard looks correct

---

## EMERGENCY CONTACTS / RESOURCES

- Backup location: `/home/grapedrop/backups/`
- Last known good backup: `counter-fix-complete-20251118-192030`
- Git history: `git log --oneline -20`
- Revert to commit: `git checkout <commit> -- <file>`
