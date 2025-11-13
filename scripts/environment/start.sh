#!/bin/bash

# Magento Docker Development Environment - Start Script
# This script starts the Docker environment with optional worktree support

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
    echo "Usage: $0 [SOURCE_PATH]"
    echo ""
    echo "Options:"
    echo "  SOURCE_PATH    Path to the source directory (optional)"
    echo ""
    echo "Examples:"
    echo "  $0                    # Use default src directory"
    echo "  $0 trees/feature-xyz  # Use specific worktree directory"
    echo "  $0 ../magento-src     # Use external source directory"
}

# Check if help is requested
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_usage
    exit 0
fi

# Check if .env exists for configuration
if [[ -f ".env" ]]; then
    # Load configuration from .env
    source .env
    print_status "Loaded configuration from .env"

    # Override with command line argument if provided
    if [[ -n "$1" ]]; then
        if [[ ! -d "$1" ]]; then
            print_error "The specified source directory does not exist: $1"
            print_status "Current SOURCE_PATH from .env: $SOURCE_PATH"
            exit 1
        fi
        SOURCE_PATH="$1"
        print_status "Using specified source directory (overrides .env): $SOURCE_PATH"
    else
        if [[ -z "$SOURCE_PATH" ]]; then
            print_error "SOURCE_PATH not set in .env file"
            exit 1
        fi
        if [[ ! -d "$SOURCE_PATH" ]]; then
            print_error "Source directory from .env does not exist: $SOURCE_PATH"
            print_status "Use '$0 <path>' to specify a different directory"
            exit 1
        fi
        print_status "Using source directory from .env: $SOURCE_PATH"
    fi
else
    # No .env file, use command line argument or default
    SOURCE_PATH="$1"

    if [[ -z "$SOURCE_PATH" ]]; then
        SOURCE_PATH="./src"
        print_status "No .env file found, using default 'src' directory"
    else
        print_status "No .env file found, using specified source directory: $SOURCE_PATH"
    fi

    # Validate directory exists
    if [[ ! -d "$SOURCE_PATH" ]]; then
        print_error "The specified source directory does not exist: $SOURCE_PATH"
        print_status "Available directories:"
        find . -maxdepth 3 -type d -name "*magento*" -o -name "src" -o -name "trees" | sed 's/^/  /'
        echo ""
        print_status "To set up project configuration:"
        echo "  ./create-project-config.sh '$SOURCE_PATH'"
        echo "  ./switch-dev.sh '$SOURCE_PATH'"
        exit 1
    fi
fi

# Check if docker-compose.yml exists
if [[ ! -f "docker-compose.yml" ]]; then
    print_error "docker-compose.yml not found in current directory!"
    print_error "Please run this script from the project root."
    exit 1
fi

# Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    print_error "Docker is not running! Please start Docker."
    exit 1
fi

# Export the source path as environment variable
export SOURCE_PATH

print_status "Starting Docker environment..."
print_status "Source directory: $(realpath "$SOURCE_PATH")"
print_status "Profile: full"

# Start the Docker containers
if docker compose --profile full up -d; then
    print_success "Docker environment started successfully!"

    # Show container status
    print_status "Container status:"
    docker compose ps

    # Show useful URLs
    echo ""
    print_status "Available URLs:"
    echo "  - Magento: http://localhost"
    echo "  - MySQL: localhost:3306"

    # Show additional info
    echo ""
    print_status "Useful commands:"
    echo "  - View logs: docker compose logs -f"
    echo "  - Stop environment: ./stop-dev.sh"
    echo "  - Switch worktree: ./switch-dev.sh [PATH]"

else
    print_error "Error occurred while starting Docker environment!"
    exit 1
fi