#!/bin/bash

# Docker runner script for VAPID Demo
# Simplified commands for common Docker operations

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

function print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}================================${NC}"
}

function print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

function print_error() {
    echo -e "${RED}✗ $1${NC}"
}

function print_info() {
    echo -e "${YELLOW}→ $1${NC}"
}

function check_docker() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed"
        echo "Install from: https://docs.docker.com/get-docker/"
        exit 1
    fi

    if ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose is not installed"
        echo "Install from: https://docs.docker.com/compose/install/"
        exit 1
    fi

    print_success "Docker and Docker Compose are installed"
}

function start_app() {
    print_header "Starting VAPID Demo"

    check_docker

    print_info "Building and starting containers..."
    docker-compose up -d

    print_success "Containers started successfully!"
    echo ""
    print_info "Waiting for services to be ready..."
    sleep 3

    # Get ngrok URL
    NGROK_URL=$(curl -s http://localhost:4040/api/tunnels 2>/dev/null | grep -o '"public_url":"https://[^"]*' | grep -o 'https://[^"]*' | head -n 1)

    echo ""
    print_header "Access URLs"
    echo "  Local:       http://localhost:3000"
    if [ -n "$NGROK_URL" ]; then
        echo "  HTTPS:       $NGROK_URL"
    fi
    echo "  Admin:       http://localhost:3000/admin.html"
    echo "  ngrok UI:    http://localhost:4040"
    echo ""
    print_header "View Logs"
    echo "  docker-compose logs -f"
    echo ""
}

function stop_app() {
    print_header "Stopping VAPID Demo"
    docker-compose stop
    print_success "Containers stopped"
}

function restart_app() {
    print_header "Restarting VAPID Demo"
    docker-compose restart
    print_success "Containers restarted"
}

function logs_app() {
    print_header "Viewing Logs"
    docker-compose logs -f
}

function status_app() {
    print_header "Container Status"
    docker-compose ps
    echo ""
    print_header "Resource Usage"
    docker stats --no-stream vapid-demo vapid-ngrok 2>/dev/null || true
}

function clean_app() {
    print_header "Cleaning Up"

    read -p "This will remove all containers, volumes, and data. Continue? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        docker-compose down -v
        print_success "Cleanup complete"
    else
        print_info "Cleanup cancelled"
    fi
}

function backup_db() {
    print_header "Backing Up Database"

    BACKUP_DIR="./backups"
    mkdir -p "$BACKUP_DIR"

    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    BACKUP_FILE="$BACKUP_DIR/vapid_demo_$TIMESTAMP.db"

    docker cp vapid-demo:/app/db/vapid_demo.db "$BACKUP_FILE" 2>/dev/null || {
        print_error "Failed to backup database. Is the container running?"
        exit 1
    }

    print_success "Database backed up to: $BACKUP_FILE"
}

function restore_db() {
    print_header "Restoring Database"

    if [ -z "$1" ]; then
        print_error "Usage: $0 restore <backup-file>"
        echo ""
        echo "Available backups:"
        ls -1 ./backups/*.db 2>/dev/null || echo "  No backups found"
        exit 1
    fi

    if [ ! -f "$1" ]; then
        print_error "Backup file not found: $1"
        exit 1
    fi

    read -p "This will overwrite the current database. Continue? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        docker-compose stop vapid-demo
        docker cp "$1" vapid-demo:/app/db/vapid_demo.db
        docker-compose start vapid-demo
        print_success "Database restored from: $1"
    else
        print_info "Restore cancelled"
    fi
}

function shell_app() {
    print_header "Opening Shell in Container"
    docker-compose exec vapid-demo sh
}

function show_help() {
    cat << EOF
VAPID Demo - Docker Runner

Usage: $0 <command> [options]

Commands:
  start       Start all containers (default)
  stop        Stop all containers
  restart     Restart all containers
  logs        View logs (follow mode)
  status      Show container status and resource usage
  clean       Remove all containers and volumes
  backup      Backup database
  restore     Restore database from backup
  shell       Open shell in container
  build       Rebuild containers
  help        Show this help message

Examples:
  $0 start              # Start the application
  $0 logs               # View logs
  $0 backup             # Backup database
  $0 restore backups/vapid_demo_20240115_120000.db
  $0 shell              # Access container shell

For more information, see DOCKER.md
EOF
}

function build_app() {
    print_header "Building Containers"
    docker-compose build --no-cache
    print_success "Build complete"
}

# Main script logic
case "${1:-start}" in
    start)
        start_app
        ;;
    stop)
        stop_app
        ;;
    restart)
        restart_app
        ;;
    logs)
        logs_app
        ;;
    status)
        status_app
        ;;
    clean)
        clean_app
        ;;
    backup)
        backup_db
        ;;
    restore)
        restore_db "$2"
        ;;
    shell)
        shell_app
        ;;
    build)
        build_app
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        print_error "Unknown command: $1"
        echo ""
        show_help
        exit 1
        ;;
esac
