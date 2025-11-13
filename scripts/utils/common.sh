#!/bin/bash

# Common utility functions for Magento Docker development environment
# This file contains shared functions used across multiple scripts

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print functions with colors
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

# Check if Docker is running
check_docker() {
    if ! docker info >/dev/null 2>&1; then
        print_error "Docker is not running! Please start Docker."
        exit 1
    fi
}

# Check if docker-compose.yml exists
check_docker_compose() {
    if [[ ! -f "docker-compose.yml" ]]; then
        print_error "docker-compose.yml not found in current directory!"
        print_error "Please run this script from the project root."
        exit 1
    fi
}

# Load environment configuration
load_env_config() {
    local script_dir="$1"
    local project_root="$(dirname "$script_dir")/.."

    cd "$project_root"

    if [[ -f ".env" ]]; then
        source .env
        print_status "Loaded configuration from .env"
        return 0
    fi

    return 1
}

# Validate source directory
validate_source_path() {
    local source_path="$1"

    if [[ -z "$source_path" ]]; then
        source_path="./src"
        print_status "No source path specified, using default 'src' directory"
    fi

    if [[ ! -d "$source_path" ]]; then
        print_error "Source directory does not exist: $source_path"
        return 1
    fi

    export SOURCE_PATH="$source_path"
    return 0
}

# Get absolute path
get_absolute_path() {
    local path="$1"
    if [[ -d "$path" ]]; then
        cd "$path"
        pwd
        cd - >/dev/null
    else
        echo "$path"
    fi
}

# Show container status
show_container_status() {
    print_status "Container status:"
    docker compose ps
}

# Show useful URLs
show_urls() {
    echo ""
    print_status "Available URLs:"
    echo "  - Magento: http://localhost"
    echo "  - MySQL: localhost:3306"
}

# Show useful commands
show_useful_commands() {
    echo ""
    print_status "Useful commands:"
    echo "  - View logs: docker compose logs -f"
    echo "  - Stop environment: ./stop-dev.sh"
    echo "  - Switch project: ./switch-dev.sh [PATH]"
}

# Check if MySQL container is healthy
wait_for_mysql() {
    local max_attempts=30
    local attempt=1

    print_status "Waiting for MySQL to be ready..."

    while [[ $attempt -le $max_attempts ]]; do
        if docker compose exec -T mysql mysqladmin ping -h localhost --silent; then
            print_success "MySQL is ready!"
            return 0
        fi

        print_status "Attempt $attempt/$max_attempts: MySQL not ready yet..."
        sleep 2
        ((attempt++))
    done

    print_error "MySQL failed to start within expected time"
    return 1
}

# Create directory if it doesn't exist
ensure_directory() {
    local dir="$1"

    if [[ ! -d "$dir" ]]; then
        mkdir -p "$dir"
        print_status "Created directory: $dir"
    fi
}

# Backup file with timestamp
backup_file() {
    local file="$1"
    local backup_dir="${2:-./backups}"

    if [[ ! -f "$file" ]]; then
        print_error "File does not exist: $file"
        return 1
    fi

    ensure_directory "$backup_dir"

    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local filename=$(basename "$file")
    local backup_file="$backup_dir/${filename}_${timestamp}"

    cp "$file" "$backup_file"
    print_success "Backup created: $backup_file"

    echo "$backup_file"
}

# Show script usage
show_usage() {
    local script_name="$1"
    local description="$2"
    local usage_args="$3"

    echo "Usage: $script_name $usage_args"
    echo ""
    echo "$description"
    echo ""
    echo "Examples:"
    case "$script_name" in
        *start*)
            echo "  $script_name                    # Use default src directory"
            echo "  $script_name trees/feature-xyz  # Use specific worktree directory"
            echo "  $script_name ../magento-src     # Use external source directory"
            ;;
        *switch*)
            echo "  $script_name -p                 # List available projects"
            echo "  $script_name /path/to/project   # Switch to specific project"
            ;;
        *backup*)
            echo "  $script_name                    # Backup with timestamp"
            echo "  $script_name custom_name        # Backup with custom name"
            ;;
        *)
            echo "  $script_name --help             # Show this help message"
            ;;
    esac
}