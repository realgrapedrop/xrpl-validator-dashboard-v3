# Dashboard Ideas

*Brainstorming ideas for future features. Not committed roadmap items - just possibilities to explore.*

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

## Notes

- These ideas came from brainstorming session on 2025-12-08
- None are committed features - just possibilities
- Consider scope: "Validator Dashboard" vs "Network Explorer" vs "Validator Toolkit"
