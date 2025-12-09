# Dashboard Ideas & Roadmap

*Brainstorming ideas for future features. Items marked with priority are candidates for implementation.*

---

## Peer Crawler Metrics (NEW - from `/crawl` endpoint)

The peer crawler endpoint provides rich data about network topology and peer health. Currently untapped by the dashboard.

**Data Source:** `https://localhost:51235/crawl` (peer protocol port)

### High Priority - Alerts

| Feature | Description | Implementation |
|---------|-------------|----------------|
| **UNL Expiration Alert** | Alert X days before UNL expires | Extract `unl.publisher_lists[].expiration`, alert if < 30 days |
| **UNL Status Alert** | Alert if UNL not "active" | Check `unl.validator_list.status` |

### Medium Priority - Dashboard Panels

| Feature | Description | Panel Type |
|---------|-------------|------------|
| **Peer Version Distribution** | Show rippled versions of connected peers | Pie chart or bar chart |
| **Inbound vs Outbound Peers** | Balance of connection types | Stat panels (e.g., "In: 12 / Out: 9") |
| **Peer Disconnects Rate** | Track `server.peer_disconnects` over time | Time series, detect connection churn |
| **UNL Expiration Countdown** | Days until UNL needs refresh | Stat panel with thresholds |
| **Proposers Count** | `server.last_close.proposers` | Stat panel (network health indicator) |

### Low Priority - Nice to Have

| Feature | Description | Notes |
|---------|-------------|-------|
| **Longest Peer Connections** | Table of most stable peers | Shows connection stability |
| **Average Peer Uptime** | Mean connection duration | Requires aggregation |
| **Peer Ledger Depth** | Full-history vs pruned peers | From `complete_ledgers` ranges |

### Implementation Notes

- Requires new collection logic (call `/crawl` endpoint)
- Could add to existing collector or create separate peer-crawler exporter
- Need to handle self-signed certificate (`--insecure` equivalent in Python)
- Consider collection frequency (every 5 min? 15 min?) - this data doesn't change rapidly

### Example Response Fields

```json
{
  "overlay": {
    "active": [
      {
        "ip": "54.70.177.52",
        "public_key": "A1p3orz...",
        "type": "in",           // inbound connection
        "uptime": 42961,        // seconds connected
        "version": "rippled-2.6.2",
        "complete_ledgers": "100751168-100761168"
      }
    ]
  },
  "server": {
    "peer_disconnects": "24",   // total since start
    "last_close": {
      "proposers": 35           // validators in last consensus
    }
  },
  "unl": {
    "validator_list": {
      "status": "active",
      "expiration": "2026-Mar-11 15:55:38"
    },
    "publisher_lists": [
      {
        "uri": "https://vl.ripple.com",
        "expiration": "2026-Nov-11 17:10:55"
      }
    ]
  }
}
```

---

## Network Activity Row

A new dashboard row showing XRPL network activity beyond just validator health.

### Potential Panels

- **Large XRP Movements** (>50K XRP)
  - Amounts, timestamps
  - Time series visualization
  - Could correlate with load factor spikes

- **Transaction Activity**
  - Payments, escrows, etc.
  - Transactions per minute

- **DEX/AMM Activity**
  - Offers created/cancelled
  - Liquidity movements

### Considerations

- **Data source**: Subscribe to all transactions via WebSocket? High volume.
- **Storage impact**: Could balloon VictoriaMetrics. Consider aggregating (tx/min, XRP/hour) instead of storing individual transactions.
- **Scope creep**: Is this still a "Validator Dashboard" or becoming a "Network Explorer"?

### Lightweight Alternative

Instead of transaction-level data:
- Transactions per minute (just count from ledger subscription)
- Total XRP moved per hour (aggregate)
- Fee levels over time

This gives network context without storing every transaction.

---

## Operator Tools (Validator Toolkit)

Tools that help validator operators beyond just monitoring.

### Peer Crawler/Analysis

- Who are your peers? Geographic distribution?
- Peer quality scores (latency, uptime)
- "Bad peer" detection (consistently slow, drops connections)
- Network topology visualization

### UNL Health

- Are validators on your UNL online?
- Their agreement rates
- Alert if UNL validators go offline

### Amendment Tracking

- What amendments are being voted on?
- Your validator's vote status
- % of validators supporting each amendment
- Alert when amendments approaching activation

### Validator Key Management (view only)

- Key rotation reminders
- Domain verification status
- TOML file validation

### Network Comparison

- How does your validator compare to others?
- Are you behind on ledger sequence?
- Latency to well-known validators

---

## Interactive Buttons (cloudspout-button-panel)

Grafana community plugin that can POST to an API on button click.

### Potential Actions

| Button | Action | Risk Level |
|--------|--------|------------|
| Check for Updates | `git fetch && compare` | Safe |
| Apply Updates | `git pull && rebuild` | Medium |
| Vote on Amendment | Modify cfg, reload rippled | Medium |
| Restart rippled | `systemctl restart rippled` | High |
| Peer Crawler | Run crawl, display results | Safe |
| Test Alerts | Send test email/webhook | Safe |

### Architecture Required

```
┌─────────────────────────────────────────────────────────────┐
│                      Grafana                                 │
│  ┌─────────────────────────────────────────────────────┐    │
│  │  Button Panel                                        │    │
│  │  [Check Updates]  [Apply Updates]  [Vote]            │    │
│  └──────────────────────┬──────────────────────────────┘    │
└─────────────────────────┼───────────────────────────────────┘
                          │ POST /api/actions/...
                          ▼
┌─────────────────────────────────────────────────────────────┐
│              Action API (new container or in collector)      │
│                                                              │
│  POST /api/actions/check-updates                            │
│  POST /api/actions/apply-updates                            │
│  POST /api/actions/vote-amendment                           │
└─────────────────────────────────────────────────────────────┘
```

### Challenges

1. **Container access to host** - Action API needs to run git/manage.sh on the host, not inside container
2. **Authentication** - Need to prevent unauthorized actions
3. **Feedback loop** - How does user know action succeeded?
4. **Safety** - "Restart rippled" button is tempting but dangerous (one mis-click = validator offline)

---

## XRP Pulse Integration

Existing XRP Pulse dashboard code could be referenced/improved for network activity features.

*Location: To be documented*

---

## Missing Health Check Metric: `amendment_blocked`

Based on the official [rippled Health Check](https://xrpl.org/docs/references/http-websocket-apis/peer-port-methods/health-check) documentation.

### Current Coverage

| Health Check Metric | We Track? | Our Metric Name |
|---------------------|-----------|-----------------|
| `validated_ledger` age | ✅ Yes | `xrpl_ledger_age_seconds`, `xrpl_ledger_age_realtime` |
| `load_factor` | ✅ Yes | `xrpl_load_factor`, `xrpl_load_factor_realtime` |
| `peers` | ✅ Yes | `xrpl_peer_count`, `xrpl_peer_count_realtime` |
| `server_state` | ✅ Yes | `xrpl_state_realtime_value`, `xrpl_validator_state_value` |
| **`amendment_blocked`** | ❌ **No** | - |

### Why `amendment_blocked` Matters

- When true, your validator is **completely non-functional**
- It can't participate in consensus
- Requires a rippled upgrade to fix
- Easy to miss if you're not actively checking

### Implementation

The `server_info` response includes an `amendment_blocked` field. We could:

1. Capture it as `xrpl_amendment_blocked` (gauge: 0 or 1)
2. Add alert rule: fire when value = 1
3. Add panel to dashboard showing amendment status

---

## Enhancement: Option 10 Pre-flight Git Check

Add a check to option 10 "Apply Updates" that verifies the user has pulled latest changes before applying.

### Current Flow
1. User runs `git pull` manually
2. User runs `./manage.sh` → option 10
3. Prompts for Grafana creds, backup preference
4. Applies updates

### Proposed Flow
1. User runs `./manage.sh` → option 10
2. Script runs `git fetch origin` to get latest remote info
3. Compares local HEAD to remote HEAD
4. If behind: warn user and exit with instructions
5. If up-to-date: proceed with Grafana creds, backup, apply

### Implementation

```bash
# Fetch latest info from remote (doesn't change local files)
git fetch origin

# Compare local HEAD to remote HEAD
LOCAL=$(git rev-parse HEAD)
REMOTE=$(git rev-parse origin/main)

if [ "$LOCAL" != "$REMOTE" ]; then
    # Check how many commits behind
    BEHIND=$(git rev-list HEAD..origin/main --count)

    echo "⚠️  You are $BEHIND commit(s) behind origin/main."
    echo ""
    echo "Run 'git pull' first to download updates, then try option 10 again."
    echo ""
    echo "To see what changed:"
    echo "  git log HEAD..origin/main --oneline"
    exit
fi

# If we get here, local is up-to-date
echo "✓ Local repo is up-to-date with origin/main"
# Proceed with Grafana creds, backup, apply...
```

### User Experience

**If behind:**
```
⚠️  You are 3 commit(s) behind origin/main.

Run 'git pull' first to download updates, then try option 10 again.

To see what changed:
  git log HEAD..origin/main --oneline
```

**If up-to-date:**
```
✓ Local repo is up-to-date with origin/main

Proceeding with update...
```

### Edge Cases
- No internet / fetch fails → warn but allow proceeding (might be offline install)
- Not a git repo → skip check, proceed anyway
- Git not installed → skip check, proceed anyway

---

## Notes

- These ideas came from brainstorming session on 2025-12-08
- None are committed features - just possibilities
- Consider scope: "Validator Dashboard" vs "Network Explorer" vs "Validator Toolkit"
