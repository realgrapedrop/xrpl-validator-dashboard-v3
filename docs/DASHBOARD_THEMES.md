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

Select theme (1 or 2):
```

After selecting a theme, wait 10 seconds for Grafana to reload the dashboard, then refresh your browser to see the changes.

#### Manual Method

To switch themes manually:

```bash
# Switch to transparent theme
cp dashboards/xrpl-validator-dark-transparent.json \
   config/grafana/provisioning/dashboards/xrpl-validator-main.json

# Switch to opaque theme
cp dashboards/xrpl-validator-dark-opaque.json \
   config/grafana/provisioning/dashboards/xrpl-validator-main.json
```

Wait 10 seconds for Grafana to reload the dashboard, then refresh your browser (no restart needed).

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

**Default Theme:** Dark - Transparent (v4.0)

**Last Updated:** 2025-11-12
