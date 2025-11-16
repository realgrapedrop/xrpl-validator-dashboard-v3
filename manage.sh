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
SERVICES=("collector" "grafana" "victoria-metrics" "vmagent" "node-exporter")
GRAFANA_PORT=$(grep -oP '(?<=- ")[0-9]+(?=:3000")' docker-compose.yml 2>/dev/null || echo "3003")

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
    local container_name="xrpl-monitor-${service}"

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

    # Collector
    printf "  %-20s " "Collector:"
    get_service_status "collector" || true

    # Grafana
    printf "  %-20s " "Grafana:"
    local grafana_status
    grafana_status=$(get_service_status "grafana" || echo -e "${YELLOW}Not found${NC}")
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^xrpl-monitor-grafana$"; then
        echo -e "${grafana_status} (http://localhost:${GRAFANA_PORT})"
    else
        echo -e "${grafana_status}"
    fi

    # VictoriaMetrics
    printf "  %-20s " "VictoriaMetrics:"
    get_service_status "victoria-metrics" || true

    # vmagent
    printf "  %-20s " "vmagent:"
    get_service_status "vmagent" || true

    # Node Exporter
    printf "  %-20s " "Node Exporter:"
    get_service_status "node-exporter" || true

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

# Interactive menu
show_menu() {
    show_banner

    echo -e "${BLUE}💡 Tip: For quick commands, run './manage.sh --help'${NC}"
    echo ""

    show_status

    echo "What would you like to do?"
    echo ""
    echo "  1) Start all services"
    echo "  2) Stop all services"
    echo "  3) Restart all services"
    echo "  4) Restart specific service"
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
            read -p "Stop all services? [y/N]: " confirm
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
            echo ""
            echo "Available services: ${SERVICES[*]}"
            read -p "Enter service name: " service
            echo ""
            restart_services "$service"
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
