# XRPL Monitor Metrics Reference

Complete reference for all metrics collected and displayed by XRPL Monitor.

## Table of Contents

- [Validation Metrics](#validation-metrics)
- [Ledger Metrics](#ledger-metrics)
- [Server Metrics](#server-metrics)
- [Network Metrics](#network-metrics)
- [Storage Metrics](#storage-metrics)
- [Performance Metrics](#performance-metrics)
- [Understanding Metric Relationships](#understanding-metric-relationships)

---

## Validation Metrics

These metrics track your validator's participation in the XRPL consensus process.

### `xrpl_validations_total`

**Type**: Counter
**Unit**: Count
**Source**: WebSocket validation stream

Total number of validation messages published by YOUR validator since monitoring started.

**What it measures**: Each time your validator agrees with a proposed ledger, it publishes a validation message to the network. This counter increments with each validation.

**Healthy values**: Continuously increasing, tracking the network ledger rate (~15-20/min).

**Warning signs**:
- Not increasing → Validator not publishing validations
- Increasing slower than network → Missing validation rounds

### `xrpl_validation_agreements_1h` / `xrpl_validation_agreements_24h`

**Type**: Gauge
**Unit**: Count
**Source**: Derived from validation events

Number of validators that agreed with YOUR validator's published validations in the last 1 hour or 24 hours.

**What it measures**: When your validator publishes a validation, this tracks how many other trusted validators published validations for the same ledger hash. High agreement indicates your validator is in sync with the network.

**Healthy values**:
- 1h: 30-35 (for a well-connected validator)
- 24h: 30-35 (stable over time)

**Warning signs**:
- Low values (<20) → Validator may be out of sync or poorly connected
- Declining trend → Network connectivity issues

### `xrpl_validation_missed_1h` / `xrpl_validation_missed_24h`

**Type**: Gauge
**Unit**: Count
**Source**: Derived from validation events

Number of validation rounds YOUR validator missed in the last 1 hour or 24 hours.

**What it measures**: Ledgers that closed without your validator publishing a validation message. Calculated by comparing network ledger count with your validation count.

**Healthy values**: 0-5 per hour (occasional misses are normal)

**Warning signs**:
- Consistently >10/hour → Performance or connectivity issues
- Sudden spike → Temporary outage or sync problem

---

## Ledger Metrics

These metrics track the XRPL network's ledger progression.

### `xrpl_ledger_sequence`

**Type**: Gauge
**Unit**: Ledger index
**Source**: WebSocket ledger stream

The current validated ledger index on the network.

**What it measures**: Each closed ledger increments this value by 1. Represents the "height" of the blockchain.

**Healthy values**: Continuously increasing at ~15-20 per minute.

**Warning signs**:
- Stalled → Network consensus issues (rare)
- Your value lags significantly → Your rippled is out of sync

### `xrpl_ledger_close_time`

**Type**: Gauge
**Unit**: Seconds
**Source**: Ledger stream (ledger close time)

Duration between the previous ledger close and current ledger close.

**What it measures**: How long it took for the network to reach consensus on this ledger.

**Healthy values**: 3-5 seconds (XRPL targets ~3.5s per ledger)

**Warning signs**:
- Consistently >6s → Network may be experiencing high load
- Highly variable → Network instability

### Ledgers Per Minute (Derived Metric)

**Calculation**: `increase(xrpl_ledger_sequence[1m])`
**Unit**: Ledgers per minute

**What it measures**: How fast the **XRPL network** is closing ledgers. This is a network-wide metric showing the consensus completion rate.

**Healthy values**: 15-20 ledgers per minute (network typically closes a ledger every 3-4 seconds)

**See Also**: [Validation Rate vs Ledgers Per Minute](#validation-rate-vs-ledgers-per-minute)

---

## Server Metrics

These metrics track your rippled server's operational state.

### `xrpl_server_state`

**Type**: Gauge (encoded)
**Unit**: Enum (0-7)
**Source**: HTTP `server_info` API

Current state of the rippled server.

#### Complete Server State Reference

| Server State     | Value | Dashboard Display | Meaning                                                                 | Consensus Role          | Node Type               |
|------------------|-------|-------------------|-------------------------------------------------------------------------|-------------------------|-------------------------|
| `disconnected`   | 0     | DISCONNECTED      | Not connected to the peer network                                        | Not participating       | All nodes               |
| `connected`      | 1     | CONNECTED         | Connected to peers but not yet caught up                                 | Not yet participating   | All nodes               |
| `syncing`        | 2     | SYNCING           | Downloading recent ledgers to catch up                                   | Catch-up phase          | All nodes               |
| `tracking`       | 3     | TRACKING          | Synced with validated ledger chain but not proposing or validating       | Passive observer        | Non-validator nodes     |
| `full`           | 4     | PROPOSING*        | Fully synced and ready to participate in consensus                       | Active participant      | Validator nodes         |
| `validating`     | 5     | VALIDATING        | Signing validation messages (legacy state, rarely used)                  | Actively validating     | Validator nodes         |
| `proposing`      | 6     | PROPOSING         | Creating and broadcasting proposals during consensus rounds               | Actively proposing      | UNL members             |
| `standalone`     | 7     | STANDALONE        | Running in stand-alone mode (no peer connections, testing only)          | No consensus            | Stand-alone nodes       |

**\*Note**: The dashboard displays state 4 (`full`) as "PROPOSING" for better UX. Technically, `full` means the validator is ready and participating in consensus. Most validators stay in this state during normal operation. See [Understanding State 4](#understanding-state-4-full-vs-proposing) below.

#### Understanding State 4: FULL vs PROPOSING

**Important**: Most validators will show state 4 (`full`) as their normal operating state, even though they are actively validating.

**Why the dashboard shows "PROPOSING"**:
- Validator operators expect to see "PROPOSING" when their node is active
- State 4 indicates the validator is fully synced and participating in consensus
- The distinction between states 4, 5, and 6 is subtle and rarely meaningful for monitoring

**Technical accuracy**:
- State 4 (`full`): Validator is ready to participate (most common)
- State 5 (`validating`): Legacy state, deprecated
- State 6 (`proposing`): Reserved for UNL members with active proposal rights

If you prefer technical accuracy over user expectations, you can change state 4 back to "FULL" by editing the dashboard JSON:
```json
"4": {
  "color": "green",
  "index": 4,
  "text": "FULL"  // Change from "PROPOSING" to "FULL"
}
```

#### Normal Validator Lifecycle

**Typical progression**:
```
disconnected → connected → syncing → tracking → full → (stays at full)
                                                  ↓
                                          actively validating
```

**Healthy values**:
- Validators: State 4 (`full` / displayed as PROPOSING)
- Non-validators: State 3 (`tracking`)

**Warning signs**:
- 0-2 → Server not synced with network
- 3 on a validator → Not participating in consensus (check validator config)

### `xrpl_server_load_factor`

**Type**: Gauge
**Unit**: Multiplier
**Source**: HTTP `server_info` API

Server load multiplier used for calculating transaction fee requirements.

**What it measures**: How loaded your server is. Used by the network to calculate minimum transaction fees during high load.

**Healthy values**: 1.0 (normal load)

**Warning signs**:
- 2-5 → Moderate load, may indicate resource constraints
- >5 → High load, performance degradation likely
- >10 → Severe load, may drop validations

### `xrpl_server_uptime`

**Type**: Gauge
**Unit**: Seconds
**Source**: HTTP `server_info` API

Time since rippled server started.

**What it measures**: Server uptime in seconds.

**Healthy values**: Continuously increasing

**Warning signs**:
- Frequent resets → Server stability issues
- Value decreases → Unexpected restart

---

## Network Metrics

These metrics track your validator's network connectivity.

### `xrpl_peers_count`

**Type**: Gauge
**Unit**: Count
**Source**: HTTP `peers` API or `docker exec` fallback

Number of peer connections your rippled server maintains.

**What it measures**: Active peer-to-peer connections to other rippled servers.

**Healthy values**: 10-30 peers

**Warning signs**:
- <5 → Poor connectivity, may miss validations
- 0 → Isolated from network
- >50 → Excessive peer count, may impact performance

---

## Storage Metrics

These metrics track rippled's database usage.

### `xrpl_nudb_size_bytes`

**Type**: Gauge
**Unit**: Bytes
**Source**: Filesystem (NuDB data files)

Total size of the NuDB key-value store on disk.

**What it measures**: Disk space used by rippled's ledger database.

**Healthy values**: Grows over time as historical ledgers accumulate

**Warning signs**:
- Sudden large increase → Database corruption or replay
- Not growing → Database not updating

**Note**: Requires access to rippled data directory. See `RIPPLED_DATA_PATH` configuration.

---

## Performance Metrics

These metrics track system and process performance.

### `xrpl_rippled_cpu_percent`

**Type**: Gauge
**Unit**: Percentage (0-100+)
**Source**: `docker stats` or `psutil`

CPU usage of the rippled process.

**What it measures**: Percentage of CPU time used by rippled. Can exceed 100% on multi-core systems.

**Healthy values**:
- Idle: 5-20%
- Active validation: 30-60%
- High load: 60-100%

**Warning signs**:
- Consistently >100% → May need more CPU resources
- Consistently >200% → Performance bottleneck likely
- Sudden spikes → Investigate workload

**Note**: For Docker deployments, requires Docker socket access.

---

## Understanding Metric Relationships

### Validation Rate vs Ledgers Per Minute

These two metrics are related but measure different things:

#### Validation Rate

**Calculation**: `rate(xrpl_validations_total[5m]) * 60`
**Unit**: Rounds per minute (rd/m)

**What it measures**: How many validation messages **YOUR validator** publishes per minute.

**Example**: If your validator published 15.1 validations in the last minute, the Validation Rate is 15.1 rd/m.

#### Ledgers Per Minute

**Calculation**: `increase(xrpl_ledger_sequence[1m])`
**Unit**: Ledgers per minute

**What it measures**: How fast the **XRPL network** is closing ledgers (network-wide metric).

**Example**: If the network closed 16 ledgers in the last minute, Ledgers Per Minute is 16.

#### Why They Should Match

**Healthy behavior**: These values should be nearly identical (~94%+ match).

```
Validation Rate:      15.1 rd/m
Ledgers Per Minute:   16.0 ledgers/min
Participation:        94.4% (15.1 / 16.0)
```

This indicates your validator is participating in nearly every ledger consensus round.

#### When They Differ

**Scenario 1: Validation Rate < Ledgers Per Minute**

Your validator is missing some validation rounds.

**Possible causes**:
- Network latency or connectivity issues
- CPU overload causing validation delays
- Sync issues with the network
- Brief outages or restarts

**Action**: Investigate server performance, network connectivity, and logs.

**Scenario 2: Validation Rate ≈ Ledgers Per Minute**

Healthy! Your validator is keeping up with the network.

**Scenario 3: Validation Rate > Ledgers Per Minute**

This should not happen and may indicate:
- Duplicate validations (bug)
- Measurement window mismatch
- Time synchronization issues

**Action**: Check system time (NTP) and monitor logs for errors.

#### Participation Rate

Calculate your validator's participation:

```
Participation % = (Validation Rate / Ledgers Per Minute) × 100
```

**Healthy**: >94%
**Warning**: 80-94% (occasional misses)
**Critical**: <80% (frequent misses, investigate immediately)

---

## Metric Collection Architecture

### Real-time Streams (WebSocket)

- `xrpl_validations_total`
- `xrpl_validation_agreements_*`
- `xrpl_validation_missed_*`
- `xrpl_ledger_sequence`
- `xrpl_ledger_close_time`

**Latency**: <100ms
**Update frequency**: Every ledger (~3-5s)

### Polling (HTTP API)

- `xrpl_server_state`
- `xrpl_server_load_factor`
- `xrpl_server_uptime`
- `xrpl_peers_count`

**Update frequency**:
- `server_info`: Every 5s
- `peers`: Every 60s

### Filesystem Monitoring

- `xrpl_nudb_size_bytes`

**Update frequency**: Every 300s (5 minutes)

### Process Monitoring

- `xrpl_rippled_cpu_percent`

**Update frequency**: Every 5s

---

## Data Persistence

All metrics are stored in VictoriaMetrics with:

**Retention**: 30 days (configurable in docker-compose.yml)
**Resolution**: Native (no downsampling)

**Validation events** are also persisted individually to enable recovery after monitor restarts:
- Metric: `xrpl_validation_event`
- Labels: `validator_key`, `ledger_sequence`, `ledger_hash`, `timestamp`
- Enables reconstruction of 1h/24h agreement windows after restart

---

## Querying Metrics

### VictoriaMetrics API

Query individual metrics:
```bash
curl "http://localhost:8428/api/v1/query?query=xrpl_ledger_sequence"
```

Query rate calculations:
```bash
curl "http://localhost:8428/api/v1/query?query=rate(xrpl_validations_total[5m])*60"
```

### Grafana

All metrics are available in Grafana via the VictoriaMetrics datasource.

**Dashboard**: `XRPL Validator Monitor`
**URL**: http://localhost:3003 (default)

---

## Troubleshooting

### No data for validation metrics

**Check**:
1. Is `VALIDATOR_PUBLIC_KEY` set in `.env`?
2. Is your validator actively validating?
3. Check monitor logs for validation stream errors

### NuDB size shows 0 or N/A

**Check**:
1. Is `RIPPLED_DATA_PATH` set correctly in `.env`?
2. Does the monitor have read access to the rippled data directory?
3. Check monitor logs for filesystem errors

### CPU metric not updating

**Check**:
1. For Docker: Is `DOCKER_GID` correct in `.env`?
2. For Docker: Is `/var/run/docker.sock` mounted?
3. For Native: Does monitor have permission to read process stats?

### Peer count shows 0

**Check**:
1. Is rippled `peers` API enabled in rippled.cfg?
2. If using Docker fallback: Is `RIPPLED_DOCKER_CONTAINER` set?
3. Check monitor logs for peer collection errors

---

## See Also

- [DOCKER.md](DOCKER.md) - Docker deployment guide
- [README.md](README.md) - Project overview and setup
- [Grafana Dashboard](http://localhost:3003) - Live metrics visualization
- [VictoriaMetrics](http://localhost:8428) - Metrics database UI
