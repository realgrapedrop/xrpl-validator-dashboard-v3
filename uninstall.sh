#!/bin/bash
#
# XRPL Validator Dashboard v3.0 - Uninstall Script
# Cleanly removes all monitoring stack components
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print functions
print_header() {
    echo -e "\n${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}\n"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

# Check if running with sudo
if [ "$EUID" -ne 0 ]; then
    print_error "This script must be run with sudo"
    echo "Usage: sudo ./uninstall.sh"
    exit 1
fi

print_header "XRPL Validator Dashboard v3.0 - Uninstall"

print_warning "This will remove the XRPL monitoring stack and all associated data."
echo ""
echo "What will be removed:"
echo "  • All Docker containers (collector, grafana, victoria-metrics, vmagent, node-exporter, uptime-exporter)"
echo "  • All Docker volumes (metrics data, grafana data, vmagent data)"
echo "  • Docker network (xrpl-monitor-network)"
echo "  • Installation log files"
echo ""
echo "What will NOT be removed:"
echo "  • Docker and docker-compose-plugin"
echo "  • This project directory (${PWD})"
echo "  • rippled (not managed by this installer)"
echo ""

read -p "Are you sure you want to continue? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    print_info "Uninstall cancelled"
    exit 0
fi

echo ""
print_header "Step 1: Stopping and Removing Containers"

if command -v docker &> /dev/null; then
    # Stop containers
    if docker compose ps --quiet 2>/dev/null | grep -q .; then
        print_info "Stopping containers..."
        docker compose down || true
        print_success "Containers stopped"
    else
        print_info "No containers running"
    fi

    # Remove specific containers by name (in case they're orphaned)
    CONTAINER_NAMES=(
        "xrpl-monitor-collector"
        "xrpl-monitor-grafana"
        "xrpl-monitor-victoria"
        "xrpl-monitor-vmagent"
        "xrpl-monitor-node-exporter"
        "xrpl-monitor-uptime-exporter"
    )

    for container in "${CONTAINER_NAMES[@]}"; do
        if docker ps -a --format '{{.Names}}' | grep -q "^${container}$"; then
            print_info "Removing container: $container"
            docker rm -f "$container" 2>/dev/null || true
        fi
    done

    print_success "All containers removed"
else
    print_warning "Docker not found - skipping container removal"
fi

echo ""
print_header "Step 2: Removing Docker Volumes"

if command -v docker &> /dev/null; then
    VOLUME_NAMES=(
        "xrpl-monitor-victoria-data"
        "xrpl-monitor-grafana-data"
        "xrpl-monitor-vmagent-data"
    )

    for volume in "${VOLUME_NAMES[@]}"; do
        if docker volume ls --format '{{.Name}}' | grep -q "^${volume}$"; then
            print_info "Removing volume: $volume"
            docker volume rm "$volume" 2>/dev/null || true
            print_success "Removed: $volume"
        else
            print_info "Volume not found: $volume (already removed)"
        fi
    done
else
    print_warning "Docker not found - skipping volume removal"
fi

echo ""
print_header "Step 3: Removing Docker Network"

if command -v docker &> /dev/null; then
    if docker network ls --format '{{.Name}}' | grep -q "^xrpl-monitor-network$"; then
        print_info "Removing network: xrpl-monitor-network"
        docker network rm xrpl-monitor-network 2>/dev/null || true
        print_success "Network removed"
    else
        print_info "Network not found (already removed)"
    fi
else
    print_warning "Docker not found - skipping network removal"
fi

echo ""
print_header "Step 4: Cleaning Up Files"

# Remove installation logs
if ls /tmp/xrpl-monitor-install-*.log 1> /dev/null 2>&1; then
    print_info "Removing installation logs..."
    rm -f /tmp/xrpl-monitor-install-*.log
    print_success "Installation logs removed"
fi

# Remove local logs directory (optional - ask user)
if [ -d "${PWD}/logs" ]; then
    read -p "Remove local logs directory (${PWD}/logs)? (yes/no): " remove_logs
    if [ "$remove_logs" = "yes" ]; then
        rm -rf "${PWD}/logs"
        print_success "Local logs removed"
    else
        print_info "Keeping local logs"
    fi
fi

echo ""
print_header "Step 5: Verification"

# Check if anything is still running
if command -v docker &> /dev/null; then
    remaining_containers=$(docker ps -a --format '{{.Names}}' | grep -c "^xrpl-monitor-" || true)
    remaining_volumes=$(docker volume ls --format '{{.Name}}' | grep -c "^xrpl-monitor-" || true)
    remaining_networks=$(docker network ls --format '{{.Name}}' | grep -c "^xrpl-monitor-" || true)

    if [ "$remaining_containers" -eq 0 ] && [ "$remaining_volumes" -eq 0 ] && [ "$remaining_networks" -eq 0 ]; then
        print_success "All monitoring stack components removed successfully"
    else
        print_warning "Some components may still exist:"
        [ "$remaining_containers" -gt 0 ] && echo "  - Containers: $remaining_containers"
        [ "$remaining_volumes" -gt 0 ] && echo "  - Volumes: $remaining_volumes"
        [ "$remaining_networks" -gt 0 ] && echo "  - Networks: $remaining_networks"
    fi
fi

echo ""
print_header "Uninstall Complete"
echo ""
print_info "What remains on your system:"
echo "  • Docker and docker-compose-plugin (not removed)"
echo "  • This project directory: ${PWD}"
echo "  • rippled installation (not managed by this installer)"
echo ""
print_info "To completely remove this project:"
echo "  cd .. && rm -rf $(basename ${PWD})"
echo ""
print_success "XRPL Validator Dashboard v3.0 uninstalled successfully!"
