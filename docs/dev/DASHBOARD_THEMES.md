# Dashboard Themes

The XRPL Validator Dashboard comes with multiple visual themes to suit different preferences and use cases. During installation, you can select which theme to use as your default dashboard.

## Available Themes

### Dark Theme - Transparent Backgrounds

**File:** `dashboards/xrpl-validator-dark-transparent.json`

![Dark Transparent Theme](../images/dashboard-dark-transparent.png)

**Features:**
- Dark color scheme
- Transparent panel backgrounds
- Clean, minimal aesthetic
- Better integration with dark desktop themes
- Reduced visual clutter

**Best for:**
- Users who prefer minimal UI
- Dark desktop environments
- Reduced eye strain in low-light conditions
- Maximizing focus on data/graphs

---

### Dark Theme - Opaque Backgrounds

**File:** `dashboards/xrpl-validator-dark-opaque.json`

![Dark Opaque Theme](../images/dashboard-dark-opaque.png)

**Features:**
- Dark color scheme
- Solid panel backgrounds
- Clear panel separation
- Traditional dashboard look
- Better contrast in bright environments

**Best for:**
- Users who prefer traditional dashboards
- Better visual separation between panels
- Bright ambient lighting conditions
- Presentations and screenshots

---

## Switching Themes

### During Installation

The installation script will prompt you to select a theme:

```
Select dashboard theme:
1) Dark - Transparent
2) Dark - Opaque
Enter choice [1-2]:
```

The selected theme will be copied to `config/grafana/provisioning/dashboards/xrpl-validator-main.json` and automatically loaded by Grafana.

### After Installation

#### Recommended: Using the Theme Switcher Script

The easiest way to switch themes is using the interactive theme switcher:

```bash
python3 scripts/switch_theme.py
```

The script will prompt you to select a theme:
```
=== XRPL Validator Dashboard Theme Switcher ===

Available themes:
  1) Transparent - Panels with transparent backgrounds
  2) Opaque - Panels with solid dark backgrounds
  3) Exit - Cancel theme switch

Select theme (1, 2, or 3):
```

**Secure Credential Handling:**

After selecting a theme, you'll be prompted for Grafana admin credentials:

```
For real-time dashboard updates, please provide Grafana admin credentials.
Note: Credentials are only used to push the dashboard change via API and are NOT saved.

Grafana username (default: admin):
Grafana password:
```

The script requires admin credentials to push the theme change via Grafana's API for instant updates. Your credentials are:
- ✅ Only used for the API call
- ✅ Never saved to disk or logged
- ✅ Required to have Grafana admin privileges
- ✅ Transmitted securely (password hidden while typing)

**Instant Theme Switching:**

After authentication, the theme will switch **immediately** in Grafana's database. Just refresh your browser to see the changes - no waiting required!

#### Manual Method (Not Recommended)

**Note:** The manual method is less reliable because Grafana's `allowUiUpdates: true` setting means it uses the database version rather than the provisioned file. The theme switcher script above is strongly recommended for consistent results.

To switch themes manually (if the script is unavailable):

```bash
# Switch to transparent theme
cp dashboards/xrpl-validator-dark-transparent.json \
   config/grafana/provisioning/dashboards/xrpl-validator-main.json

# Switch to opaque theme
cp dashboards/xrpl-validator-dark-opaque.json \
   config/grafana/provisioning/dashboards/xrpl-validator-main.json
```

Wait 10+ seconds for Grafana to reload the dashboard, then refresh your browser multiple times. This method may not work consistently due to Grafana's provisioning behavior.

---

## Grafana UI Theme (Light/Dark Mode)

The dashboard themes above are designed for Grafana's **Dark UI mode**. Grafana's light/dark mode is set at the user profile level:

1. Click your profile icon (bottom left in Grafana)
2. Go to Preferences
3. Select UI Theme: Light / Dark / System preference

**Note:** Light mode would require significant color adjustments for proper readability. Users are encouraged to customize themes to their preferences using the instructions below.

---

## Customizing Themes

You can create your own custom themes by:

1. Loading one of the existing themes in Grafana
2. Making your customizations in the UI
3. Exporting the dashboard (Dashboard Settings → JSON Model → Copy to Clipboard)
4. Saving to a new file in the `dashboards/` directory
5. Updating the provisioning config to load your custom theme

**Note:** Panel transparency can be toggled in Grafana UI:
- Edit panel → Panel options → Transparent background (toggle on/off)

---

## Theme Comparison

| Feature | Transparent | Opaque |
|---------|-------------|---------|
| Panel Backgrounds | Transparent | Solid |
| Visual Separation | Minimal | Clear borders |
| Best Lighting | Low/Dark | Any |
| Aesthetic | Minimal, Modern | Traditional |
| Screenshot Quality | May show background | Clean, consistent |

---

---

## Dashboard Features

### Real-Time Updates

The dashboard is configured for **real-time monitoring** with 1-second refresh intervals:

- **Current Ledger** - Updates every 3-5 seconds as ledgers close
- **Ledger Age** - Shows age of last validated ledger
- **State panels** - Instant updates via WebSocket streams
- **Validation metrics** - Real-time tracking with instant queries
- **Validations Sent** - Smart counter tracks validations since rippled restart

**Technical Details:**
- Dashboard refresh rate: 1 second (configurable in Grafana UI)
- Instant queries used for current state panels and validation metrics
- Range queries used for time-series graphs
- Metrics flushed immediately for ledger and validation events

### Dashboard Layout

The dashboard is organized into **4 logical rows**:

**Row 1: Identity & Status**
- State, Uptime, Validation Rate, Release Version, Validator Public Key, XRP Fees

**Row 2: Ledger Metrics**
- Validations Sent, Ledgers Per Minute, Current Ledger, Ledger Age, Load Factor, Peer Disconnects, Ledger DB, Ledger NuDB

**Row 3: Short-term Performance (1 hour)**
- Validation Agreements, Total Peers, Outbound/Inbound/Insane Peers, Peer Latency

**Row 4: Long-term Performance (24 hours)**
- Validation Agreements, Transaction Rate, Proposers, Quorum, Consensus Health, Job Queue

---

**Default Theme:** Dark - Transparent (v3.0)

**Last Updated:** 2025-11-13
