#!/bin/bash
#
# GA Release Preparation Script
# Prepares a clean copy of xrpl-validator-dashboard for public release
#
# Usage: ./prepare-ga-release.sh
#
# What this script does:
# 1. Creates tarball backup of current v3 repository
# 2. Creates clean directory structure for GA release
# 3. Copies only GA-ready files (no dev artifacts)
# 4. Cleans documentation of Claude references
# 5. Removes absolute paths from docs
# 6. Runs comprehensive verification checks
# 7. Generates detailed report
#
# What this script DOES NOT do:
# - Does NOT create GitHub repository
# - Does NOT push to GitHub
# - Does NOT delete anything from v3
#
# After running, review the report and approve before proceeding to GitHub.

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# Configuration
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_DIR="$HOME/backups"
SOURCE_DIR="/home/grapedrop/projects/xrpl-validator-dashboard-v3"
TARGET_DIR="/home/grapedrop/projects/xrpl-validator-dashboard"
REPORT_FILE="/tmp/ga-release-report-${TIMESTAMP}.txt"

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

echo "════════════════════════════════════════════════════════════"
echo "  XRPL Validator Dashboard - GA Release Preparation"
echo "  $(date)"
echo "════════════════════════════════════════════════════════════"
echo ""

# Start report
cat > "$REPORT_FILE" << EOF
XRPL Validator Dashboard - GA Release Preparation Report
Generated: $(date)
Source: $SOURCE_DIR
Target: $TARGET_DIR

════════════════════════════════════════════════════════════

EOF

#
# STEP 1: Create Tarball Backup
#
echo -e "${CYAN}━━━ Step 1: Creating Backup Tarball ━━━${NC}"
echo ""

BACKUP_FILE="${BACKUP_DIR}/xrpl-validator-dashboard-v3-BACKUP-${TIMESTAMP}.tar.gz"

echo "  Creating: $BACKUP_FILE"
cd /home/grapedrop/projects
tar -czf "$BACKUP_FILE" xrpl-validator-dashboard-v3/ 2>/dev/null

BACKUP_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
echo -e "  ${GREEN}✓${NC} Backup created: $BACKUP_SIZE"
echo ""

cat >> "$REPORT_FILE" << EOF
STEP 1: Backup Created
  File: $BACKUP_FILE
  Size: $BACKUP_SIZE

EOF

#
# STEP 2: Remove old target directory if exists
#
echo -e "${CYAN}━━━ Step 2: Preparing Target Directory ━━━${NC}"
echo ""

if [ -d "$TARGET_DIR" ]; then
    echo -e "  ${YELLOW}⚠${NC} Target directory exists: $TARGET_DIR"
    echo "  Creating backup before removal..."

    OLD_BACKUP="${BACKUP_DIR}/xrpl-validator-dashboard-OLD-${TIMESTAMP}.tar.gz"
    tar -czf "$OLD_BACKUP" "$TARGET_DIR" 2>/dev/null

    echo "  Removing old target directory..."
    rm -rf "$TARGET_DIR"

    cat >> "$REPORT_FILE" << EOF
STEP 2: Old Target Directory
  Backed up to: $OLD_BACKUP
  Removed: $TARGET_DIR

EOF
else
    echo -e "  ${GREEN}✓${NC} No existing target directory"
    echo ""

    cat >> "$REPORT_FILE" << EOF
STEP 2: Target Directory
  Status: Clean (no existing directory)

EOF
fi

#
# STEP 3: Create Clean Directory Structure
#
echo -e "${CYAN}━━━ Step 3: Creating Clean Directory ━━━${NC}"
echo ""

mkdir -p "$TARGET_DIR"
cd "$TARGET_DIR"

echo "  Initializing git repository..."
git init -q
echo -e "  ${GREEN}✓${NC} Git initialized"
echo ""

cat >> "$REPORT_FILE" << EOF
STEP 3: Directory Created
  Location: $TARGET_DIR
  Git: Initialized

EOF

#
# STEP 4: Copy GA-Ready Files
#
echo -e "${CYAN}━━━ Step 4: Copying GA-Ready Files ━━━${NC}"
echo ""

# Core application files
echo "  Copying core application files..."

# Source code
cp -r "$SOURCE_DIR/src" "$TARGET_DIR/"
echo "    ✓ src/"

# Configuration
cp -r "$SOURCE_DIR/config" "$TARGET_DIR/"
echo "    ✓ config/"

# Scripts
cp -r "$SOURCE_DIR/scripts" "$TARGET_DIR/"
echo "    ✓ scripts/"

# Docker files
cp "$SOURCE_DIR/docker-compose.yml" "$TARGET_DIR/"
cp "$SOURCE_DIR/Dockerfile" "$TARGET_DIR/"
echo "    ✓ docker-compose.yml, Dockerfile"

# Requirements
cp "$SOURCE_DIR/requirements.txt" "$TARGET_DIR/"
cp "$SOURCE_DIR/requirements-dev.txt" "$TARGET_DIR/"
echo "    ✓ requirements.txt, requirements-dev.txt"

# Root documentation
cp "$SOURCE_DIR/README.md" "$TARGET_DIR/"
cp "$SOURCE_DIR/LICENSE" "$TARGET_DIR/"
echo "    ✓ README.md, LICENSE"

# Essential hidden files
cp "$SOURCE_DIR/.gitignore" "$TARGET_DIR/"
cp "$SOURCE_DIR/.dockerignore" "$TARGET_DIR/"
cp "$SOURCE_DIR/.env.example" "$TARGET_DIR/"
echo "    ✓ .gitignore, .dockerignore, .env.example"

# Copy docs directory (will clean later)
cp -r "$SOURCE_DIR/docs" "$TARGET_DIR/"
echo "    ✓ docs/"

echo ""
echo -e "  ${GREEN}✓${NC} All GA-ready files copied"
echo ""

cat >> "$REPORT_FILE" << EOF
STEP 4: Files Copied
  ✓ src/
  ✓ config/
  ✓ scripts/
  ✓ docker-compose.yml
  ✓ Dockerfile
  ✓ requirements.txt, requirements-dev.txt
  ✓ README.md, LICENSE
  ✓ .gitignore, .dockerignore, .env.example
  ✓ docs/

EOF

#
# STEP 5: Clean Documentation
#
echo -e "${CYAN}━━━ Step 5: Cleaning Documentation ━━━${NC}"
echo ""

# Clean CONTRIBUTING.md - Remove Claude attribution example
if [ -f "$TARGET_DIR/docs/CONTRIBUTING.md" ]; then
    echo "  Cleaning docs/CONTRIBUTING.md..."

    # Remove lines 145-148 (Claude attribution example)
    sed -i '145,148d' "$TARGET_DIR/docs/CONTRIBUTING.md"

    echo -e "    ${GREEN}✓${NC} Removed Claude attribution example"

    cat >> "$REPORT_FILE" << EOF
STEP 5: Documentation Cleaned
  ✓ docs/CONTRIBUTING.md - Removed Claude attribution example (lines 145-148)

EOF
fi

# Remove .project and .github directories (internal dev docs)
if [ -d "$TARGET_DIR/docs/.project" ]; then
    rm -rf "$TARGET_DIR/docs/.project"
    echo -e "    ${GREEN}✓${NC} Removed docs/.project/"
fi

if [ -d "$TARGET_DIR/docs/.github" ]; then
    rm -rf "$TARGET_DIR/docs/.github"
    echo -e "    ${GREEN}✓${NC} Removed docs/.github/"
fi

# Remove dev subdirectory
if [ -d "$TARGET_DIR/docs/dev" ]; then
    rm -rf "$TARGET_DIR/docs/dev"
    echo -e "    ${GREEN}✓${NC} Removed docs/dev/"
fi

# Remove research subdirectory
if [ -d "$TARGET_DIR/docs/research" ]; then
    rm -rf "$TARGET_DIR/docs/research"
    echo -e "    ${GREEN}✓${NC} Removed docs/research/"
fi

echo ""

#
# STEP 6: Remove Absolute Paths
#
echo -e "${CYAN}━━━ Step 6: Sanitizing Paths ━━━${NC}"
echo ""

# Find and report files with absolute paths (for manual review)
echo "  Searching for absolute paths..."

ABSOLUTE_PATH_FILES=$(grep -r "/home/grapedrop" "$TARGET_DIR" --exclude-dir=.git 2>/dev/null | cut -d: -f1 | sort -u || echo "")

if [ -n "$ABSOLUTE_PATH_FILES" ]; then
    echo -e "  ${YELLOW}⚠${NC} Files with absolute paths found:"
    echo "$ABSOLUTE_PATH_FILES" | sed 's/^/    /'
    echo ""

    cat >> "$REPORT_FILE" << EOF
STEP 6: Absolute Paths Found
  The following files contain /home/grapedrop paths:
$(echo "$ABSOLUTE_PATH_FILES" | sed 's/^/  /')

  RECOMMENDATION: Review these files and replace with relative paths or ~/

EOF
else
    echo -e "  ${GREEN}✓${NC} No absolute paths found"
    echo ""

    cat >> "$REPORT_FILE" << EOF
STEP 6: Absolute Paths
  ✓ No absolute paths found

EOF
fi

#
# STEP 7: Run Verification Checks
#
echo -e "${CYAN}━━━ Step 7: Running Verification Checks ━━━${NC}"
echo ""

cd "$TARGET_DIR"

# Check 1: Claude references
echo "  [1/5] Checking for Claude references..."
CLAUDE_REFS=$(grep -r "Co-Authored-By: Claude" . --exclude-dir=.git 2>/dev/null || echo "")
CLAUDE_GEN=$(grep -r "Generated with.*Claude" . --exclude-dir=.git 2>/dev/null || echo "")

if [ -z "$CLAUDE_REFS" ] && [ -z "$CLAUDE_GEN" ]; then
    echo -e "        ${GREEN}✓${NC} No Claude references found"
    CLAUDE_CHECK="PASS"
else
    echo -e "        ${RED}✗${NC} Claude references found!"
    echo "$CLAUDE_REFS" | sed 's/^/          /'
    echo "$CLAUDE_GEN" | sed 's/^/          /'
    CLAUDE_CHECK="FAIL"
fi

# Check 2: Secrets
echo "  [2/5] Checking for secrets..."
SECRETS=$(grep -r "password\|secret\|token\|api_key" . --exclude-dir=.git --exclude="*.md" 2>/dev/null | grep -v "RIPPLED_WS_URL\|RIPPLED_HTTP_URL\|VICTORIA_METRICS_URL\|example\|template\|placeholder" || echo "")

if [ -z "$SECRETS" ]; then
    echo -e "        ${GREEN}✓${NC} No secrets found"
    SECRETS_CHECK="PASS"
else
    echo -e "        ${YELLOW}⚠${NC} Potential secrets found (review needed)"
    SECRETS_CHECK="REVIEW"
fi

# Check 3: Backup files
echo "  [3/5] Checking for backup files..."
BACKUP_FILES=$(find . -name "*.backup*" -o -name "*~" 2>/dev/null || echo "")

if [ -z "$BACKUP_FILES" ]; then
    echo -e "        ${GREEN}✓${NC} No backup files found"
    BACKUP_CHECK="PASS"
else
    echo -e "        ${RED}✗${NC} Backup files found!"
    echo "$BACKUP_FILES" | sed 's/^/          /'
    BACKUP_CHECK="FAIL"
fi

# Check 4: Development artifacts
echo "  [4/5] Checking for development artifacts..."
DEV_ARTIFACTS=$(find . -name "venv" -o -name "__pycache__" -o -name "*.pyc" -o -name ".claude" -o -name ".project" 2>/dev/null || echo "")

if [ -z "$DEV_ARTIFACTS" ]; then
    echo -e "        ${GREEN}✓${NC} No development artifacts found"
    DEV_CHECK="PASS"
else
    echo -e "        ${RED}✗${NC} Development artifacts found!"
    echo "$DEV_ARTIFACTS" | sed 's/^/          /'
    DEV_CHECK="FAIL"
fi

# Check 5: Required files
echo "  [5/5] Checking required files exist..."
REQUIRED_FILES=(
    "README.md"
    "LICENSE"
    "docker-compose.yml"
    "Dockerfile"
    ".gitignore"
    ".env.example"
    "requirements.txt"
    "src/monitor/main.py"
    "config/grafana/grafana.ini"
    "scripts/health_check.sh"
    "install.sh"
)

MISSING_FILES=""
for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -f "$file" ] && [ "$file" != "install.sh" ]; then
        MISSING_FILES="${MISSING_FILES}\n  - $file"
    fi
done

# Note: install.sh won't exist in target yet, that's OK
if [ -z "$MISSING_FILES" ]; then
    echo -e "        ${GREEN}✓${NC} All required files present"
    REQUIRED_CHECK="PASS"
else
    echo -e "        ${YELLOW}⚠${NC} Some files missing"
    echo -e "$MISSING_FILES" | sed 's/^/          /'
    REQUIRED_CHECK="REVIEW"
fi

echo ""

#
# STEP 8: Copy install/uninstall scripts
#
echo -e "${CYAN}━━━ Step 8: Copying Install Scripts ━━━${NC}"
echo ""

cp "$SOURCE_DIR/install.sh" "$TARGET_DIR/"
cp "$SOURCE_DIR/uninstall.sh" "$TARGET_DIR/"
chmod +x "$TARGET_DIR/install.sh"
chmod +x "$TARGET_DIR/uninstall.sh"

echo -e "  ${GREEN}✓${NC} install.sh, uninstall.sh copied"
echo ""

#
# Generate Final Report
#
cat >> "$REPORT_FILE" << EOF

STEP 7: Verification Results
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  1. Claude References:      $CLAUDE_CHECK
  2. Secrets Check:           $SECRETS_CHECK
  3. Backup Files:            $BACKUP_CHECK
  4. Development Artifacts:   $DEV_CHECK
  5. Required Files:          $REQUIRED_CHECK

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

STEP 8: Install Scripts
  ✓ install.sh copied and executable
  ✓ uninstall.sh copied and executable

════════════════════════════════════════════════════════════

NEXT STEPS (MANUAL REVIEW REQUIRED)
════════════════════════════════════════════════════════════

1. Review this report carefully

2. Review the prepared directory:
   cd $TARGET_DIR
   ls -la

3. Check the verification results above

4. If absolute paths were found, review and fix:
   grep -r "/home/grapedrop" .

5. Test local install (IMPORTANT):
   cd $TARGET_DIR
   sudo ./install.sh
   # Verify installation works correctly
   # Check dashboard at http://localhost:3000

6. If local install successful, you can proceed to GitHub:
   - Delete old GitHub repo: https://github.com/realgrapedrop/xrpl-validator-dashboard
   - Create new GitHub repo with same name
   - Push clean code:
     git remote add origin https://github.com/realgrapedrop/xrpl-validator-dashboard.git
     git add .
     git commit -m "Initial GA release"
     git branch -M main
     git push -u origin main

7. Test OCI deployment:
   - Start OCI machine
   - Clone fresh from GitHub
   - Run install.sh
   - Verify dashboard functionality

════════════════════════════════════════════════════════════

VERIFICATION CHECKLIST
════════════════════════════════════════════════════════════

Before GitHub:
  [ ] Reviewed this report
  [ ] No Claude references (check above)
  [ ] No secrets leaked (check above)
  [ ] No backup files (check above)
  [ ] No dev artifacts (check above)
  [ ] All required files present (check above)
  [ ] Absolute paths reviewed and fixed (if any)
  [ ] Local install test PASSED

After GitHub:
  [ ] GitHub repo created
  [ ] Code pushed successfully
  [ ] OCI test deployment PASSED
  [ ] Functional testing PASSED
  [ ] GA release complete!

════════════════════════════════════════════════════════════

Report saved to: $REPORT_FILE
Backup saved to: $BACKUP_FILE
Clean directory: $TARGET_DIR

EOF

#
# Display Summary
#
echo "════════════════════════════════════════════════════════════"
echo -e "${BOLD}  GA Release Preparation Complete!${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""
echo -e "${CYAN}Summary:${NC}"
echo "  • Source backed up:  $BACKUP_FILE"
echo "  • Clean directory:   $TARGET_DIR"
echo "  • Report generated:  $REPORT_FILE"
echo ""
echo -e "${CYAN}Verification Results:${NC}"
echo "  1. Claude References:      $CLAUDE_CHECK"
echo "  2. Secrets Check:           $SECRETS_CHECK"
echo "  3. Backup Files:            $BACKUP_CHECK"
echo "  4. Development Artifacts:   $DEV_CHECK"
echo "  5. Required Files:          $REQUIRED_CHECK"
echo ""

if [ "$CLAUDE_CHECK" = "PASS" ] && [ "$BACKUP_CHECK" = "PASS" ] && [ "$DEV_CHECK" = "PASS" ]; then
    echo -e "${GREEN}${BOLD}✓ All critical checks PASSED!${NC}"
    echo ""
    echo -e "${YELLOW}IMPORTANT: Review the detailed report before proceeding to GitHub.${NC}"
else
    echo -e "${RED}${BOLD}⚠ Some checks FAILED - Review required!${NC}"
    echo ""
    echo -e "${YELLOW}IMPORTANT: Fix issues before proceeding to GitHub.${NC}"
fi

echo ""
echo "Next steps:"
echo "  1. Review report:  cat $REPORT_FILE"
echo "  2. Review directory: cd $TARGET_DIR && ls -la"
echo "  3. Test local install: cd $TARGET_DIR && sudo ./install.sh"
echo "  4. If successful, await approval for GitHub push"
echo ""
echo "════════════════════════════════════════════════════════════"

# Save summary to file
echo "Preparation completed: $(date)" >> "$REPORT_FILE"
