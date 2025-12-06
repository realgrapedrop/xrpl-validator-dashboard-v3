# GitHub Backup Strategy

## Purpose
Regularly sync development progress to private GitHub repository for backup and version control.

## Repository Setup

### Create Private Repository
```bash
# On GitHub, create private repository:
# Name: xrpl-validator-dashboard-v3-dev (private)
# Description: Development repository for v3.0 rewrite
# Private: YES
```

### Add Remote
```bash
cd /home/grapedrop/projects/xrpl-validator-dashboard-v4
git remote add origin git@github.com:YOUR_USERNAME/xrpl-validator-dashboard-v3-dev.git
```

### Initial Push
```bash
git push -u origin main
```

## Sync Strategy

### After Each Milestone
```bash
# Commit your work
git add -A
git commit -m "milestone: Complete Phase X - Component Y"

# Push to GitHub backup
git push origin main
```

### Recommended Sync Points
- ✅ After completing each component
- ✅ After successful integration test
- ✅ At end of each work session
- ✅ Before any major refactoring

## Recovery Plan

### If Local Directory Lost
```bash
# Clone from GitHub
git clone git@github.com:YOUR_USERNAME/xrpl-validator-dashboard-v3-dev.git xrpl-validator-dashboard-v4

cd xrpl-validator-dashboard-v4

# Restore environment
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pip install -r requirements-dev.txt

# Start services
docker compose up -d

# Continue development
```

## When Complete

### At Release Time
1. Complete all development
2. Final push to GitHub backup
3. Archive private dev repo (don't delete - history is valuable)
4. Create public release repo: `xrpl-validator-dashboard-v3`
5. Clean copy from v4 → v3 (no dev history needed in public release)

---

**Status:** Ready for GitHub setup
**Next:** Create private repository and add remote
