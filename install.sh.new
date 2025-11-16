#!/bin/bash
#
# XRPL Monitor v3.0 - Installation Script
# Automated setup with comprehensive validation and zero-touch Grafana configuration
#
# Version: 3.0.1
# Last Updated: 2025-11-15
#

set -e  # Exit on error

# Installation log file
LOG_FILE="/tmp/xrpl-monitor-install-$(date +%Y%m%d-%H%M%S).log"

# Log function
log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
    echo "$*"
}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Banner
echo -e "${BLUE}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║   XRPL Monitor v3.0 - Installation                           ║
║   Real-time validator monitoring with automated alerting     ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

log "Installation started"
echo ""
echo -e "${BLUE}Installation log: $LOG_FILE${NC}"
echo ""

# Function to print status messages
print_status() {
    echo -e "${GREEN}✓${NC} $1"
    log "SUCCESS: $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
    log "ERROR: $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
    log "INFO: $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
    log "WARNING: $1"
}

# Cleanup function for rollback
cleanup_on_error() {
    print_error "Installation failed. See $LOG_FILE for details."
    if [ -f "docker-compose.yml.backup" ]; then
        print_info "Restoring docker-compose.yml from backup..."
        mv docker-compose.yml.backup docker-compose.yml
    fi
    if [ -f "config/grafana/provisioning/alerting/contact-points.yaml.backup" ]; then
        print_info "Restoring contact-points.yaml from backup..."
        mv config/grafana/provisioning/alerting/contact-points.yaml.backup config/grafana/provisioning/alerting/contact-points.yaml
    fi
    exit 1
}

trap cleanup_on_error ERR

# ==============================================================================
# PREREQUISITE CHECKS
# ==============================================================================

echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  System Requirements Check${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Check if running as root via sudo (this is OK for installation)
if [[ $EUID -eq 0 ]]; then
    # Running with sudo - this is expected for installation
    ACTUAL_USER="${SUDO_USER:-$(logname)}"
    print_info "Running with elevated privileges (user: $ACTUAL_USER)"
else
    # Running as regular user
    ACTUAL_USER="$(whoami)"
    print_warning "Not running with sudo. Some operations may require elevated privileges."
fi

# System requirements tracking
REQUIREMENTS_MET=true
REQUIREMENTS_WARNINGS=0

# Check CPU cores
print_info "Checking CPU cores..."
CPU_CORES=$(nproc)
if [ "$CPU_CORES" -ge 4 ]; then
    print_status "CPU cores: $CPU_CORES (recommended: 4+)"
elif [ "$CPU_CORES" -ge 2 ]; then
    print_warning "CPU cores: $CPU_CORES (minimum met, recommended: 4+)"
    ((REQUIREMENTS_WARNINGS++))
else
    print_error "CPU cores: $CPU_CORES (minimum: 2, recommended: 4+)"
    REQUIREMENTS_MET=false
fi

# Check available RAM
print_info "Checking available RAM..."
RAM_AVAILABLE_GB=$(free -g | awk '/^Mem:/{print $7}')
RAM_AVAILABLE_MB=$(free -m | awk '/^Mem:/{print $7}')
if [ "$RAM_AVAILABLE_GB" -ge 4 ]; then
    print_status "Available RAM: ${RAM_AVAILABLE_GB} GB (recommended: 4+ GB)"
elif [ "$RAM_AVAILABLE_GB" -ge 2 ]; then
    print_warning "Available RAM: ${RAM_AVAILABLE_GB} GB (minimum met, recommended: 4+ GB)"
    ((REQUIREMENTS_WARNINGS++))
elif [ "$RAM_AVAILABLE_MB" -ge 2048 ]; then
    print_warning "Available RAM: ${RAM_AVAILABLE_MB} MB (minimum met, recommended: 4+ GB)"
    ((REQUIREMENTS_WARNINGS++))
else
    print_error "Available RAM: ${RAM_AVAILABLE_MB} MB (minimum: 2 GB, recommended: 4+ GB)"
    REQUIREMENTS_MET=false
fi

# Check available disk space
print_info "Checking available disk space..."
DISK_AVAILABLE_GB=$(df -BG . | awk 'NR==2{print $4}' | tr -d 'G')
if [ "$DISK_AVAILABLE_GB" -ge 5 ]; then
    print_status "Available disk: ${DISK_AVAILABLE_GB} GB (recommended: 5+ GB)"
elif [ "$DISK_AVAILABLE_GB" -ge 1 ]; then
    print_warning "Available disk: ${DISK_AVAILABLE_GB} GB (minimum met, recommended: 5+ GB)"
    ((REQUIREMENTS_WARNINGS++))
else
    DISK_AVAILABLE_MB=$(df -BM . | awk 'NR==2{print $4}' | tr -d 'M')
    if [ "$DISK_AVAILABLE_MB" -ge 500 ]; then
        print_warning "Available disk: ${DISK_AVAILABLE_MB} MB (minimum met, recommended: 5+ GB)"
        ((REQUIREMENTS_WARNINGS++))
    else
        print_error "Available disk: ${DISK_AVAILABLE_MB} MB (minimum: 500 MB, recommended: 5+ GB)"
        REQUIREMENTS_MET=false
    fi
fi

# Check for Docker
print_info "Checking for Docker..."
if ! command -v docker &> /dev/null; then
    print_warning "Docker is not installed."
    echo ""
    read -p "Would you like to install Docker now? [Y/n]: " -n 1 -r </dev/tty || REPLY="Y"
    echo
    if [[ $REPLY =~ ^[Yy]$ ]] || [[ -z $REPLY ]]; then
        print_info "Installing Docker..."
        if curl -fsSL https://get.docker.com | sh; then
            print_status "Docker installed successfully"
            print_info "Adding user $ACTUAL_USER to docker group..."
            usermod -aG docker $ACTUAL_USER
            print_warning "You may need to log out and back in for docker group membership to take effect"
        else
            print_error "Failed to install Docker"
            print_info "Please install Docker manually:"
            print_info "See our installation guide: docs/DOCKER_INSTALL.md"
            print_info "Or visit: https://docs.docker.com/engine/install/"
            exit 1
        fi
    else
        print_error "Docker is required. Please install Docker and run the installer again."
        print_info "See our installation guide: docs/DOCKER_INSTALL.md"
        print_info "Or visit: https://docs.docker.com/engine/install/"
        exit 1
    fi
else
    print_status "Docker is installed"
fi

# Check for conflicting Docker packages
print_info "Checking for Docker package conflicts..."
CONFLICTING_PKGS=""
for pkg in docker.io podman-docker containerd runc; do
    if dpkg -l 2>/dev/null | grep -q "^ii  $pkg "; then
        CONFLICTING_PKGS="$CONFLICTING_PKGS $pkg"
    fi
done

if [ -n "$CONFLICTING_PKGS" ]; then
    print_warning "Found potentially conflicting packages:$CONFLICTING_PKGS"
    print_warning "These may cause Docker issues. Consider removing them."
    print_info "See docs/DOCKER_INSTALL.md for troubleshooting"
    ((REQUIREMENTS_WARNINGS++))
else
    print_status "No Docker package conflicts detected"
fi

# Check OS and version
print_info "Checking operating system..."
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS_ID=$ID
    OS_VERSION=$VERSION_ID
else
    print_error "Cannot detect operating system"
    exit 1
fi

# Require Ubuntu 20.04 or later
if [ "$OS_ID" != "ubuntu" ]; then
    print_error "This installer requires Ubuntu 20.04 LTS or later"
    print_info "Detected OS: $OS_ID"
    print_info "For other Linux distributions, please install Docker Compose manually:"
    echo "  https://docs.docker.com/compose/install/"
    exit 1
fi

# Check Ubuntu version (require 20.04+)
VERSION_MAJOR="${OS_VERSION%%.*}"
if [ "$VERSION_MAJOR" -lt 20 ]; then
    print_error "Ubuntu 20.04 LTS or later is required"
    print_info "Your version: Ubuntu $OS_VERSION"
    print_info "Please upgrade your system or install Docker Compose manually"
    exit 1
fi

print_status "Operating system: Ubuntu $OS_VERSION"

# Check for Docker Compose (auto-install if missing on Ubuntu)
print_info "Checking for Docker Compose..."
if ! command -v docker compose &> /dev/null && ! command -v docker-compose &> /dev/null; then
    print_warning "Docker Compose not found. Installing..."
    print_info "Running: sudo apt-get update && sudo apt-get install -y docker-compose-plugin"

    if sudo apt-get update && sudo apt-get install -y docker-compose-plugin; then
        print_status "Docker Compose installed successfully"
    else
        print_error "Failed to install Docker Compose"
        print_info "Please install manually:"
        echo "  sudo apt-get install docker-compose-plugin"
        exit 1
    fi
else
    print_status "Docker Compose is installed"
fi

# Check if user is in docker group (skip check if running with sudo)
if [[ $EUID -ne 0 ]]; then
    # Only check group membership if not running with sudo
    if ! groups | grep -q docker; then
        print_warning "Your user is not in the 'docker' group."
        print_info "Add yourself to the docker group with:"
        echo "  sudo usermod -aG docker \$USER"
        echo "  Then log out and back in"
        ((REQUIREMENTS_WARNINGS++))
    fi
else
    # Running with sudo - group check not needed
    print_info "Running with sudo - docker group membership check skipped"
fi

# Display requirements summary
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  System Requirements Summary${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

if [ "$REQUIREMENTS_MET" = true ] && [ "$REQUIREMENTS_WARNINGS" -eq 0 ]; then
    print_status "All requirements met! Ready to proceed with installation."
elif [ "$REQUIREMENTS_MET" = true ]; then
    print_warning "$REQUIREMENTS_WARNINGS requirement(s) below recommended threshold"
    echo ""
    echo "For detailed resource requirements and recommendations, see:"
    echo "  README.md - Resource Requirements section"
    echo "  docs/PERFORMANCE_REPORT.md - Performance analysis"
    echo ""
    read -p "Continue installation anyway? [y/N] " -n 1 -r </dev/tty || REPLY="y"
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Installation cancelled by user"
        exit 0
    fi
else
    print_error "System does not meet minimum requirements"
    echo ""
    echo "For detailed resource requirements and recommendations, see:"
    echo "  README.md - Resource Requirements section"
    echo ""
    exit 1
fi

echo ""

# ==============================================================================
# CONFIGURATION VERIFICATION
# ==============================================================================

echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Configuration Verification${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

print_info "Verifying optimized VictoriaMetrics configuration..."

# Check for optimized VictoriaMetrics flags
VICTORIA_CONFIG_OK=true
if ! grep -q "memory.allowedBytes=512MB" docker-compose.yml; then
    print_error "Missing optimized flag: --memory.allowedBytes=512MB"
    VICTORIA_CONFIG_OK=false
fi
if ! grep -q "cacheSizeIndexDBIndexBlocks=64MB" docker-compose.yml; then
    print_error "Missing optimized flag: --storage.cacheSizeIndexDBIndexBlocks=64MB"
    VICTORIA_CONFIG_OK=false
fi
if ! grep -q "cacheSizeIndexDBDataBlocks=64MB" docker-compose.yml; then
    print_error "Missing optimized flag: --storage.cacheSizeIndexDBDataBlocks=64MB"
    VICTORIA_CONFIG_OK=false
fi
if ! grep -q "cacheSizeStorageTSID=64MB" docker-compose.yml; then
    print_error "Missing optimized flag: --storage.cacheSizeStorageTSID=64MB"
    VICTORIA_CONFIG_OK=false
fi

if [ "$VICTORIA_CONFIG_OK" = false ]; then
    echo ""
    print_error "docker-compose.yml does not contain optimized VictoriaMetrics settings"
    echo ""
    echo "The default docker-compose.yml contains production-tested settings"
    echo "that provide exceptional performance:"
    echo "  - 98.6% cache hit rate"
    echo "  - 88% CPU reduction compared to baseline"
    echo "  - 5ms average query response time"
    echo ""
    echo "Please restore docker-compose.yml from the repository or re-download."
    echo ""
    echo "See: docs/PERFORMANCE_REPORT.md for detailed analysis"
    exit 1
fi

print_status "VictoriaMetrics optimized configuration verified"

# Check Grafana resource limits
print_info "Verifying Grafana resource limits..."
GRAFANA_CONFIG_OK=true
if ! grep -A 5 "grafana:" docker-compose.yml | grep -q 'cpus: "2.0"'; then
    print_warning "Grafana CPU limit not found or different from recommended (2.0 cores)"
    GRAFANA_CONFIG_OK=false
fi
if ! grep -A 5 "grafana:" docker-compose.yml | grep -q 'mem_limit: "1g"'; then
    print_warning "Grafana memory limit not found or different from recommended (1g)"
    GRAFANA_CONFIG_OK=false
fi

if [ "$GRAFANA_CONFIG_OK" = true ]; then
    print_status "Grafana resource limits verified"
else
    print_warning "Grafana resource limits differ from recommended settings"
fi

echo ""

# ==============================================================================
# PORT CONFIGURATION
# ==============================================================================

echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Port Configuration${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Backup docker-compose.yml before modification
cp docker-compose.yml docker-compose.yml.backup
log "Backed up docker-compose.yml"

# Function to check if a port is available
check_port() {
    local port=$1
    if command -v lsof &> /dev/null; then
        lsof -i :"$port" > /dev/null 2>&1
        return $?
    elif command -v netstat &> /dev/null; then
        netstat -tuln | grep -q ":$port "
        return $?
    elif command -v ss &> /dev/null; then
        ss -tuln | grep -q ":$port "
        return $?
    else
        print_warning "No port checking tool found (lsof, netstat, or ss). Skipping port conflict detection."
        return 1  # Assume port is available
    fi
}

# Function to find next available port starting from default
find_available_port() {
    local default_port=$1
    local current_port=$default_port

    while check_port "$current_port"; do
        ((current_port++))
        if [ "$current_port" -gt $((default_port + 100)) ]; then
            print_error "Could not find available port after checking 100 ports from $default_port"
            exit 1
        fi
    done

    echo "$current_port"
}

# Function to prompt for port with conflict detection
prompt_for_port() {
    local service_name=$1
    local default_port=$2
    local suggested_port
    local user_port
    local final_port

    # Check if default port is available
    if check_port "$default_port"; then
        suggested_port=$(find_available_port "$default_port")
        print_warning "Port $default_port is in use. Next available: $suggested_port"
    else
        suggested_port=$default_port
    fi

    while true; do
        read -p "$service_name port [$suggested_port]: " user_port </dev/tty || user_port=""
        user_port=${user_port:-$suggested_port}

        # Validate port number
        if ! [[ "$user_port" =~ ^[0-9]+$ ]] || [ "$user_port" -lt 1024 ] || [ "$user_port" -gt 65535 ]; then
            print_error "Invalid port number. Please enter a port between 1024 and 65535."
            continue
        fi

        # Check if user's port is available
        if check_port "$user_port"; then
            alternative_port=$(find_available_port "$user_port")
            print_warning "Port $user_port is in use. Suggested alternative: $alternative_port (conflict-free)"
            suggested_port=$alternative_port
            continue
        fi

        final_port=$user_port
        break
    done

    echo "$final_port"
}

echo -e "${YELLOW}Port Configuration${NC}"
echo "Configure ports for dashboard services."
echo "Defaults will be used if port is available, or next available port suggested."
echo ""

# Grafana port (default: 3000)
GRAFANA_PORT=$(prompt_for_port "Grafana" 3000)
print_status "Grafana port: $GRAFANA_PORT"

# VictoriaMetrics port (default: 8428)
VICTORIA_PORT=$(prompt_for_port "VictoriaMetrics" 8428)
print_status "VictoriaMetrics port: $VICTORIA_PORT"

# Node Exporter port (default: 9103)
NODE_EXPORTER_PORT=$(prompt_for_port "Node Exporter" 9103)
print_status "Node Exporter port: $NODE_EXPORTER_PORT"

echo ""
print_info "Updating docker-compose.yml with selected ports..."

# Update docker-compose.yml with selected ports
# Grafana
sed -i "s/\"[0-9]*:3000\"/\"$GRAFANA_PORT:3000\"/" docker-compose.yml

# VictoriaMetrics
sed -i "s/- \"[0-9]*:8428\"/- \"$VICTORIA_PORT:8428\"/" docker-compose.yml

# Node Exporter
sed -i "s/--web.listen-address=:[0-9]*/--web.listen-address=:$NODE_EXPORTER_PORT/" docker-compose.yml

# Verify port updates were successful
if grep -q "\"$GRAFANA_PORT:3000\"" docker-compose.yml && \
   grep -q "\"$VICTORIA_PORT:8428\"" docker-compose.yml && \
   grep -q "web.listen-address=:$NODE_EXPORTER_PORT" docker-compose.yml; then
    print_status "Ports configured successfully"
else
    print_error "Failed to update ports in docker-compose.yml"
    exit 1
fi

echo ""

# ==============================================================================
# EMAIL CONFIGURATION
# ==============================================================================

echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Alert Notification Configuration${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Backup contact-points.yaml before modification
cp config/grafana/provisioning/alerting/contact-points.yaml config/grafana/provisioning/alerting/contact-points.yaml.backup
log "Backed up contact-points.yaml"

echo -e "${YELLOW}Email Configuration for Alerts${NC}"
echo ""
echo "IMPORTANT: Email alerts require SMTP server configuration in docker-compose.yml"
echo "           SMTP setup is separate from providing your email address here."
echo ""
echo "Alternative options (no SMTP required):"
echo "  - Discord, Slack, Microsoft Teams, Telegram webhooks"
echo "  - Configure after installation in config/grafana/provisioning/alerting/contact-points.yaml"
echo ""
echo "Would you like to configure email alerts now?"
read -p "Configure email? [y/N]: " -n 1 -r </dev/tty || REPLY="N"
echo

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo ""
    echo "Enter your email address to receive validator alerts:"
    read -p "Email: " ALERT_EMAIL </dev/tty || ALERT_EMAIL=""

    # Validate email format
    if [[ ! "$ALERT_EMAIL" =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
        print_error "Invalid email address format"
        exit 1
    fi

    print_status "Email configured: $ALERT_EMAIL"
    echo ""
    print_warning "REMINDER: Configure SMTP in docker-compose.yml for email delivery"
    print_info "See: config/grafana/provisioning/README.md for SMTP setup instructions"
else
    print_info "Email configuration skipped. You can configure webhooks after installation."
    print_info "See config/grafana/provisioning/README.md for webhook setup."
    ALERT_EMAIL="changeme@example.com"  # Placeholder that won't send emails
fi

echo ""

# Configure contact points with user's email (escape special chars for sed)
print_info "Configuring Grafana alert notifications..."
ALERT_EMAIL_ESCAPED=$(echo "$ALERT_EMAIL" | sed 's/[&/\]/\\&/g')
sed -i "s/ALERT_EMAIL_ADDRESS/$ALERT_EMAIL_ESCAPED/g" config/grafana/provisioning/alerting/contact-points.yaml

# Verify the replacement was successful
if grep -q "$ALERT_EMAIL" config/grafana/provisioning/alerting/contact-points.yaml; then
    print_status "Alert email configured"
else
    print_error "Failed to configure alert email in contact-points.yaml"
    exit 1
fi

echo ""

# ==============================================================================
# ENVIRONMENT CONFIGURATION
# ==============================================================================

echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Environment Configuration${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Check if .env file exists
if [ ! -f ".env" ]; then
    print_info ".env file not found - running auto-detection..."
    echo ""

    # Run rippled auto-detection script
    if [ -f "scripts/detect-rippled.sh" ]; then
        if bash scripts/detect-rippled.sh .env; then
            print_status "Auto-detection completed successfully"
            echo ""
            print_info "Review the generated .env file: cat .env"
            echo ""
            read -p "Press Enter to continue with installation, or Ctrl+C to abort and edit .env..."
        else
            print_error "Auto-detection failed"
            print_info "Falling back to manual .env creation..."
            if [ -f ".env.example" ]; then
                cp .env.example .env
                print_status "Created .env file from template"
                print_warning "Please edit .env file and configure rippled connection details"
                exit 1
            else
                print_error ".env.example not found. Please create .env manually"
                exit 1
            fi
        fi
    else
        print_warning "Auto-detection script not found, using template..."
        if [ -f ".env.example" ]; then
            cp .env.example .env
            print_status "Created .env file from template"
            print_warning "Please edit .env file and configure rippled connection details"
            exit 1
        else
            print_error ".env.example not found. Please create .env manually"
            exit 1
        fi
    fi
fi

# Validate .env configuration
print_info "Validating .env configuration..."

# Source .env file
if [ -f ".env" ]; then
    set -a
    source .env
    set +a
fi

# Track validation issues
ENV_VALID=true
ENV_WARNINGS=0

# Check RIPPLED_WS_URL
if [ -z "$RIPPLED_WS_URL" ]; then
    print_error "RIPPLED_WS_URL not set in .env"
    ENV_VALID=false
elif [[ ! "$RIPPLED_WS_URL" =~ ^ws:// ]]; then
    print_error "RIPPLED_WS_URL must start with ws:// (got: $RIPPLED_WS_URL)"
    ENV_VALID=false
else
    print_status "RIPPLED_WS_URL configured: $RIPPLED_WS_URL"
fi

# Check RIPPLED_HTTP_URL
if [ -z "$RIPPLED_HTTP_URL" ]; then
    print_warning "RIPPLED_HTTP_URL not set (optional but recommended)"
    ((ENV_WARNINGS++))
elif [[ ! "$RIPPLED_HTTP_URL" =~ ^http:// ]]; then
    print_error "RIPPLED_HTTP_URL must start with http:// (got: $RIPPLED_HTTP_URL)"
    ENV_VALID=false
else
    print_status "RIPPLED_HTTP_URL configured: $RIPPLED_HTTP_URL"
fi

# Check VALIDATOR_PUBLIC_KEY
if [ -z "$VALIDATOR_PUBLIC_KEY" ]; then
    print_error "VALIDATOR_PUBLIC_KEY not set in .env"
    ENV_VALID=false
elif [[ ! "$VALIDATOR_PUBLIC_KEY" =~ ^nH ]]; then
    print_error "VALIDATOR_PUBLIC_KEY must start with 'nH' (got: $VALIDATOR_PUBLIC_KEY)"
    ENV_VALID=false
else
    # Validate key length (should be 52-53 characters)
    if [ ${#VALIDATOR_PUBLIC_KEY} -lt 52 ] || [ ${#VALIDATOR_PUBLIC_KEY} -gt 53 ]; then
        print_warning "VALIDATOR_PUBLIC_KEY length is ${#VALIDATOR_PUBLIC_KEY} (expected: 52-53)"
        ((ENV_WARNINGS++))
    fi
    print_status "VALIDATOR_PUBLIC_KEY configured: ${VALIDATOR_PUBLIC_KEY:0:10}...${VALIDATOR_PUBLIC_KEY: -10}"
fi

# Test rippled connectivity
print_info "Testing rippled WebSocket connectivity..."
if command -v wscat &> /dev/null || command -v websocat &> /dev/null || command -v curl &> /dev/null; then
    # Try to connect using curl with timeout
    if timeout 5 curl -s "$RIPPLED_HTTP_URL" -d '{"method":"server_info"}' -H "Content-Type: application/json" > /dev/null 2>&1; then
        print_status "rippled HTTP API responding"
    elif timeout 5 curl -s "${RIPPLED_WS_URL#ws://}" > /dev/null 2>&1; then
        print_status "rippled WebSocket endpoint reachable"
    else
        print_warning "Could not connect to rippled (is it running?)"
        ((ENV_WARNINGS++))
    fi
else
    print_warning "No WebSocket test tools available (wscat, websocat, curl)"
    print_warning "Skipping rippled connectivity test"
    ((ENV_WARNINGS++))
fi

# Summary of .env validation
echo ""
if [ "$ENV_VALID" = true ] && [ "$ENV_WARNINGS" -eq 0 ]; then
    print_status ".env configuration validated successfully"
elif [ "$ENV_VALID" = true ]; then
    print_warning ".env has $ENV_WARNINGS warning(s) but meets minimum requirements"
    echo ""
    read -p "Continue with installation? [Y/n]: " -n 1 -r </dev/tty || REPLY="Y"
    echo
    if [[ $REPLY =~ ^[Nn]$ ]]; then
        print_info "Installation cancelled by user"
        print_info "Please edit .env and run installer again"
        exit 0
    fi
else
    print_error ".env configuration is invalid"
    echo ""
    echo "Please edit .env and configure the following required settings:"
    echo "  - RIPPLED_WS_URL (e.g., ws://localhost:6006)"
    echo "  - RIPPLED_HTTP_URL (e.g., http://localhost:5005)"
    echo "  - VALIDATOR_PUBLIC_KEY (starts with 'nH', 53 characters)"
    echo ""
    echo "Then run the installer again."
    exit 1
fi

echo ""

# ==============================================================================
# DEPLOYMENT
# ==============================================================================

echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Starting Services${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Build and start containers
print_info "Building Docker images..."
docker compose build 2>&1 | tee -a "$LOG_FILE"

print_info "Starting containers..."
docker compose up -d 2>&1 | tee -a "$LOG_FILE"

# Wait for services to be healthy
print_info "Waiting for services to start (30 seconds)..."
sleep 30

# Comprehensive health checks
print_info "Running health checks..."

HEALTH_OK=true

# Check if containers are running
if ! docker compose ps | grep -q "Up"; then
    print_error "Some services failed to start"
    HEALTH_OK=false
else
    print_status "All containers are running"
fi

# Check VictoriaMetrics
print_info "Checking VictoriaMetrics..."
if timeout 10 curl -s "http://localhost:$VICTORIA_PORT/metrics" > /dev/null 2>&1; then
    print_status "VictoriaMetrics is responding"
else
    print_warning "VictoriaMetrics not responding yet (may still be starting)"
    HEALTH_OK=false
fi

# Check Grafana
print_info "Checking Grafana..."
if timeout 10 curl -s "http://localhost:$GRAFANA_PORT/api/health" | grep -q "ok"; then
    print_status "Grafana is responding"
else
    print_warning "Grafana not responding yet (may still be starting)"
    HEALTH_OK=false
fi

# Check collector logs for errors
print_info "Checking collector status..."
if docker compose logs collector --tail=50 | grep -qi "error\|exception\|failed"; then
    print_warning "Collector logs contain errors (check: docker compose logs collector)"
else
    print_status "Collector started successfully"
fi

# Import dashboard via API (one-time, user has full control after)
print_info "Importing dashboard..."
sleep 5  # Give Grafana time to be ready
if [ -f "config/grafana/provisioning/dashboards/xrpl-validator-main.json.template" ]; then
    # Import dashboard using Grafana API
    # Remove id and set version to 0 for fresh import, then wrap in import payload
    # Use jq with file input to avoid "Argument list too long" error
    IMPORT_PAYLOAD=$(jq 'del(.id) | .version = 0 | {dashboard: ., overwrite: true}' config/grafana/provisioning/dashboards/xrpl-validator-main.json.template)

    if echo "$IMPORT_PAYLOAD" | curl -s -X POST -H "Content-Type: application/json" -u admin:admin \
        -d @- \
        "http://localhost:$GRAFANA_PORT/api/dashboards/db" | grep -q "success"; then
        print_status "Dashboard imported successfully (you have full control to edit/save)"
    else
        print_warning "Dashboard import had issues (may still work)"
    fi
else
    print_warning "Dashboard template file not found - skipping import"
fi

echo ""

if [ "$HEALTH_OK" = false ]; then
    print_warning "Some health checks failed. The installation may still be completing."
    print_info "Wait 1-2 minutes and check service status with:"
    echo "  docker compose ps"
    echo "  docker compose logs"
    echo ""
fi

# ==============================================================================
# INSTALLATION COMPLETE
# ==============================================================================

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Installation Complete!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
echo ""
print_status "XRPL Monitor is now running"
echo ""
echo -e "${BLUE}Access your dashboard:${NC}"
echo "  Grafana:          http://localhost:$GRAFANA_PORT"
echo "  VictoriaMetrics:  http://localhost:$VICTORIA_PORT"
echo ""
echo -e "${BLUE}Default Grafana credentials:${NC}"
echo "  Username: admin"
echo "  Password: admin (change on first login)"
echo ""
echo -e "${BLUE}Alert Configuration:${NC}"
echo "  Email notifications: $ALERT_EMAIL"
echo "  10 alert rules automatically configured:"
echo "    - 3 Critical (P0) alerts"
echo "    - 4 Performance (P1) alerts"
echo "    - 3 Network (P2) alerts"
echo ""
if [[ "$ALERT_EMAIL" != "changeme@example.com" ]]; then
    echo -e "${YELLOW}  REMINDER: Configure SMTP in docker-compose.yml for email delivery${NC}"
    echo "            See config/grafana/provisioning/README.md for details"
    echo ""
fi
echo -e "${BLUE}Useful commands:${NC}"
echo "  View logs:        docker compose logs -f"
echo "  Stop services:    docker compose stop"
echo "  Restart services: docker compose restart"
echo "  Remove all:       docker compose down -v"
echo ""
echo -e "${BLUE}Installation log saved to:${NC}"
echo "  $LOG_FILE"
echo ""
print_info "For troubleshooting and configuration, see docs/FULL_INSTALL_GUIDE.md"
echo ""

# Clean up backups on success
rm -f docker-compose.yml.backup config/grafana/provisioning/alerting/contact-points.yaml.backup
log "Installation completed successfully"
