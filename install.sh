#!/bin/bash
#
# XRPL Monitor v3.0 - Installation Script
# Automated setup with zero-touch Grafana configuration
#

set -e  # Exit on error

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

# Function to print status messages
print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   print_error "This script should not be run as root. Please run as a regular user with Docker permissions."
   exit 1
fi

# Check for Docker
print_info "Checking prerequisites..."
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    print_info "See our installation guide: docs/DOCKER_INSTALL.md"
    print_info "Or visit: https://docs.docker.com/engine/install/"
    exit 1
fi
print_status "Docker is installed"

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
    print_info ""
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

# Check if user is in docker group
if ! groups | grep -q docker; then
    print_warning "Your user is not in the 'docker' group."
    print_info "Add yourself to the docker group with:"
    echo "  sudo usermod -aG docker \$USER"
    echo "  Then log out and back in"
fi

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Configuration${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# ==============================================================================
# Port Configuration Functions
# ==============================================================================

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
        read -p "$service_name port [$suggested_port]: " user_port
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

# ==============================================================================
# Port Configuration
# ==============================================================================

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

print_status "Ports configured successfully"
echo ""

# ==============================================================================
# Email Configuration
# ==============================================================================

echo -e "${YELLOW}Email Configuration for Alerts${NC}"
echo "Email alerts require SMTP credentials (stored in docker-compose.yml)."
echo "Alternative: Configure webhooks after installation (Discord, Slack, etc.) - no credentials needed."
echo ""
echo "Enter your email address to receive validator alerts (or press Enter to skip):"
read -p "Email: " ALERT_EMAIL

# Allow empty email (skip configuration)
if [ -z "$ALERT_EMAIL" ]; then
    print_info "Email configuration skipped. You can configure webhooks after installation."
    print_info "See config/grafana/provisioning/README.md for webhook setup."
    ALERT_EMAIL="changeme@example.com"  # Placeholder that won't send emails
else
    # Validate email format
    if [[ ! "$ALERT_EMAIL" =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
        print_error "Invalid email address format"
        exit 1
    fi
fi

print_status "Email configured: $ALERT_EMAIL"
echo ""

# Configure contact points with user's email
print_info "Configuring Grafana alert notifications..."
sed -i "s/ALERT_EMAIL_ADDRESS/$ALERT_EMAIL/g" config/grafana/provisioning/alerting/contact-points.yaml
print_status "Alert email configured"

# Check if .env file exists
if [ ! -f ".env" ]; then
    print_warning ".env file not found. Creating from template..."
    if [ -f ".env.example" ]; then
        cp .env.example .env
        print_status "Created .env file from template"
        print_info "Please edit .env and configure your rippled connection details"
        print_info "Required settings:"
        echo "  - RIPPLED_WS_URL"
        echo "  - RIPPLED_HTTP_URL"
        echo "  - VALIDATOR_PUBLIC_KEY"
        echo ""
        read -p "Press Enter after you've configured .env..."
    else
        print_error ".env.example not found. Please create .env manually"
        exit 1
    fi
else
    print_status ".env file exists"
fi

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Starting Services${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Build and start containers
print_info "Building Docker images..."
docker compose build

print_info "Starting containers..."
docker compose up -d

# Wait for services to be healthy
print_info "Waiting for services to start..."
sleep 10

# Check if containers are running
if docker compose ps | grep -q "Up"; then
    print_status "All services are running"
else
    print_error "Some services failed to start"
    echo "Check logs with: docker compose logs"
    exit 1
fi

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
echo -e "${BLUE}Useful commands:${NC}"
echo "  View logs:        docker compose logs -f"
echo "  Stop services:    docker compose stop"
echo "  Restart services: docker compose restart"
echo "  Remove all:       docker compose down -v"
echo ""
print_info "Configure SMTP in docker-compose.yml for email delivery"
print_info "See config/grafana/provisioning/README.md for details"
echo ""
