# Dashboard Ideas & Roadmap

*Feature backlog organized by category. Items marked HIGH are candidates for near-term implementation.*

**Location:** `.claude/DASHBOARD_IDEAS.md`

---

## Summary by Category

| Category | Features | Top Priority |
|----------|----------|--------------|
| [UNL / Validator List](#unl--validator-list) | 4 | SSL Cert Expiry, UNL Expiration |
| [Peers / Network Topology](#peers--network-topology) | 6 | Peer Version Distribution |
| [Validator Health / Amendments](#validator-health--amendments) | 3 | Amendment Blocked |
| [Network Activity](#network-activity-scope-creep-risk) | 3 | - |
| [Operational / DevOps](#operational--devops) | 2 | Option 10 Pre-flight |

---

## UNL / Validator List

Features related to the Unique Node List and validator list publishers.

| Feature | Description | Data Source | Priority |
|---------|-------------|-------------|----------|
| **SSL Certificate Expiry** | Monitor cert expiry for vl.ripple.com, unl.xrplf.org | Direct SSL check | **HIGH** |
| **UNL Expiration Countdown** | Days until UNL content expires | `/crawl` endpoint | **HIGH** |
| **UNL Status Alert** | Alert if UNL status is not "active" | `/crawl` endpoint | **HIGH** |
| UNL Validator Online Status | Are validators on your UNL online? | External check | Low |

### SSL Certificate Expiry (Detailed)

Monitor SSL certificate expiration for validator list sites defined in `validators.txt`.

**Why it matters:** If a validator list site's SSL certificate expires, rippled may fail to fetch UNL updates, potentially causing your validator to fall out of sync with the network's trusted validator list.

**Data Source:** Parse `[validator_list_sites]` from `/opt/ripple/etc/validators.txt`:
```
[validator_list_sites]
https://vl.ripple.com
https://unl.xrplf.org
```

**Current Status (as of 2025-12-26):**

| Site | Issuer | Expires | Days Left |
|------|--------|---------|-----------|
| vl.ripple.com | Gandi SAS | Sep 28, 2026 | 276 |
| unl.xrplf.org | Google Trust Services | Mar 9, 2026 | 73 |

**Proposed Metrics:**
```prometheus
xrpl_cert_expiry_days{url="vl.ripple.com"} 276
xrpl_cert_expiry_days{url="unl.xrplf.org"} 73
xrpl_cert_valid{url="vl.ripple.com"} 1
```

**Implementation Options:**

| Option | Approach | Pros | Cons |
|--------|----------|------|------|
| A (Recommended) | New `cert_exporter.py` | Clean separation, follows existing pattern | Extra container |
| B | Add to state_exporter | Less overhead | More complex code |
| C | Grafana Infinity plugin | No exporter needed | Plugin dependency |

**Dashboard Panel:** Table showing all sites with expiry dates and color-coded status.

**Thresholds:** Green (>60 days), Yellow (30-60 days), Red (<30 days)

**Alert Rule:**
```yaml
- alert: ValidatorListCertExpiringSoon
  expr: xrpl_cert_expiry_days < 30
  for: 1h
  labels:
    severity: warning
```

**Python Implementation (Tested):**
```python
import ssl
import socket
from datetime import datetime, timezone
from urllib.parse import urlparse

def get_cert_expiry_days(url):
    """Get days until SSL certificate expires for a URL."""
    parsed = urlparse(url)
    hostname = parsed.hostname
    port = parsed.port or 443

    context = ssl.create_default_context()

    with socket.create_connection((hostname, port), timeout=10) as sock:
        with context.wrap_socket(sock, server_hostname=hostname) as ssock:
            cert = ssock.getpeercert()
            expire_date = datetime.strptime(cert['notAfter'], '%b %d %H:%M:%S %Y %Z')
            expire_date = expire_date.replace(tzinfo=timezone.utc)
            now = datetime.now(timezone.utc)
            return (expire_date - now).days

def parse_validator_list_sites(filepath):
    """Parse [validator_list_sites] URLs from validators.txt"""
    urls = []
    in_section = False

    with open(filepath, 'r') as f:
        for line in f:
            line = line.strip()
            if line == '[validator_list_sites]':
                in_section = True
                continue
            if line.startswith('[') and in_section:
                break
            if in_section and line.startswith('http') and not line.startswith('#'):
                urls.append(line)
    return urls
```

**Configuration:**

| Env Variable | Default | Description |
|--------------|---------|-------------|
| `VALIDATORS_FILE` | `/opt/ripple/etc/validators.txt` | Path to validators.txt |
| `CERT_CHECK_INTERVAL` | `21600` (6 hours) | Seconds between checks |
| `EXPORTER_PORT` | `9104` | Prometheus metrics port |

**Docker Volume Mount:**
```yaml
cert-exporter:
  volumes:
    - /opt/ripple/etc/validators.txt:/etc/ripple/validators.txt:ro
```

### UNL Expiration & Status (from /crawl)

**Data Source:** `https://localhost:51235/crawl` (peer protocol port)

**Response Fields:**
```json
{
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

**Note:** SSL Cert Expiry and UNL Expiration are related but different:
- **SSL Cert Expiry** = HTTPS certificate validity (can you connect?)
- **UNL Expiration** = UNL content validity (is the list still fresh?)

---

## Peers / Network Topology

Features related to peer connections and network structure.

| Feature | Description | Data Source | Priority |
|---------|-------------|-------------|----------|
| **Peer Version Distribution** | rippled versions of connected peers | `/crawl` | Medium |
| **Inbound vs Outbound Peers** | Balance of connection types | `/crawl` | Medium |
| **Peer Disconnects Rate** | Connection churn over time | `/crawl` | Medium |
| **Proposers Count** | Validators in last consensus | `/crawl` | Medium |
| Longest Peer Connections | Table of most stable peers | `/crawl` | Low |
| Peer Quality/Geography | Who are your peers, latency | `/crawl` | Low |

### Implementation Notes

- All features require calling the `/crawl` endpoint
- Could add to existing collector or create separate peer-crawler exporter
- Need to handle self-signed certificate (`--insecure` equivalent in Python)
- Collection frequency: every 5-15 min (data doesn't change rapidly)

### Example /crawl Response

```json
{
  "overlay": {
    "active": [
      {
        "ip": "54.70.177.52",
        "public_key": "A1p3orz...",
        "type": "in",
        "uptime": 42961,
        "version": "rippled-2.6.2",
        "complete_ledgers": "100751168-100761168"
      }
    ]
  },
  "server": {
    "peer_disconnects": "24",
    "last_close": {
      "proposers": 35
    }
  }
}
```

### Panel Ideas

| Panel | Type | Query |
|-------|------|-------|
| Peer Version Distribution | Pie/Bar chart | Group by `version` |
| Inbound/Outbound | Stat | Count by `type` |
| Proposers | Stat | `server.last_close.proposers` |

---

## Validator Health / Amendments

Features related to validator operational health and protocol amendments.

| Feature | Description | Data Source | Priority |
|---------|-------------|-------------|----------|
| **Amendment Blocked** | Alert when validator is amendment-blocked | `server_info` | **HIGH** |
| Amendment Voting Tracker | What's being voted on, your vote | `feature` API | Low |
| Key Rotation Reminders | Validator key management | Config file | Low |

### Amendment Blocked (Detailed)

Based on the official [rippled Health Check](https://xrpl.org/docs/references/http-websocket-apis/peer-port-methods/health-check) documentation.

**Current Coverage:**

| Health Check Metric | We Track? | Our Metric Name |
|---------------------|-----------|-----------------|
| `validated_ledger` age | ✅ Yes | `xrpl_ledger_age_seconds` |
| `load_factor` | ✅ Yes | `xrpl_load_factor` |
| `peers` | ✅ Yes | `xrpl_peer_count` |
| `server_state` | ✅ Yes | `xrpl_validator_state_value` |
| **`amendment_blocked`** | ❌ **No** | - |

**Why `amendment_blocked` Matters:**
- When true, your validator is **completely non-functional**
- It can't participate in consensus
- Requires a rippled upgrade to fix
- Easy to miss if you're not actively checking

**Implementation:**
1. Capture `amendment_blocked` from `server_info` as `xrpl_amendment_blocked` (gauge: 0 or 1)
2. Add alert rule: fire when value = 1
3. Add panel to dashboard showing amendment status

---

## Network Activity (Scope Creep Risk)

Features related to XRPL network activity beyond validator health.

| Feature | Description | Data Source | Priority |
|---------|-------------|-------------|----------|
| TX Counts per Minute | Transaction throughput | Ledger subscription | Low |
| Large XRP Movements | Whale alerts (>50K XRP) | TX subscription | Low |
| Fee Levels Over Time | Network congestion | `server_info` | Low |

### Considerations

- **Data source**: Subscribe to all transactions via WebSocket? High volume.
- **Storage impact**: Could balloon VictoriaMetrics.
- **Scope creep**: Is this still a "Validator Dashboard" or becoming a "Network Explorer"?

### Lightweight Alternative

Instead of transaction-level data:
- Transactions per minute (just count from ledger subscription)
- Total XRP moved per hour (aggregate)
- Fee levels over time

This gives network context without storing every transaction.

---

## Operational / DevOps

Features related to dashboard operations and maintenance.

| Feature | Description | Implementation | Priority |
|---------|-------------|----------------|----------|
| **Option 10 Pre-flight Git Check** | Verify `git pull` before updates | manage.sh | Medium |
| Interactive Buttons | Check updates, test alerts | Needs action API | Low |

### Option 10 Pre-flight Git Check (Detailed)

**Current Flow:**
1. User runs `git pull` manually
2. User runs `./manage.sh` → option 10
3. Applies updates

**Proposed Flow:**
1. User runs `./manage.sh` → option 10
2. Script runs `git fetch origin`
3. Compares local HEAD to remote HEAD
4. If behind: warn and exit
5. If up-to-date: proceed

**Implementation:**
```bash
git fetch origin
LOCAL=$(git rev-parse HEAD)
REMOTE=$(git rev-parse origin/main)

if [ "$LOCAL" != "$REMOTE" ]; then
    BEHIND=$(git rev-list HEAD..origin/main --count)
    echo "⚠️  You are $BEHIND commit(s) behind origin/main."
    echo "Run 'git pull' first, then try option 10 again."
    exit
fi
echo "✓ Local repo is up-to-date with origin/main"
```

### Interactive Buttons (cloudspout-button-panel)

Grafana community plugin that can POST to an API on button click.

| Button | Action | Risk Level |
|--------|--------|------------|
| Check for Updates | `git fetch && compare` | Safe |
| Test Alerts | Send test email/webhook | Safe |
| Apply Updates | `git pull && rebuild` | Medium |

**Challenges:**
1. Container access to host - Action API needs to run on host
2. Authentication - Prevent unauthorized actions
3. Safety - "Restart rippled" button is dangerous

---

## Proposed Dashboard Row Structure

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Infrastructure Health (collapsed by default)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  [SSL Cert Status]  [UNL Expiry]  [Amendment Status]
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

Could later expand to:
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Peer Insights (collapsed by default)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  [Version Distribution]  [In/Out Balance]  [Proposers]
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

---

## Notes

- Initial brainstorming: 2025-12-08
- Reorganized by category: 2025-12-26
- SSL Certificate Expiry researched: 2025-12-26
- None are committed features - just possibilities
- Consider scope: "Validator Dashboard" vs "Network Explorer" vs "Validator Toolkit"
