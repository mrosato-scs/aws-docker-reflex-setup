#!/bin/bash

#################################################
# Local Development Environment Setup
#################################################

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

# Main menu
show_menu() {
    echo -e "${BLUE}Local Development Menu${NC}"
    echo "1. Start all services"
    echo "2. Stop all services"
    echo "3. View logs"
    echo "4. Rebuild containers"
    echo "5. Run tests"
    echo "6. Access database shell"
    echo "7. Access Redis CLI"
    echo "8. Clean up (remove volumes)"
    echo "9. Exit"
    echo ""
}

start_services() {
    print_header "Starting Development Environment"

    cd "$PROJECT_ROOT"

    # Check if .env exists
    if [ ! -f .env ]; then
        print_warning "Creating .env from .env.example..."
        cp .env.example .env
        print_warning "Please edit .env file with your configuration"
    fi

    print_warning "Starting Docker Compose services..."
    docker-compose up -d

    print_success "Services started!"

    echo ""
    echo "Access your application at:"
    echo "  - Main App: http://localhost:8000"
    echo "  - PostgreSQL: localhost:5432"
    echo "  - Redis: localhost:6379"
    echo ""
}

stop_services() {
    print_header "Stopping Services"

    cd "$PROJECT_ROOT"
    docker-compose down

    print_success "Services stopped"
}

view_logs() {
    print_header "Service Logs"

    echo "Select service:"
    echo "1. Reflex App"
    echo "2. PostgreSQL"
    echo "3. Redis"
    echo "4. All services"
    read -p "Choice: " choice

    cd "$PROJECT_ROOT"

    case $choice in
        1) docker-compose logs -f reflex-app ;;
        2) docker-compose logs -f postgres ;;
        3) docker-compose logs -f redis ;;
        4) docker-compose logs -f ;;
        *) echo "Invalid choice" ;;
    esac
}

rebuild_containers() {
    print_header "Rebuilding Containers"

    cd "$PROJECT_ROOT"

    print_warning "Stopping existing containers..."
    docker-compose down

    print_warning "Rebuilding images..."
    docker-compose build --no-cache

    print_warning "Starting services..."
    docker-compose up -d

    print_success "Containers rebuilt and started"
}

run_tests() {
    print_header "Running Tests"

    cd "$PROJECT_ROOT"

    print_warning "Running tests in container..."
    docker-compose exec reflex-app pytest tests/ -v

    print_success "Tests complete"
}

database_shell() {
    print_header "PostgreSQL Shell"

    cd "$PROJECT_ROOT"

    echo "Connecting to PostgreSQL..."
    docker-compose exec postgres psql -U reflex -d reflex
}

redis_cli() {
    print_header "Redis CLI"

    cd "$PROJECT_ROOT"

    echo "Connecting to Redis..."
    docker-compose exec redis redis-cli
}

cleanup() {
    print_header "Cleanup"

    read -p "This will remove all containers and volumes. Continue? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        return
    fi

    cd "$PROJECT_ROOT"

    print_warning "Stopping and removing containers..."
    docker-compose down -v

    print_warning "Removing Docker images..."
    docker-compose down --rmi local

    print_success "Cleanup complete"
}

# Main loop
main() {
    while true; do
        show_menu
        read -p "Enter choice: " choice

        case $choice in
            1) start_services ;;
            2) stop_services ;;
            3) view_logs ;;
            4) rebuild_containers ;;
            5) run_tests ;;
            6) database_shell ;;
            7) redis_cli ;;
            8) cleanup ;;
            9) exit 0 ;;
            *) echo "Invalid choice" ;;
        esac

        echo ""
        read -p "Press enter to continue..."
        clear
    done
}

# Run main menu
clear
echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════╗"
echo "║   Reflex Local Development Environment      ║"
echo "╚══════════════════════════════════════════════╝"
echo -e "${NC}"

main
