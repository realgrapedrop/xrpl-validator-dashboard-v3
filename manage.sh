#!/bin/bash
#
# XRPL Monitor v3.0 - Management Script
# Interactive service management with command-line support
#
# Version: 3.0.0
# Last Updated: 2025-11-16
#

# Note: Don't use 'set -e' for interactive menu (allows errors to be handled gracefully)

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Service names
SERVICES=("collector" "grafana" "victoria-metrics" "vmagent" "node-exporter" "uptime-exporter")

# Get ports from docker-compose.yml
GRAFANA_PORT=$(grep -A5 "^  grafana:" docker-compose.yml | grep -oP '(?<=- ")[0-9]+(?=:3000")' 2>/dev/null || echo "3003")
VICTORIA_PORT=$(grep -A10 "^  victoria-metrics:" docker-compose.yml | grep -oP '(?<=- ")[0-9]+(?=:8428")' 2>/dev/null || echo "8428")
NODE_EXPORTER_PORT=$(grep -A5 "^  node-exporter:" docker-compose.yml | grep -oP '(?<=- ")[0-9]+(?=:9100")' 2>/dev/null || echo "9103")

# Print functions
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

# Banner
show_banner() {
    echo -e "${BLUE}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║            XRPL Monitor v3.0 - Management Console             ║
║               Real-time validator monitoring                  ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
}

# Show help
show_help() {
    cat << EOF
XRPL Monitor v3.0 - Management Script

Usage:
  ./manage.sh                    Interactive menu (default)
  ./manage.sh [COMMAND] [SERVICE]

Commands:
  start                 Start all services
  stop                  Stop all services
  restart [SERVICE]     Restart all or specific service
  status                Show service status
  logs [SERVICE]        View logs (default: collector)
  rebuild [SERVICE]     Rebuild and restart service
  --help, -h            Show this help message

Services:
  collector, grafana, victoria-metrics, vmagent, node-exporter

Examples:
  ./manage.sh start                # Start all services
  ./manage.sh restart collector    # Restart only collector
  ./manage.sh logs                 # View collector logs (default)
  ./manage.sh logs grafana         # View grafana logs

EOF
}

# Get service status
get_service_status() {
    local service=$1
    local container_name

    # Map service names to container names
    case "$service" in
        "victoria-metrics")
            container_name="xrpl-monitor-victoria"
            ;;
        "node-exporter")
            container_name="xrpl-monitor-node-exporter"
            ;;
        "uptime-exporter")
            container_name="xrpl-monitor-uptime-exporter"
            ;;
        *)
            container_name="xrpl-monitor-${service}"
            ;;
    esac

    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^${container_name}$"; then
        echo -e "${GREEN}Running${NC}"
        return 0
    elif docker ps -a --format '{{.Names}}' 2>/dev/null | grep -q "^${container_name}$"; then
        echo -e "${RED}Stopped${NC}"
        return 1
    else
        echo -e "${YELLOW}Not found${NC}"
        return 2
    fi
}

# Show current status
show_status() {
    echo ""
    echo "Current Status:"

    # Services with web interfaces (show URLs)
    # Grafana
    printf "  %-20s " "Grafana:"
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^xrpl-monitor-grafana$"; then
        echo -e "${GREEN}Running${NC} (http://localhost:${GRAFANA_PORT})"
    else
        get_service_status "grafana" || true
    fi

    # VictoriaMetrics
    printf "  %-20s " "VictoriaMetrics:"
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^xrpl-monitor-victoria$"; then
        echo -e "${GREEN}Running${NC} (http://localhost:${VICTORIA_PORT})"
    else
        get_service_status "victoria-metrics" || true
    fi

    # Node Exporter
    printf "  %-20s " "Node Exporter:"
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^xrpl-monitor-node-exporter$"; then
        echo -e "${GREEN}Running${NC} (http://localhost:${NODE_EXPORTER_PORT})"
    else
        get_service_status "node-exporter" || true
    fi

    # Internal services (show descriptions)
    # Collector
    printf "  %-20s " "Collector:"
    local collector_status
    collector_status=$(get_service_status "collector" 2>/dev/null || echo -e "${YELLOW}Not found${NC}")
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^xrpl-monitor-collector$"; then
        echo -e "${collector_status} (Metrics collection)"
    else
        echo -e "${collector_status}"
    fi

    # vmagent
    printf "  %-20s " "vmagent:"
    local vmagent_status
    vmagent_status=$(get_service_status "vmagent" 2>/dev/null || echo -e "${YELLOW}Not found${NC}")
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^xrpl-monitor-vmagent$"; then
        echo -e "${vmagent_status} (Metrics scraper)"
    else
        echo -e "${vmagent_status}"
    fi

    # Uptime Exporter
    printf "  %-20s " "Uptime Exporter:"
    local uptime_status
    uptime_status=$(get_service_status "uptime-exporter" 2>/dev/null || echo -e "${YELLOW}Not found${NC}")
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^xrpl-monitor-uptime-exporter$"; then
        echo -e "${uptime_status} (System uptime)"
    else
        echo -e "${uptime_status}"
    fi

    echo ""
}

# Start services
start_services() {
    print_info "Starting all services..."
    docker compose up -d
    sleep 3
    print_status "All services started"
    show_status
}

# Stop services
stop_services() {
    print_info "Stopping all services..."
    docker compose stop
    print_status "All services stopped"
}

# Restart services
restart_services() {
    local service=$1

    if [ -z "$service" ]; then
        print_info "Restarting all services..."
        docker compose restart
        sleep 3
        print_status "All services restarted"
    else
        print_info "Restarting ${service}..."
        docker compose restart "$service"
        sleep 2
        print_status "${service} restarted"
    fi
    show_status
}

# View logs
view_logs() {
    local service=${1:-collector}  # Default to collector

    print_info "Viewing logs for ${service}... (Press Ctrl+C to exit)"
    echo ""
    docker compose logs -f --tail=100 "$service"
}

# Rebuild service
rebuild_service() {
    local service=$1

    if [ -z "$service" ]; then
        print_error "Please specify a service to rebuild"
        echo "Available services: ${SERVICES[*]}"
        return 1
    fi

    print_info "Rebuilding ${service}..."
    docker compose stop "$service"
    docker compose build "$service"
    docker compose up -d "$service"
    sleep 3
    print_status "${service} rebuilt and restarted"
    show_status
}

# Service management submenu
manage_single_service() {
    echo ""
    echo "Manage Single Service"
    echo ""
    echo "Available services:"
    echo "  1) Grafana"
    echo "  2) VictoriaMetrics"
    echo "  3) Collector"
    echo "  4) vmagent"
    echo "  5) Node Exporter"
    echo "  6) Uptime Exporter"
    echo "  7) Back to main menu"
    echo ""

    read -p "Select service [1-7]: " service_choice

    local selected_service
    case $service_choice in
        1) selected_service="grafana" ;;
        2) selected_service="victoria-metrics" ;;
        3) selected_service="collector" ;;
        4) selected_service="vmagent" ;;
        5) selected_service="node-exporter" ;;
        6) selected_service="uptime-exporter" ;;
        7) return ;;
        *)
            print_error "Invalid choice"
            sleep 2
            return
            ;;
    esac

    echo ""
    echo "What would you like to do with ${selected_service}?"
    echo ""
    echo "  1) Start"
    echo "  2) Stop"
    echo "  3) Restart"
    echo "  4) View logs"
    echo "  5) Rebuild"
    echo "  6) Back"
    echo ""

    read -p "Select action [1-6]: " action_choice

    case $action_choice in
        1)
            echo ""
            print_info "Starting ${selected_service}..."
            docker compose start "$selected_service"
            sleep 2
            print_status "${selected_service} started"
            show_status
            ;;
        2)
            echo ""
            print_info "Stopping ${selected_service}..."
            docker compose stop "$selected_service"
            print_status "${selected_service} stopped"
            show_status
            ;;
        3)
            echo ""
            restart_services "$selected_service"
            ;;
        4)
            echo ""
            view_logs "$selected_service"
            ;;
        5)
            echo ""
            rebuild_service "$selected_service"
            ;;
        6)
            return
            ;;
        *)
            print_error "Invalid choice"
            sleep 2
            ;;
    esac
}

# Interactive menu
show_menu() {
    show_banner

    echo -e "${BLUE}💡 Tip: For quick commands, run './manage.sh --help'${NC}"
    echo ""

    show_status

    echo "What would you like to do?"
    echo ""
    echo "  1) Start the stack"
    echo "  2) Stop the stack"
    echo "  3) Restart the stack"
    echo "  4) Manage a single service"
    echo "  5) View logs (all services)"
    echo "  6) View logs (specific service)"
    echo "  7) Check service status"
    echo "  8) Rebuild service"
    echo "  9) Exit"
    echo ""

    read -p "Enter your choice [1-9]: " choice

    case $choice in
        1)
            echo ""
            start_services
            ;;
        2)
            echo ""
            read -p "Stop the stack? [y/N]: " confirm
            if [[ $confirm =~ ^[Yy]$ ]]; then
                echo ""
                stop_services
            else
                print_info "Cancelled"
            fi
            ;;
        3)
            echo ""
            restart_services
            ;;
        4)
            manage_single_service
            ;;
        5)
            echo ""
            print_info "Viewing logs for all services... (Press Ctrl+C to exit)"
            echo ""
            docker compose logs -f --tail=50
            ;;
        6)
            echo ""
            echo "Available services: ${SERVICES[*]}"
            read -p "Enter service name [collector]: " service
            service=${service:-collector}
            echo ""
            view_logs "$service"
            ;;
        7)
            echo ""
            show_status
            ;;
        8)
            echo ""
            echo "Available services: ${SERVICES[*]}"
            read -p "Enter service name: " service
            echo ""
            rebuild_service "$service"
            ;;
        9)
            echo ""
            print_info "Goodbye!"
            exit 0
            ;;
        *)
            echo ""
            print_error "Invalid choice. Please select 1-9."
            sleep 2
            ;;
    esac

    # Return to menu unless exiting
    if [ "$choice" != "9" ]; then
        echo ""
        read -p "Press Enter to return to menu..."
        show_menu
    fi
}

# Main
main() {
    # Check if running in project directory
    if [ ! -f "docker-compose.yml" ]; then
        print_error "Error: docker-compose.yml not found"
        print_info "Please run this script from the XRPL Monitor directory"
        exit 1
    fi

    # Parse command line arguments
    case "${1:-}" in
        start)
            show_banner
            start_services
            ;;
        stop)
            show_banner
            stop_services
            ;;
        restart)
            show_banner
            restart_services "$2"
            ;;
        status)
            show_banner
            show_status
            ;;
        logs)
            show_banner
            view_logs "$2"
            ;;
        rebuild)
            show_banner
            rebuild_service "$2"
            ;;
        --help|-h|help)
            show_help
            ;;
        "")
            # No arguments - show interactive menu
            show_menu
            ;;
        *)
            print_error "Unknown command: $1"
            echo ""
            show_help
            exit 1
            ;;
    esac
}

# Run main
main "$@"
