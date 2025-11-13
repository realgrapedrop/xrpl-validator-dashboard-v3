#!/usr/bin/env python3
"""
Switch between Grafana dashboard themes (transparent vs opaque).
Cross-platform theme switcher for XRPL Validator Dashboard.
"""

import shutil
import sys
from pathlib import Path


def main():
    # Define paths relative to project root
    project_root = Path(__file__).parent.parent
    transparent_template = project_root / "dashboards" / "xrpl-validator-dark-transparent.json"
    opaque_template = project_root / "dashboards" / "xrpl-validator-dark-opaque.json"
    active_dashboard = project_root / "config" / "grafana" / "provisioning" / "dashboards" / "xrpl-validator-main.json"

    # Verify templates exist
    if not transparent_template.exists():
        print(f"ERROR: Transparent template not found: {transparent_template}")
        sys.exit(1)
    if not opaque_template.exists():
        print(f"ERROR: Opaque template not found: {opaque_template}")
        sys.exit(1)

    print("=== XRPL Validator Dashboard Theme Switcher ===")
    print("")
    print("Available themes:")
    print("  1) Transparent - Panels with transparent backgrounds")
    print("  2) Opaque - Panels with solid dark backgrounds")
    print("  3) Exit - Cancel theme switch")
    print("")

    try:
        choice = input("Select theme (1, 2, or 3): ").strip()
    except (KeyboardInterrupt, EOFError):
        print("\nCancelled.")
        sys.exit(0)

    if choice == "3":
        print("\nExiting without changes.")
        sys.exit(0)
    elif choice == "1":
        print("")
        print("Switching to Transparent theme...")
        shutil.copy2(transparent_template, active_dashboard)
        theme_name = "Transparent"
    elif choice == "2":
        print("")
        print("Switching to Opaque theme...")
        shutil.copy2(opaque_template, active_dashboard)
        theme_name = "Opaque"
    else:
        print("ERROR: Invalid choice. Please select 1, 2, or 3.")
        sys.exit(1)

    print(f"✓ Switched to {theme_name} theme")
    print("")
    print("Wait 10 seconds for Grafana to reload the dashboard, then refresh your browser.")
    print("Dashboard URL: http://localhost:3003/d/xrpl-validator-monitor-full")
    print("")


if __name__ == "__main__":
    main()
