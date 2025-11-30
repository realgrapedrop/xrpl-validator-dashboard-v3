#!/bin/bash
#
# XRPL Monitor v3.0 - Installation Script
# Interactive wizard with navigation and clean UI
#
# Version: 3.0.0
# Last Updated: 2025-11-18
#

set -e  # Exit on error

# Check for root privileges
if [[ $EUID -ne 0 ]]; then
    echo "" 1>&2
    echo "Error: This script must be run with root privileges." 1>&2
    echo "" 1>&2
    echo "Root access is required to:" 1>&2
    echo "  - Install system dependencies (Docker, curl, jq, etc.)" 1>&2
    echo "  - Configure Docker permissions" 1>&2
    echo "  - Set up systemd services" 1>&2
    echo "" 1>&2
    echo "Please run the installer with sudo:" 1>&2
    echo "  sudo ./install.sh" 1>&2
    echo "" 1>&2
    exit 1
fi

# Installation log file
LOG_FILE="/tmp/xrpl-monitor-install-$(date +%Y%m%d-%H%M%S).log"

# Log function
log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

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
    printf "\033c"  # More forceful clear that resets terminal
    echo -e "${BLUE}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║           XRPL Monitor v3.0 - Installation Wizard             ║
║    Real-time validator monitoring with automated alerting     ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
}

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

print_step() {
    echo -e "${CYAN}${BOLD}━━━ Step $1 of 4: $2 ━━━${NC}"
    echo ""
}

# Progress breadcrumb
show_progress() {
    local current=$1
    echo ""
    echo -e "${BLUE}Progress: ${NC}"

    if [ $current -ge 1 ]; then
        echo -ne "${GREEN}[✓] Requirements${NC}"
    else
        echo -ne "${BLUE}[ ] Requirements${NC}"
    fi

    echo -n " → "

    if [ $current -ge 2 ]; then
        echo -ne "${GREEN}[✓] Ports${NC}"
    elif [ $current -eq 2 ]; then
        echo -ne "${CYAN}[•] Ports${NC}"
    else
        echo -ne "${BLUE}[ ] Ports${NC}"
    fi

    echo -n " → "

    if [ $current -ge 3 ]; then
        echo -ne "${GREEN}[✓] Environment${NC}"
    elif [ $current -eq 3 ]; then
        echo -ne "${CYAN}[•] Environment${NC}"
    else
        echo -ne "${BLUE}[ ] Environment${NC}"
    fi

    echo -n " → "

    if [ $current -ge 4 ]; then
        echo -ne "${GREEN}[✓] Install${NC}"
    elif [ $current -eq 4 ]; then
        echo -ne "${CYAN}[•] Install${NC}"
    else
        echo -ne "${BLUE}[ ] Install${NC}"
    fi

    echo ""
    echo ""
}

# State variables (preserved across navigation)
GRAFANA_PORT=""
VICTORIA_PORT=""
NODE_EXPORTER_PORT=""
UPTIME_EXPORTER_PORT=""
STATE_EXPORTER_PORT=""
VMAGENT_PORT=""
SKIP_REQUIREMENTS=false
REQUIREMENTS_CHECKED=false

# Cleanup function for rollback
cleanup_on_error() {
    print_error "Installation failed. See $LOG_FILE for details."
    if [ -f "docker-compose.yml.backup" ]; then
        print_info "Restoring docker-compose.yml from backup..."
        mv docker-compose.yml.backup docker-compose.yml
    fi
    exit 1
}

trap cleanup_on_error ERR

log "Installation started"

# ==============================================================================
# STEP 1: SYSTEM REQUIREMENTS CHECK
# ==============================================================================

# ============================================================================
# PHASE 1: Check what's installed and what's missing
# ============================================================================
check_system_requirements() {
    # System requirements tracking
    REQUIREMENTS_MET=true
    REQUIREMENTS_WARNINGS=0
    MISSING_COMPONENTS=()

    # Get actual user
    if [[ $EUID -eq 0 ]]; then
        ACTUAL_USER="${SUDO_USER:-$(logname)}"
    else
        ACTUAL_USER="$(whoami)"
    fi

    # Check CPU cores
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
    DISK_AVAILABLE_GB=$(df -BG . | awk 'NR==2{print $4}' | tr -d 'G')
    if [ "$DISK_AVAILABLE_GB" -ge 5 ]; then
        print_status "Available disk: ${DISK_AVAILABLE_GB} GB (recommended: 5+ GB)"
    elif [ "$DISK_AVAILABLE_GB" -ge 1 ]; then
        print_warning "Available disk: ${DISK_AVAILABLE_GB} GB (minimum met, recommended: 5+ GB)"
        ((REQUIREMENTS_WARNINGS++))
    else
        print_error "Available disk: Less than 1 GB (minimum: 1 GB, recommended: 5+ GB)"
        REQUIREMENTS_MET=false
    fi

    # Check OS
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS_ID=$ID
        OS_VERSION=$VERSION_ID
    else
        print_error "Cannot detect operating system"
        exit 1
    fi

    if [ "$OS_ID" != "ubuntu" ]; then
        print_error "This installer requires Ubuntu 20.04 LTS or later"
        print_info "For other distributions, install Docker Compose manually"
        exit 1
    fi

    VERSION_MAJOR="${OS_VERSION%%.*}"
    if [ "$VERSION_MAJOR" -lt 20 ]; then
        print_error "Ubuntu 20.04 LTS or later is required (detected: $OS_VERSION)"
        exit 1
    fi
    print_status "Operating system: Ubuntu $OS_VERSION"

    # Check for Docker
    if ! command -v docker &> /dev/null; then
        print_warning "Docker is not installed"
        MISSING_COMPONENTS+=("Docker")
    else
        print_status "Docker is installed"
    fi

    # Check for Docker Compose
    if ! command -v docker compose &> /dev/null && ! command -v docker-compose &> /dev/null; then
        print_warning "Docker Compose is not installed"
        MISSING_COMPONENTS+=("Docker Compose")
    else
        print_status "Docker Compose is installed"
    fi
}

# ============================================================================
# PHASE 2: Show what needs to be installed and get confirmation
# ============================================================================
confirm_installation() {
    clear_screen
    show_progress 1
    print_step 1 "System Requirements Check"

    echo ""

    if [ ${#MISSING_COMPONENTS[@]} -eq 0 ]; then
        print_status "All required components are already installed!"
        echo ""

        if [ "$REQUIREMENTS_WARNINGS" -gt 0 ]; then
            print_warning "$REQUIREMENTS_WARNINGS requirement(s) below recommended threshold"
            echo ""
        fi

        echo "Options:"
        echo "  [Enter] Continue to Port Configuration"
        echo "  [b]     Go back"
        echo "  [q]     Quit installation"
        echo ""
        read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
        echo

        case $choice in
            b|B) return 1 ;;
            q|Q) print_info "Installation cancelled"; exit 0 ;;
            *) return 0 ;;
        esac
    else
        echo -e "${YELLOW}The following required components were not found:${NC}"
        for component in "${MISSING_COMPONENTS[@]}"; do
            echo "  • $component"
        done
        echo ""

        if [ "$REQUIREMENTS_WARNINGS" -gt 0 ]; then
            print_warning "$REQUIREMENTS_WARNINGS requirement(s) below recommended threshold"
            echo ""
        fi

        echo "Options:"
        echo "  [Enter] Install Docker, Docker Compose, and dashboard"
        echo "  [b]     Go back"
        echo "  [q]     Quit installation"
        echo ""
        read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
        echo

        case $choice in
            b|B) return 1 ;;
            q|Q) print_info "Installation cancelled"; exit 0 ;;
            *) return 0 ;;
        esac
    fi
}

# ============================================================================
# PHASE 3: Actually install the missing components
# ============================================================================
install_missing_components() {
    if [ ${#MISSING_COMPONENTS[@]} -eq 0 ]; then
        return 0
    fi

    echo ""
    echo -e "${BLUE}Installing missing components...${NC}"
    echo ""

    for component in "${MISSING_COMPONENTS[@]}"; do
        case $component in
            "Docker")
                print_info "Installing Docker..."
                if curl -fsSL https://get.docker.com | sh; then
                    print_status "Docker installed successfully"
                    if [[ $EUID -eq 0 ]]; then
                        print_info "Adding user $ACTUAL_USER to docker group..."
                        usermod -aG docker $ACTUAL_USER
                        print_warning "You may need to log out and back in for docker group membership to take effect"
                    fi
                else
                    print_error "Failed to install Docker"
                    print_info "Please install Docker manually: https://docs.docker.com/engine/install/"
                    exit 1
                fi
                ;;
            "Docker Compose")
                print_info "Installing Docker Compose..."
                if apt-get update && apt-get install -y docker-compose-plugin; then
                    print_status "Docker Compose installed successfully"
                else
                    print_error "Failed to install Docker Compose"
                    exit 1
                fi
                ;;
        esac
    done

    echo ""
    print_status "All components installed successfully!"

    # Show summary of what was installed
    echo ""
    echo -e "${CYAN}Installed Components:${NC}"
    for component in "${MISSING_COMPONENTS[@]}"; do
        echo "  ✓ $component"
    done

    echo ""
    read -p "Press Enter to continue to Port Configuration..." </dev/tty
}

# ============================================================================
# Main requirements step - orchestrates the 3 phases
# ============================================================================
step_requirements() {
    clear_screen
    show_progress 1
    print_step 1 "System Requirements Check"

    if [ "$REQUIREMENTS_CHECKED" = true ] && [ "$SKIP_REQUIREMENTS" = true ]; then
        print_info "Requirements previously checked and met."
        echo ""
        echo "Options:"
        echo "  [Enter] Continue to Port Configuration"
        echo "  [r]     Re-run requirements check"
        echo "  [q]     Quit installation"
        echo ""
        read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
        echo

        case $choice in
            r|R)
                # Re-run requirements
                REQUIREMENTS_CHECKED=false
                SKIP_REQUIREMENTS=false
                # Continue with requirements check below
                ;;
            q|Q)
                print_info "Installation cancelled"
                exit 0
                ;;
            *)
                # Continue to next step
                return 0
                ;;
        esac
    fi

    echo ""
    echo "This installer will check your system for the following:"
    echo ""
    echo "  System Resources:"
    echo "    • CPU cores (minimum: 2, recommended: 4+)"
    echo "    • Available RAM (minimum: 2 GB, recommended: 4+ GB)"
    echo "    • Disk space (minimum: 1 GB, recommended: 5+ GB)"
    echo ""
    echo "  Required Software:"
    echo "    • Docker"
    echo "    • Docker Compose"
    echo ""
    echo "  Operating System:"
    echo "    • Ubuntu 20.04 LTS or later"
    echo ""
    echo "Options:"
    echo "  [Enter] Run system check"
    echo "  [q]     Quit installation"
    echo ""
    read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
    echo

    case $choice in
        q|Q) print_info "Installation cancelled"; exit 0 ;;
    esac

    # PHASE 1: Check system
    echo ""
    echo -e "${BLUE}Checking system requirements...${NC}"
    echo ""
    check_system_requirements

    # PHASE 2: Get confirmation
    if ! confirm_installation; then
        return 1  # User chose to go back
    fi

    # PHASE 3: Install missing components
    install_missing_components

    REQUIREMENTS_CHECKED=true
    SKIP_REQUIREMENTS=true

    return 0
}


# ==============================================================================
# STEP 2: PORT CONFIGURATION
# ==============================================================================

# Port checking helper functions
check_port() {
    local port=$1
    if command -v lsof &> /dev/null; then
        lsof -i :"$port" > /dev/null 2>&1
        return $?
    elif command -v ss &> /dev/null; then
        ss -tuln | grep -q ":$port "
        return $?
    else
        return 1
    fi
}

find_available_port() {
    local default_port=$1
    local current_port=$default_port

    while check_port "$current_port"; do
        ((current_port++))
        if [ "$current_port" -gt $((default_port + 100)) ]; then
            echo "$default_port"
            return
        fi
    done

    echo "$current_port"
}

# Check if port is already selected for another service in this install session
is_port_already_selected() {
    local port=$1
    local exclude_service=$2  # Optional: exclude this service from check

    # Check against already-configured ports
    if [ -n "$GRAFANA_PORT" ] && [ "$GRAFANA_PORT" = "$port" ] && [ "$exclude_service" != "grafana" ]; then
        echo "Grafana"
        return 0
    fi
    if [ -n "$VICTORIA_PORT" ] && [ "$VICTORIA_PORT" = "$port" ] && [ "$exclude_service" != "victoria" ]; then
        echo "VictoriaMetrics"
        return 0
    fi
    if [ -n "$VMAGENT_PORT" ] && [ "$VMAGENT_PORT" = "$port" ] && [ "$exclude_service" != "vmagent" ]; then
        echo "vmagent"
        return 0
    fi
    if [ -n "$NODE_EXPORTER_PORT" ] && [ "$NODE_EXPORTER_PORT" = "$port" ] && [ "$exclude_service" != "node" ]; then
        echo "Node Exporter"
        return 0
    fi
    if [ -n "$UPTIME_EXPORTER_PORT" ] && [ "$UPTIME_EXPORTER_PORT" = "$port" ] && [ "$exclude_service" != "uptime" ]; then
        echo "Uptime Exporter"
        return 0
    fi
    if [ -n "$STATE_EXPORTER_PORT" ] && [ "$STATE_EXPORTER_PORT" = "$port" ] && [ "$exclude_service" != "state" ]; then
        echo "State Exporter"
        return 0
    fi

    return 1
}

# Helper function to read port input with navigation support
# Returns: "BACK" if user wants to go back, "QUIT" if user wants to quit, or the port number
read_port_with_navigation() {
    local prompt="$1"
    local suggested_port="$2"
    local user_input

    read -p "$prompt" user_input </dev/tty || user_input=""

    # Trim whitespace and convert to lowercase for comparison
    user_input=$(echo "$user_input" | xargs)
    local user_input_lower=$(echo "$user_input" | tr '[:upper:]' '[:lower:]')

    # Check for navigation commands
    if [ "$user_input_lower" = "b" ] || [ "$user_input_lower" = "back" ]; then
        echo "BACK"
        return
    elif [ "$user_input_lower" = "q" ] || [ "$user_input_lower" = "quit" ]; then
        echo "QUIT"
        return
    fi

    # Empty input uses suggested port
    if [ -z "$user_input" ]; then
        echo "$suggested_port"
        return
    fi

    # Return the port number
    echo "$user_input"
}

step_port_configuration() {
    clear_screen
    show_progress 2
    print_step 2 "Port Configuration"

    echo "Configure ports for dashboard services."
    echo "Options: [Enter] use suggested port | [b] go back | [q] quit"
    echo ""

    # 1. Grafana port
    if [ -z "$GRAFANA_PORT" ]; then
        local suggested_grafana=$(find_available_port 3000)
        if [ "$suggested_grafana" -ne 3000 ]; then
            print_warning "Port 3000 is in use"
        fi
        while true; do
            local port_input=$(read_port_with_navigation "Grafana port [$suggested_grafana]: " "$suggested_grafana")

            # Handle navigation
            if [ "$port_input" = "BACK" ]; then
                return 1  # Go back to Requirements
            elif [ "$port_input" = "QUIT" ]; then
                print_info "Installation cancelled"
                exit 0
            fi

            GRAFANA_PORT=$port_input

            if ! [[ "$GRAFANA_PORT" =~ ^[0-9]+$ ]] || [ "$GRAFANA_PORT" -lt 1024 ] || [ "$GRAFANA_PORT" -gt 65535 ]; then
                print_error "Invalid port. Enter a port between 1024-65535"
                continue
            fi

            if check_port "$GRAFANA_PORT"; then
                suggested_grafana=$(find_available_port $((GRAFANA_PORT + 1)))
                print_warning "Port $GRAFANA_PORT is in use. Try $suggested_grafana"
                continue
            fi

            break
        done
        print_status "Grafana port: $GRAFANA_PORT"
    else
        print_status "Grafana port: $GRAFANA_PORT (previously configured)"
    fi

    echo ""

    # 2. VictoriaMetrics port
    if [ -z "$VICTORIA_PORT" ]; then
        local suggested_victoria=$(find_available_port 8428)
        if [ "$suggested_victoria" -ne 8428 ]; then
            print_warning "Port 8428 is in use"
        fi
        while true; do
            local port_input=$(read_port_with_navigation "VictoriaMetrics port [$suggested_victoria]: " "$suggested_victoria")

            # Handle navigation
            if [ "$port_input" = "BACK" ]; then
                return 1  # Go back to Requirements
            elif [ "$port_input" = "QUIT" ]; then
                print_info "Installation cancelled"
                exit 0
            fi

            VICTORIA_PORT=$port_input

            if ! [[ "$VICTORIA_PORT" =~ ^[0-9]+$ ]] || [ "$VICTORIA_PORT" -lt 1024 ] || [ "$VICTORIA_PORT" -gt 65535 ]; then
                print_error "Invalid port. Enter a port between 1024-65535"
                continue
            fi

            if check_port "$VICTORIA_PORT"; then
                suggested_victoria=$(find_available_port $((VICTORIA_PORT + 1)))
                print_warning "Port $VICTORIA_PORT is in use. Try $suggested_victoria"
                continue
            fi

            # Check if port already selected for another service
            local conflict_service=$(is_port_already_selected "$VICTORIA_PORT" "victoria")
            if [ -n "$conflict_service" ]; then
                print_warning "Port $VICTORIA_PORT is already selected for $conflict_service"
                continue
            fi

            break
        done
        print_status "VictoriaMetrics port: $VICTORIA_PORT"
    else
        print_status "VictoriaMetrics port: $VICTORIA_PORT (previously configured)"
    fi

    echo ""

    # 3. vmagent port
    if [ -z "$VMAGENT_PORT" ]; then
        local suggested_vmagent=$(find_available_port 8427)
        if [ "$suggested_vmagent" -ne 8427 ]; then
            print_warning "Port 8427 is in use"
        fi
        while true; do
            local port_input=$(read_port_with_navigation "vmagent port [$suggested_vmagent]: " "$suggested_vmagent")

            # Handle navigation
            if [ "$port_input" = "BACK" ]; then
                return 1  # Go back to Requirements
            elif [ "$port_input" = "QUIT" ]; then
                print_info "Installation cancelled"
                exit 0
            fi

            VMAGENT_PORT=$port_input

            if ! [[ "$VMAGENT_PORT" =~ ^[0-9]+$ ]] || [ "$VMAGENT_PORT" -lt 1024 ] || [ "$VMAGENT_PORT" -gt 65535 ]; then
                print_error "Invalid port. Enter a port between 1024-65535"
                continue
            fi

            if check_port "$VMAGENT_PORT"; then
                suggested_vmagent=$(find_available_port $((VMAGENT_PORT + 1)))
                print_warning "Port $VMAGENT_PORT is in use. Try $suggested_vmagent"
                continue
            fi

            # Check if port already selected for another service
            local conflict_service=$(is_port_already_selected "$VMAGENT_PORT" "vmagent")
            if [ -n "$conflict_service" ]; then
                print_warning "Port $VMAGENT_PORT is already selected for $conflict_service"
                continue
            fi

            break
        done
        print_status "vmagent port: $VMAGENT_PORT"
    else
        print_status "vmagent port: $VMAGENT_PORT (previously configured)"
    fi

    echo ""

    # 4. Node Exporter port
    if [ -z "$NODE_EXPORTER_PORT" ]; then
        local suggested_node=$(find_available_port 9100)
        if [ "$suggested_node" -ne 9100 ]; then
            print_warning "Port 9100 is in use"
        fi
        while true; do
            local port_input=$(read_port_with_navigation "Node Exporter port [$suggested_node]: " "$suggested_node")

            # Handle navigation
            if [ "$port_input" = "BACK" ]; then
                return 1  # Go back to Requirements
            elif [ "$port_input" = "QUIT" ]; then
                print_info "Installation cancelled"
                exit 0
            fi

            NODE_EXPORTER_PORT=$port_input

            if ! [[ "$NODE_EXPORTER_PORT" =~ ^[0-9]+$ ]] || [ "$NODE_EXPORTER_PORT" -lt 1024 ] || [ "$NODE_EXPORTER_PORT" -gt 65535 ]; then
                print_error "Invalid port. Enter a port between 1024-65535"
                continue
            fi

            if check_port "$NODE_EXPORTER_PORT"; then
                suggested_node=$(find_available_port $((NODE_EXPORTER_PORT + 1)))
                print_warning "Port $NODE_EXPORTER_PORT is in use. Try $suggested_node"
                continue
            fi

            # Check if port already selected for another service
            local conflict_service=$(is_port_already_selected "$NODE_EXPORTER_PORT" "node")
            if [ -n "$conflict_service" ]; then
                print_warning "Port $NODE_EXPORTER_PORT is already selected for $conflict_service"
                continue
            fi

            break
        done
        print_status "Node Exporter port: $NODE_EXPORTER_PORT"
    else
        print_status "Node Exporter port: $NODE_EXPORTER_PORT (previously configured)"
    fi

    echo ""

    # 5. Uptime Exporter port
    if [ -z "$UPTIME_EXPORTER_PORT" ]; then
        local suggested_uptime=$(find_available_port 9101)
        if [ "$suggested_uptime" -ne 9101 ]; then
            print_warning "Port 9101 is in use"
        fi
        while true; do
            local port_input=$(read_port_with_navigation "Uptime Exporter port [$suggested_uptime]: " "$suggested_uptime")

            # Handle navigation
            if [ "$port_input" = "BACK" ]; then
                return 1  # Go back to Requirements
            elif [ "$port_input" = "QUIT" ]; then
                print_info "Installation cancelled"
                exit 0
            fi

            UPTIME_EXPORTER_PORT=$port_input

            if ! [[ "$UPTIME_EXPORTER_PORT" =~ ^[0-9]+$ ]] || [ "$UPTIME_EXPORTER_PORT" -lt 1024 ] || [ "$UPTIME_EXPORTER_PORT" -gt 65535 ]; then
                print_error "Invalid port. Enter a port between 1024-65535"
                continue
            fi

            if check_port "$UPTIME_EXPORTER_PORT"; then
                suggested_uptime=$(find_available_port $((UPTIME_EXPORTER_PORT + 1)))
                print_warning "Port $UPTIME_EXPORTER_PORT is in use. Try $suggested_uptime"
                continue
            fi

            # Check if port already selected for another service
            local conflict_service=$(is_port_already_selected "$UPTIME_EXPORTER_PORT" "uptime")
            if [ -n "$conflict_service" ]; then
                print_warning "Port $UPTIME_EXPORTER_PORT is already selected for $conflict_service"
                continue
            fi

            break
        done
        print_status "Uptime Exporter port: $UPTIME_EXPORTER_PORT"
    else
        print_status "Uptime Exporter port: $UPTIME_EXPORTER_PORT (previously configured)"
    fi

    echo ""

    # 6. State Exporter port
    if [ -z "$STATE_EXPORTER_PORT" ]; then
        local suggested_state=$(find_available_port 9102)
        if [ "$suggested_state" -ne 9102 ]; then
            print_warning "Port 9102 is in use"
        fi
        while true; do
            local port_input=$(read_port_with_navigation "State Exporter port [$suggested_state]: " "$suggested_state")

            # Handle navigation
            if [ "$port_input" = "BACK" ]; then
                return 1  # Go back to Requirements
            elif [ "$port_input" = "QUIT" ]; then
                print_info "Installation cancelled"
                exit 0
            fi

            STATE_EXPORTER_PORT=$port_input

            if ! [[ "$STATE_EXPORTER_PORT" =~ ^[0-9]+$ ]] || [ "$STATE_EXPORTER_PORT" -lt 1024 ] || [ "$STATE_EXPORTER_PORT" -gt 65535 ]; then
                print_error "Invalid port. Enter a port between 1024-65535"
                continue
            fi

            if check_port "$STATE_EXPORTER_PORT"; then
                suggested_state=$(find_available_port $((STATE_EXPORTER_PORT + 1)))
                print_warning "Port $STATE_EXPORTER_PORT is in use. Try $suggested_state"
                continue
            fi

            # Check if port already selected for another service
            local conflict_service=$(is_port_already_selected "$STATE_EXPORTER_PORT" "state")
            if [ -n "$conflict_service" ]; then
                print_warning "Port $STATE_EXPORTER_PORT is already selected for $conflict_service"
                continue
            fi

            break
        done
        print_status "State Exporter port: $STATE_EXPORTER_PORT"
    else
        print_status "State Exporter port: $STATE_EXPORTER_PORT (previously configured)"
    fi

    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo ""

    # Check if ports were already configured
    if [ -n "$GRAFANA_PORT" ] && [ -n "$VICTORIA_PORT" ] && [ -n "$NODE_EXPORTER_PORT" ] && [ -n "$UPTIME_EXPORTER_PORT" ] && [ -n "$STATE_EXPORTER_PORT" ] && [ -n "$VMAGENT_PORT" ]; then
        echo "Options:"
        echo "  [Enter] Continue to Environment Setup"
        echo "  [r]     Reconfigure ports"
        echo "  [b]     Go back to Requirements"
        echo "  [q]     Quit installation"
        echo ""
        read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
        echo

        case $choice in
            r|R)
                # Clear ports and re-run this step
                GRAFANA_PORT=""
                VICTORIA_PORT=""
                NODE_EXPORTER_PORT=""
                UPTIME_EXPORTER_PORT=""
                STATE_EXPORTER_PORT=""
                VMAGENT_PORT=""
                step_port_configuration
                return $?
                ;;
            b|B) return 1 ;;  # Go back
            q|Q) print_info "Installation cancelled"; exit 0 ;;
            *) return 0 ;;    # Continue
        esac
    else
        echo "Options:"
        echo "  [Enter] Continue to Environment Setup"
        echo "  [b]     Go back to Requirements"
        echo "  [q]     Quit installation"
        echo ""
        read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
        echo

        case $choice in
            b|B) return 1 ;;  # Go back
            q|Q) print_info "Installation cancelled"; exit 0 ;;
            *) return 0 ;;    # Continue
        esac
    fi
}

# ==============================================================================
# STEP 3: ENVIRONMENT CONFIGURATION
# ==============================================================================

step_environment_configuration() {
    clear_screen
    show_progress 3
    print_step 3 "Environment Configuration"

    # Check if .env already exists
    if [ -f ".env" ]; then
        print_info ".env file found"
        echo ""

        # Source and display current config
        set -a
        source .env 2>/dev/null || true
        set +a

        echo "Current configuration:"
        echo "  RIPPLED_WS_URL:        ${RIPPLED_WS_URL:-not set}"
        echo "  RIPPLED_HTTP_URL:      ${RIPPLED_HTTP_URL:-not set}"
        echo "  VALIDATOR_PUBLIC_KEY:  ${VALIDATOR_PUBLIC_KEY:0:10}...${VALIDATOR_PUBLIC_KEY: -10}"
        echo ""

        read -p "Use existing .env configuration? [Y/n]: " -n 1 -r </dev/tty || REPLY="Y"
        echo

        if [[ $REPLY =~ ^[Yy]$ ]] || [[ -z $REPLY ]]; then
            # Validate existing .env
            ENV_VALID=true

            if [ -z "$RIPPLED_WS_URL" ] || [[ ! "$RIPPLED_WS_URL" =~ ^ws:// ]]; then
                print_error "RIPPLED_WS_URL is invalid"
                ENV_VALID=false
            fi

            if [ -z "$VALIDATOR_PUBLIC_KEY" ] || [[ ! "$VALIDATOR_PUBLIC_KEY" =~ ^nH ]]; then
                print_error "VALIDATOR_PUBLIC_KEY is invalid"
                ENV_VALID=false
            fi

            if [ "$ENV_VALID" = false ]; then
                print_error ".env file is invalid"
                echo ""
                read -p "Run auto-detection to recreate .env? [Y/n]: " -n 1 -r </dev/tty || REPLY="Y"
                echo
                if [[ ! $REPLY =~ ^[Yy]$ ]] && [[ ! -z $REPLY ]]; then
                    print_info "Please fix .env manually and run installer again"
                    exit 1
                fi
                # Fall through to auto-detection
            else
                print_status ".env configuration is valid"
                echo ""
                echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
                echo ""
                echo "Options:"
                echo "  [Enter] Continue to Review & Install"
                echo "  [b]     Go back to Port Configuration"
                echo "  [q]     Quit installation"
                echo ""
                read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
                echo

                case $choice in
                    b|B) return 1 ;;  # Go back
                    q|Q) print_info "Installation cancelled"; exit 0 ;;
                    *) return 0 ;;    # Continue
                esac
                return
            fi
        fi
    fi

    # Run auto-detection
    print_info "Running rippled auto-detection..."
    echo ""

    if [ -f "scripts/detect-rippled.sh" ]; then
        if bash scripts/detect-rippled.sh .env; then
            print_status "Auto-detection completed successfully"
            echo ""

            # Display detected configuration
            set -a
            source .env
            set +a

            echo "Detected configuration:"
            echo "  RIPPLED_WS_URL:        $RIPPLED_WS_URL"
            echo "  RIPPLED_HTTP_URL:      $RIPPLED_HTTP_URL"
            echo "  VALIDATOR_PUBLIC_KEY:  ${VALIDATOR_PUBLIC_KEY:0:10}...${VALIDATOR_PUBLIC_KEY: -10}"
            echo ""
        else
            print_error "Auto-detection failed"

            if [ -f ".env.example" ]; then
                cp .env.example .env
                print_status "Created .env from template"
                print_warning "Please edit .env manually and run installer again"
                exit 1
            else
                print_error ".env.example not found"
                exit 1
            fi
        fi
    else
        print_error "Auto-detection script not found"

        if [ -f ".env.example" ]; then
            cp .env.example .env
            print_status "Created .env from template"
            print_warning "Please edit .env manually and run installer again"
            exit 1
        else
            print_error ".env.example not found"
            exit 1
        fi
    fi

    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Options:"
    echo "  [Enter] Continue to Review & Install"
    echo "  [b]     Go back to Port Configuration"
    echo "  [q]     Quit installation"
    echo ""
    read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
    echo

    case $choice in
        b|B) return 1 ;;  # Go back
        q|Q) print_info "Installation cancelled"; exit 0 ;;
        *) return 0 ;;    # Continue
    esac
}

# ==============================================================================
# STEP 4: REVIEW & INSTALL
# ==============================================================================

step_review_and_install() {
    clear_screen
    show_progress 4
    print_step 4 "Review Configuration & Install"

    echo "Please review your configuration:"
    echo ""
    echo -e "${CYAN}Port Configuration:${NC}"
    echo "  Grafana:          http://localhost:$GRAFANA_PORT"
    echo "  VictoriaMetrics:  http://localhost:$VICTORIA_PORT"
    echo "  vmagent:          http://localhost:$VMAGENT_PORT"
    echo "  Node Exporter:    http://localhost:$NODE_EXPORTER_PORT"
    echo "  Uptime Exporter:  http://localhost:$UPTIME_EXPORTER_PORT"
    echo "  State Exporter:   http://localhost:$STATE_EXPORTER_PORT"
    echo ""
    echo -e "${CYAN}Environment Configuration:${NC}"

    set -a
    source .env
    set +a

    echo "  RIPPLED_WS_URL:        $RIPPLED_WS_URL"
    echo "  RIPPLED_HTTP_URL:      $RIPPLED_HTTP_URL"
    echo "  VALIDATOR_PUBLIC_KEY:  ${VALIDATOR_PUBLIC_KEY:0:10}...${VALIDATOR_PUBLIC_KEY: -10}"
    echo ""
    echo -e "${CYAN}Alert Configuration:${NC}"
    echo "  14 alert rules will be automatically configured"
    echo "  Post-install: Configure email/webhooks in Grafana"
    echo "  Documentation: config/grafana/provisioning/README.md"
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Options:"
    echo "  [Enter] Start Installation"
    echo "  [b]     Go back to Environment Setup"
    echo "  [q]     Quit installation"
    echo ""
    read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
    echo

    case $choice in
        b|B) return 1 ;;  # Go back
        q|Q) print_info "Installation cancelled"; exit 0 ;;
    esac

    # Proceed with installation
    echo ""
    print_info "Starting installation..."
    echo ""

    # Backup docker-compose.yml
    cp docker-compose.yml docker-compose.yml.backup
    log "Backed up docker-compose.yml"

    # Update ports in docker-compose.yml
    print_info "Configuring ports..."

    # === GENERATE CONFIG FILES FROM TEMPLATES ===
    # Export port variables for envsubst
    export VICTORIA_METRICS_PORT=$VICTORIA_PORT
    export NODE_EXPORTER_PORT
    export UPTIME_EXPORTER_PORT
    export STATE_EXPORTER_PORT
    export VMAGENT_PORT
    export COLLECTOR_PORT

    # Generate scrape.yml from template
    if [ -f "config/vmagent/scrape.yml.template" ]; then
        envsubst < config/vmagent/scrape.yml.template > config/vmagent/scrape.yml
        log "Generated config/vmagent/scrape.yml from template"
    else
        print_error "scrape.yml.template not found!"
        exit 1
    fi

    # Generate datasource.yml from template
    if [ -f "config/grafana/provisioning/datasources/datasource.yml.template" ]; then
        envsubst < config/grafana/provisioning/datasources/datasource.yml.template > config/grafana/provisioning/datasources/datasource.yml
        log "Generated config/grafana/provisioning/datasources/datasource.yml from template"
    else
        print_error "datasource.yml.template not found!"
        exit 1
    fi

    # === GRAFANA PORT ===
    # Update GF_SERVER_HTTP_PORT (Grafana uses host network mode, so this is the actual listening port)
    sed -i "s/GF_SERVER_HTTP_PORT=[0-9]*/GF_SERVER_HTTP_PORT=$GRAFANA_PORT/" docker-compose.yml

    # === VICTORIA METRICS PORT ===
    # Update port mapping (both external:internal must match) - regex handles any existing port
    sed -i "s/- \"[0-9]*:[0-9]*\"/- \"$VICTORIA_PORT:$VICTORIA_PORT\"/" docker-compose.yml
    # Update VictoriaMetrics listen address (must match internal port) - regex for reinstall support
    sed -i "s/--httpListenAddr=:[0-9]*/--httpListenAddr=:$VICTORIA_PORT/" docker-compose.yml
    # Update vmagent remoteWrite URL - regex for reinstall support
    sed -i "s|-remoteWrite.url=http://localhost:[0-9]*/api/v1/write|-remoteWrite.url=http://localhost:$VICTORIA_PORT/api/v1/write|" docker-compose.yml
    # Update collector VICTORIA_METRICS_URL in docker-compose.yml default - regex for reinstall support
    sed -i "s|VICTORIA_METRICS_URL=\${VICTORIA_METRICS_URL:-http://localhost:[0-9]*}|VICTORIA_METRICS_URL=\${VICTORIA_METRICS_URL:-http://localhost:$VICTORIA_PORT}|" docker-compose.yml
    # Update collector VICTORIA_METRICS_URL in .env file (use regex to match any port)
    sed -i "s|VICTORIA_METRICS_URL=http://localhost:[0-9]*|VICTORIA_METRICS_URL=http://localhost:$VICTORIA_PORT|" .env
    # Note: datasource.yml is now generated from template above

    # === NODE EXPORTER PORT ===
    # Update listen address - regex for reinstall support
    sed -i "s/--web.listen-address=:[0-9]*/--web.listen-address=:$NODE_EXPORTER_PORT/" docker-compose.yml
    # Update healthcheck URL - use context from node-exporter to uptime-exporter section
    sed -i "/node-exporter/,/uptime-exporter/{s|http://localhost:[0-9]*/metrics|http://localhost:$NODE_EXPORTER_PORT/metrics|}" docker-compose.yml
    # Note: scrape.yml is now generated from template above

    # === UPTIME EXPORTER PORT ===
    # Update EXPORTER_PORT env var in uptime-exporter section (use context)
    sed -i "/uptime-exporter/,/state-exporter/{s/EXPORTER_PORT=[0-9]*/EXPORTER_PORT=$UPTIME_EXPORTER_PORT/}" docker-compose.yml
    # Update healthcheck URL in uptime-exporter section
    sed -i "/uptime-exporter/,/state-exporter/{s|http://localhost:[0-9]*/metrics|http://localhost:$UPTIME_EXPORTER_PORT/metrics|}" docker-compose.yml

    # === STATE EXPORTER PORT ===
    # Update EXPORTER_PORT env var in state-exporter section (use context)
    sed -i "/state-exporter/,/vmagent:/{s/EXPORTER_PORT=[0-9]*/EXPORTER_PORT=$STATE_EXPORTER_PORT/}" docker-compose.yml
    # Update healthcheck URL in state-exporter section
    sed -i "/state-exporter/,/vmagent:/{s|http://localhost:[0-9]*/metrics|http://localhost:$STATE_EXPORTER_PORT/metrics|}" docker-compose.yml
    # Note: datasource.yml and scrape.yml are generated from templates above

    # === VMAGENT PORT ===
    # Update vmagent httpListenAddr (use context to target vmagent section, not VictoriaMetrics)
    # First check if the line exists, if not add it after remoteWrite.url
    if grep -q "httpListenAddr" docker-compose.yml; then
        sed -i "/vmagent:/,/autoheal:/{s/-httpListenAddr=:[0-9]*/-httpListenAddr=:$VMAGENT_PORT/}" docker-compose.yml
    else
        # Add the line after remoteWrite.url in vmagent section
        sed -i "/vmagent:/,/autoheal:/{/-remoteWrite.url=/a\      - '-httpListenAddr=:$VMAGENT_PORT'}" docker-compose.yml
    fi

    print_status "Ports configured"

    # Process dashboard template
    print_info "Configuring dashboard..."
    if [ -f "config/grafana/provisioning/dashboards/xrpl-validator-main.json.template" ]; then
        sed "s/{{VALIDATOR_PUBLIC_KEY}}/$VALIDATOR_PUBLIC_KEY/g" \
            config/grafana/provisioning/dashboards/xrpl-validator-main.json.template > \
            config/grafana/provisioning/dashboards/xrpl-validator-main.json
        print_status "Dashboard configured with validator public key"
    else
        print_warning "Dashboard template not found, skipping"
    fi

    # Build and start containers
    print_info "Building Docker images..."
    docker compose build 2>&1 | tee -a "$LOG_FILE"

    print_info "Starting containers..."
    docker compose up -d 2>&1 | tee -a "$LOG_FILE"

    # Wait for services
    print_info "Waiting for services to start (30 seconds)..."
    sleep 30

    # Health checks
    print_info "Running health checks..."

    if docker compose ps | grep -q "Up"; then
        print_status "All containers are running"
    else
        print_warning "Some containers may not have started"
    fi

    if timeout 10 curl -s "http://localhost:$VICTORIA_PORT/metrics" > /dev/null 2>&1; then
        print_status "VictoriaMetrics is responding"
    else
        print_warning "VictoriaMetrics not responding yet"
    fi

    if timeout 10 curl -s "http://localhost:$GRAFANA_PORT/api/health" | grep -q "ok"; then
        print_status "Grafana is responding"

        # Wait a bit more for dashboard provisioning to complete
        print_info "Waiting for dashboard provisioning (15 seconds)..."
        sleep 15
        print_status "Dashboard provisioned and ready for use"
    else
        print_warning "Grafana not responding yet"
    fi

    # Clean up backup
    rm -f docker-compose.yml.backup
    log "Installation completed successfully"

    # Success screen
    clear_screen
    echo -e "${GREEN}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║                   Installation Complete! ✓                    ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"

    print_status "XRPL Monitor is now running"
    echo ""
    echo -e "${CYAN}Access your dashboard:${NC}"
    echo "  Grafana:          http://localhost:$GRAFANA_PORT"
    echo "  VictoriaMetrics:  http://localhost:$VICTORIA_PORT"
    echo ""
    echo -e "${CYAN}Default Grafana credentials:${NC}"
    echo "  Username: admin"
    echo "  Password: admin"
    echo -e "  ${YELLOW}(Change on first login)${NC}"
    echo ""
    echo -e "${CYAN}Next Steps:${NC}"
    echo "  1. Log into Grafana and change the admin password"
    echo "  2. Configure email/webhook notifications:"
    echo "     See: config/grafana/provisioning/README.md"
    echo "  3. Review alert rules in Grafana → Alerting"
    echo ""
    echo -e "${CYAN}Useful commands:${NC}"
    echo "  View logs:        docker compose logs -f"
    echo "  Stop services:    docker compose stop"
    echo "  Restart services: docker compose restart"
    echo "  Remove all:       docker compose down -v"
    echo ""
    echo -e "${BLUE}Installation log: $LOG_FILE${NC}"
    echo ""
}

# ==============================================================================
# MAIN INSTALLATION FLOW
# ==============================================================================

main() {
    # Initial screen
    clear_screen
    echo ""
    print_info "Installation log: $LOG_FILE"
    echo ""
    read -p "Press Enter to begin installation..." </dev/tty

    # Step tracker (allows navigation)
    current_step=1

    while true; do
        case $current_step in
            1)
                if step_requirements; then
                    current_step=2
                else
                    # User chose to go back from step 1 - show intro again
                    clear_screen
                    echo ""
                    print_info "Installation log: $LOG_FILE"
                    echo ""
                    echo "Options:"
                    echo "  [Enter] Continue to System Requirements"
                    echo "  [q]     Quit installation"
                    echo ""
                    read -p "Choose: " -n 1 -r choice </dev/tty || choice=""
                    echo
                    case $choice in
                        q|Q) print_info "Installation cancelled"; exit 0 ;;
                        *) current_step=1 ;;  # Go back to step 1
                    esac
                fi
                ;;
            2)
                if step_port_configuration; then
                    current_step=3
                else
                    current_step=1  # Go back
                fi
                ;;
            3)
                if step_environment_configuration; then
                    current_step=4
                else
                    current_step=2  # Go back
                fi
                ;;
            4)
                if step_review_and_install; then
                    break  # Installation complete
                else
                    current_step=3  # Go back
                fi
                ;;
            *)
                print_error "Invalid step: $current_step"
                exit 1
                ;;
        esac
    done
}

# Run installation
main
