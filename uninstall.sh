#!/bin/bash
#
# XRPL Validator Dashboard v3.0 - Uninstall Script
# Interactive uninstaller with component scanning and selection
#
# Version: 3.1.0
# Last Updated: 2025-11-18
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Clear screen helper
clear_screen() {
    clear
    echo -e "${BLUE}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║           XRPL Monitor v3.1 - Uninstall Wizard                ║
║          Remove monitoring stack components safely            ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
}

# Print functions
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

print_header() {
    echo ""
    echo -e "${CYAN}${BOLD}━━━ $1 ━━━${NC}"
    echo ""
}

# Check for root privileges
if [[ $EUID -ne 0 ]]; then
    echo "" 1>&2
    echo "Error: This script must be run with root privileges." 1>&2
    echo "" 1>&2
    echo "Please run the uninstaller with sudo:" 1>&2
    echo "  sudo ./uninstall.sh" 1>&2
    echo "" 1>&2
    exit 1
fi

# Component tracking arrays
FOUND_CONTAINERS=()
FOUND_VOLUMES=()
FOUND_NETWORKS=()
FOUND_FILES=()
DOCKER_INSTALLED=false
DOCKER_COMPOSE_INSTALLED=false

# Removal selection (all true by default)
REMOVE_CONTAINERS=true
REMOVE_VOLUMES=true
REMOVE_NETWORKS=true
REMOVE_FILES=true
REMOVE_DOCKER=false

# ============================================================================
# PHASE 1: Scan system for installed components
# ============================================================================
scan_system() {
    print_header "Scanning System"

    # Check for Docker
    if command -v docker &> /dev/null; then
        DOCKER_INSTALLED=true
        print_success "Docker is installed ($(docker --version | cut -d' ' -f3 | tr -d ','))"
    else
        print_info "Docker is not installed"
    fi

    # Check for Docker Compose
    if command -v docker compose &> /dev/null || command -v docker-compose &> /dev/null; then
        DOCKER_COMPOSE_INSTALLED=true
        COMPOSE_VERSION=$(docker compose version 2>/dev/null | cut -d' ' -f4 || docker-compose --version | cut -d' ' -f3 | tr -d ',')
        print_success "Docker Compose is installed ($COMPOSE_VERSION)"
    else
        print_info "Docker Compose is not installed"
    fi

    if ! $DOCKER_INSTALLED; then
        echo ""
        print_warning "Docker is not installed. Nothing to uninstall."
        return 1
    fi

    echo ""
    print_info "Scanning for dashboard components..."
    echo ""

    # Scan containers
    CONTAINER_NAMES=(
        "xrpl-monitor-collector"
        "xrpl-monitor-grafana"
        "xrpl-monitor-victoria"
        "xrpl-monitor-vmagent"
        "xrpl-monitor-node-exporter"
        "xrpl-monitor-uptime-exporter"
        "xrpl-monitor-autoheal"
    )

    for container in "${CONTAINER_NAMES[@]}"; do
        if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -q "^${container}$"; then
            STATUS=$(docker ps -a --filter "name=${container}" --format "{{.Status}}")
            FOUND_CONTAINERS+=("$container|$STATUS")
        fi
    done

    if [ ${#FOUND_CONTAINERS[@]} -gt 0 ]; then
        print_success "Found ${#FOUND_CONTAINERS[@]} container(s)"
    else
        print_info "No containers found"
    fi

    # Scan volumes
    VOLUME_NAMES=(
        "xrpl-monitor-victoria-data"
        "xrpl-monitor-grafana-data"
        "xrpl-monitor-vmagent-data"
        "xrpl-monitor-collector-state"
    )

    for volume in "${VOLUME_NAMES[@]}"; do
        if docker volume ls --format '{{.Name}}' 2>/dev/null | grep -q "^${volume}$"; then
            SIZE=$(docker volume inspect "$volume" --format '{{.Mountpoint}}' 2>/dev/null | xargs du -sh 2>/dev/null | cut -f1 || echo "unknown")
            FOUND_VOLUMES+=("$volume|$SIZE")
        fi
    done

    if [ ${#FOUND_VOLUMES[@]} -gt 0 ]; then
        print_success "Found ${#FOUND_VOLUMES[@]} volume(s)"
    else
        print_info "No volumes found"
    fi

    # Scan network
    if docker network ls --format '{{.Name}}' 2>/dev/null | grep -q "^xrpl-monitor-network$"; then
        FOUND_NETWORKS+=("xrpl-monitor-network")
        print_success "Found network: xrpl-monitor-network"
    else
        print_info "No network found"
    fi

    # Scan files
    if [ -f ".env" ]; then
        FOUND_FILES+=(".env file")
    fi

    if [ -d "logs" ] && [ "$(ls -A logs 2>/dev/null)" ]; then
        LOG_SIZE=$(du -sh logs 2>/dev/null | cut -f1 || echo "unknown")
        FOUND_FILES+=("logs directory ($LOG_SIZE)")
    fi

    if ls /tmp/xrpl-monitor-install-*.log 1> /dev/null 2>&1; then
        LOG_COUNT=$(ls /tmp/xrpl-monitor-install-*.log 2>/dev/null | wc -l)
        FOUND_FILES+=("$LOG_COUNT installation log(s)")
    fi

    if [ -f "config/grafana/provisioning/dashboards/xrpl-validator-main.json" ]; then
        FOUND_FILES+=("generated dashboard (xrpl-validator-main.json)")
    fi

    if [ ${#FOUND_FILES[@]} -gt 0 ]; then
        print_success "Found ${#FOUND_FILES[@]} file/directory item(s)"
    else
        print_info "No files to clean up"
    fi

    return 0
}

# ============================================================================
# PHASE 2: Show what will be removed and get confirmation
# ============================================================================
review_and_confirm() {
    clear_screen
    print_header "Review Components"

    # Check if anything was found
    TOTAL_ITEMS=$((${#FOUND_CONTAINERS[@]} + ${#FOUND_VOLUMES[@]} + ${#FOUND_NETWORKS[@]} + ${#FOUND_FILES[@]}))

    if [ $TOTAL_ITEMS -eq 0 ]; then
        print_info "No dashboard components found on this system."
        echo ""
        echo "The monitoring stack appears to be already uninstalled."
        echo ""
        read -p "Press Enter to exit..." </dev/tty
        exit 0
    fi

    echo "The following components will be removed:"
    echo ""

    # Show containers
    if [ ${#FOUND_CONTAINERS[@]} -gt 0 ]; then
        echo -e "${YELLOW}Docker Containers (${#FOUND_CONTAINERS[@]}):${NC}"
        for item in "${FOUND_CONTAINERS[@]}"; do
            name=$(echo "$item" | cut -d'|' -f1)
            status=$(echo "$item" | cut -d'|' -f2)
            echo "  • $name ($status)"
        done
        echo ""
    fi

    # Show volumes
    if [ ${#FOUND_VOLUMES[@]} -gt 0 ]; then
        echo -e "${YELLOW}Docker Volumes (${#FOUND_VOLUMES[@]}) - ALL DATA WILL BE LOST:${NC}"
        for item in "${FOUND_VOLUMES[@]}"; do
            name=$(echo "$item" | cut -d'|' -f1)
            size=$(echo "$item" | cut -d'|' -f2)
            echo "  • $name ($size)"
        done
        echo ""
    fi

    # Show network
    if [ ${#FOUND_NETWORKS[@]} -gt 0 ]; then
        echo -e "${YELLOW}Docker Networks:${NC}"
        for network in "${FOUND_NETWORKS[@]}"; do
            echo "  • $network"
        done
        echo ""
    fi

    # Show files
    if [ ${#FOUND_FILES[@]} -gt 0 ]; then
        echo -e "${YELLOW}Files & Directories:${NC}"
        for file in "${FOUND_FILES[@]}"; do
            echo "  • $file"
        done
        echo ""
    fi

    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${GREEN}What will NOT be removed:${NC}"
    echo "  • Docker & Docker Compose (kept for other uses)"
    echo "  • This project directory (${PWD})"
    echo "  • rippled installation (not managed by installer)"
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Options:"
    echo "  [Enter] Remove all components listed above"
    echo "  [q]     Cancel and exit"
    echo ""
    read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
    echo

    case $choice in
        q|Q)
            print_info "Uninstall cancelled"
            exit 0
            ;;
        *)
            # Confirm destructive action
            echo ""
            echo -e "${RED}${BOLD}WARNING: This action cannot be undone!${NC}"
            echo ""
            read -p "Type 'yes' to confirm removal: " confirm </dev/tty
            if [ "$confirm" != "yes" ]; then
                print_info "Uninstall cancelled"
                exit 0
            fi
            ;;
    esac
}

# ============================================================================
# PHASE 3: Remove selected components
# ============================================================================
remove_components() {
    clear_screen
    print_header "Removing Components"

    # Remove containers
    if [ ${#FOUND_CONTAINERS[@]} -gt 0 ]; then
        print_info "Stopping and removing containers..."
        echo ""

        # Try docker compose down first
        if [ -f "docker-compose.yml" ]; then
            docker compose down 2>/dev/null || true
        fi

        # Remove individual containers
        for item in "${FOUND_CONTAINERS[@]}"; do
            container=$(echo "$item" | cut -d'|' -f1)
            echo -n "  Removing $container... "
            if docker rm -f "$container" 2>/dev/null; then
                echo -e "${GREEN}✓${NC}"
            else
                echo -e "${YELLOW}skipped${NC}"
            fi
        done

        echo ""
        print_success "Containers removed"
    fi

    # Remove volumes
    if [ ${#FOUND_VOLUMES[@]} -gt 0 ]; then
        print_info "Removing volumes (this may take a moment)..."
        echo ""

        for item in "${FOUND_VOLUMES[@]}"; do
            volume=$(echo "$item" | cut -d'|' -f1)
            echo -n "  Removing $volume... "
            if docker volume rm "$volume" 2>/dev/null; then
                echo -e "${GREEN}✓${NC}"
            else
                echo -e "${YELLOW}skipped${NC}"
            fi
        done

        echo ""
        print_success "Volumes removed"
    fi

    # Remove network
    if [ ${#FOUND_NETWORKS[@]} -gt 0 ]; then
        print_info "Removing network..."

        if docker network rm xrpl-monitor-network 2>/dev/null; then
            print_success "Network removed"
        else
            print_warning "Network removal skipped (may be in use)"
        fi
    fi

    echo ""

    # Remove files
    if [ ${#FOUND_FILES[@]} -gt 0 ]; then
        print_info "Cleaning up files..."
        echo ""

        # Remove installation logs
        if ls /tmp/xrpl-monitor-install-*.log 1> /dev/null 2>&1; then
            rm -f /tmp/xrpl-monitor-install-*.log
            echo -e "  ${GREEN}✓${NC} Installation logs removed"
        fi

        # Remove generated dashboard
        if [ -f "config/grafana/provisioning/dashboards/xrpl-validator-main.json" ]; then
            rm -f config/grafana/provisioning/dashboards/xrpl-validator-main.json
            echo -e "  ${GREEN}✓${NC} Generated dashboard removed"
        fi

        # Ask about logs directory
        if [ -d "logs" ] && [ "$(ls -A logs 2>/dev/null)" ]; then
            echo ""
            read -p "  Remove logs directory? (yes/no): " remove_logs </dev/tty
            if [ "$remove_logs" = "yes" ]; then
                rm -rf logs
                echo -e "  ${GREEN}✓${NC} Logs directory removed"
            else
                echo -e "  ${BLUE}ℹ${NC} Logs directory kept"
            fi
        fi

        # Ask about .env file
        if [ -f ".env" ]; then
            echo ""
            read -p "  Remove .env configuration file? (yes/no): " remove_env </dev/tty
            if [ "$remove_env" = "yes" ]; then
                rm -f .env
                echo -e "  ${GREEN}✓${NC} .env file removed"
            else
                echo -e "  ${BLUE}ℹ${NC} .env file kept"
            fi
        fi

        echo ""
        print_success "File cleanup complete"
    fi
}

# ============================================================================
# Verification and completion
# ============================================================================
verify_removal() {
    echo ""
    print_header "Verification"

    if ! $DOCKER_INSTALLED; then
        print_success "Uninstall complete (Docker not present)"
        return
    fi

    # Check if anything remains
    remaining_containers=$(docker ps -a --format '{{.Names}}' 2>/dev/null | grep -c "^xrpl-monitor-" || true)
    remaining_volumes=$(docker volume ls --format '{{.Name}}' 2>/dev/null | grep -c "^xrpl-monitor-" || true)
    remaining_networks=$(docker network ls --format '{{.Name}}' 2>/dev/null | grep -c "^xrpl-monitor-" || true)

    if [ "$remaining_containers" -eq 0 ] && [ "$remaining_volumes" -eq 0 ] && [ "$remaining_networks" -eq 0 ]; then
        print_success "All monitoring stack components removed successfully"
    else
        print_warning "Some components may still exist:"
        [ "$remaining_containers" -gt 0 ] && echo "  • Containers: $remaining_containers"
        [ "$remaining_volumes" -gt 0 ] && echo "  • Volumes: $remaining_volumes"
        [ "$remaining_networks" -gt 0 ] && echo "  • Networks: $remaining_networks"
        echo ""
        echo "You may need to remove these manually with:"
        echo "  docker ps -a | grep xrpl-monitor"
        echo "  docker volume ls | grep xrpl-monitor"
    fi
}

show_completion() {
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${GREEN}${BOLD}Uninstall Complete!${NC}"
    echo ""
    print_info "What remains on your system:"
    echo "  • Docker & Docker Compose (not removed)"
    echo "  • This project directory: ${PWD}"
    echo "  • rippled installation (not managed by installer)"
    echo ""
    print_info "To reinstall the dashboard:"
    echo "  sudo ./install.sh"
    echo ""
    print_info "To completely remove this project directory:"
    echo "  cd .. && rm -rf $(basename ${PWD})"
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
}

# ============================================================================
# Main execution flow
# ============================================================================
main() {
    clear_screen

    print_info "This wizard will help you safely remove the XRPL monitoring stack."
    echo ""
    read -p "Press Enter to scan for installed components..." </dev/tty

    # Phase 1: Scan
    if ! scan_system; then
        exit 0
    fi

    # Phase 2: Review and confirm
    review_and_confirm

    # Phase 3: Remove
    remove_components

    # Verify and show completion
    verify_removal
    show_completion
}

# Run main
main
