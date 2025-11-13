#!/bin/bash

# Magento Docker Development Environment - Stop Script
# This script stops the Docker environment

# Default colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -v, --volumes    Remove volumes as well"
    echo "  -h, --help       Show help"
    echo ""
    echo "Examples:"
    echo "  $0               # Stop containers"
    echo "  $0 -v            # Stop containers and remove volumes"
}

# Parse command line arguments
REMOVE_VOLUMES=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--volumes)
            REMOVE_VOLUMES=true
            shift
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Check if docker-compose.yml exists
if [[ ! -f "docker-compose.yml" ]]; then
    print_error "docker-compose.yml not found in current directory!"
    print_error "Please run this script from the project root."
    exit 1
fi

# Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    print_error "Docker is not running!"
    exit 1
fi

# Check if containers are running
if ! docker compose ps --services --filter "status=running" | grep -q .; then
    print_warning "No running containers."
    exit 0
fi

print_status "Stopping Docker environment..."

# Show what will be done
if [[ "$REMOVE_VOLUMES" == "true" ]]; then
    print_warning "WARNING: Volumes will also be removed!"
    print_status "This will delete all database data!"
    read -p "Are you sure you want to continue? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_status "Operation cancelled."
        exit 0
    fi

    # Stop and remove containers and volumes
    if docker compose --profile full down -v; then
        print_success "Docker environment and volumes stopped/removed successfully!"
    else
        print_error "Error occurred while stopping!"
        exit 1
    fi
else
    # Stop containers but keep volumes
    if docker compose --profile full down; then
        print_success "Docker environment stopped successfully!"
        print_status "Volumes are preserved, data is safe."
    else
        print_error "Error occurred while stopping!"
        exit 1
    fi
fi

# Show container status
echo ""
print_status "Container status after stopping:"
docker compose ps

echo ""
print_status "To restart: ./start-dev.sh [PATH]"