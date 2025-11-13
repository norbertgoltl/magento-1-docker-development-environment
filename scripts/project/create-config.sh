#!/bin/bash

# Magento Docker Development Environment - Create Project Configuration
# This script creates a project configuration file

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
    echo "Usage: $0 <project_path> [project_name]"
    echo ""
    echo "Parameters:"
    echo "  project_path    Path to the Magento project directory"
    echo "  project_name    Optional: Override auto-detected project name"
    echo ""
    echo "Examples:"
    echo "  $0 /path/to/project_name"
    echo "  $0 /path/to/project_name project-prod"
    echo "  $0 ./current-project"
}

# Check if help is requested
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_usage
    exit 0
fi

# Get project path
PROJECT_PATH="$1"

if [[ -z "$PROJECT_PATH" ]]; then
    print_error "Project path is required"
    show_usage
    exit 1
fi

# Validate project directory
if [[ ! -d "$PROJECT_PATH" ]]; then
    print_error "Project directory does not exist: $PROJECT_PATH"
    exit 1
fi

# Determine project name
PROJECT_NAME="$2"
if [[ -z "$PROJECT_NAME" ]]; then
    PROJECT_NAME=$(basename "$PROJECT_PATH")
fi

# Sanitize project name
PROJECT_NAME=$(echo "$PROJECT_NAME" | sed 's/[^a-zA-Z0-9_-]//g' | tr '[:upper:]' '[:lower:]')

if [[ -z "$PROJECT_NAME" ]]; then
    print_error "Could not determine a valid project name"
    exit 1
fi

CONFIG_FILE="project-configs/${PROJECT_NAME}.env"

# Check if config already exists
if [[ -f "$CONFIG_FILE" ]]; then
    print_warning "Configuration already exists: $CONFIG_FILE"
    read -p "Do you want to overwrite it? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_status "Operation cancelled"
        exit 0
    fi
fi

# Create project-configs directory if it doesn't exist
mkdir -p project-configs

# Create configuration file
cat > "$CONFIG_FILE" << EOF
# Magento 1 Docker Configuration
# Project: $PROJECT_NAME
# Generated: $(date)
# Project Path: $PROJECT_PATH

SOURCE_PATH=$PROJECT_PATH
PROJECT_NAME=$PROJECT_NAME
COMPOSE_PROJECT_NAME=magento-$PROJECT_NAME

# Database Configuration
MYSQL_ROOT_PASSWORD=magento
MYSQL_DATABASE=magento_$PROJECT_NAME
MYSQL_USER=magento_$PROJECT_NAME
MYSQL_PASSWORD=magento

# Optional: Custom ports (uncomment if needed)
# APACHE_PORT=80
# MYSQL_PORT=3306

# Optional: PHP Configuration (uncomment and modify if needed)
# PHP_MEMORY_LIMIT=512M
# PHP_MAX_EXECUTION_TIME=300
# PHP_MAX_INPUT_VARS=10000
EOF

print_success "Project configuration created: $CONFIG_FILE"
echo ""
print_status "Project details:"
echo "  - Name: $PROJECT_NAME"
echo "  - Path: $PROJECT_PATH"
echo "  - Config: $CONFIG_FILE"
echo ""
print_status "You can now:"
echo "  - Switch to this project: ./switch-dev.sh $PROJECT_PATH"
echo "  - Start this project:   ./start-dev.sh"
echo ""
print_status "Container names will be:"
echo "  - magento-$PROJECT_NAME-php-apache-1"
echo "  - magento-$PROJECT_NAME-mysql-1"
echo ""
print_status "Database connection details:"
echo "  - Database: magento_$PROJECT_NAME"
echo "  - Username: magento_$PROJECT_NAME"
echo "  - Password: magento"
echo "  - Host: mysql"