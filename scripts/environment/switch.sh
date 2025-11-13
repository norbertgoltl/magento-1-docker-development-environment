#!/bin/bash

# Magento Docker Development Environment - Switch Worktree Script
# This script stops the current environment and starts with a new worktree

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

# Function to detect project from path
detect_project() {
    local path="$1"

    # Try exact match first (basename)
    local basename=$(basename "$path")
    if [[ -f "project-configs/${basename}.env" ]]; then
        echo "$basename"
        return 0
    fi

    # Try parent directory
    local parent=$(basename "$(dirname "$path")")
    if [[ -f "project-configs/${parent}.env" ]]; then
        echo "$parent"
        return 0
    fi

    # Try pattern matching
    for config in project-configs/*.env; do
        if [[ -f "$config" ]]; then
            local config_name=$(basename "$config" .env)
            if [[ "$path" == *"$config_name"* ]]; then
                echo "$config_name"
                return 0
            fi
        fi
    done

    return 1
}

# Function to list available projects
list_projects() {
    print_status "Available projects:"
    if [[ -d "project-configs" ]] && [[ $(ls -A project-configs/*.env 2>/dev/null) ]]; then
        for config in project-configs/*.env; do
            if [[ -f "$config" ]]; then
                local project_name=$(basename "$config" .env)
                echo "  - $project_name"
            fi
        done
    else
        print_warning "No project configurations found in project-configs/"
        print_status "Create a project configuration with: ./create-project-config.sh <path>"
    fi
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [WORKTREE_PATH] [OPTIONS]"
    echo ""
    echo "Parameters:"
    echo "  WORKTREE_PATH    Path to the new worktree directory"
    echo ""
    echo "Options:"
    echo "  -h, --help       Show help"
    echo "  -l, --list       List available worktrees"
    echo "  -p, --projects   List available projects"
    echo ""
    echo "Examples:"
    echo "  $0                    # Switch to default src directory"
    echo "  $0 trees/feature-xyz  # Switch to specific worktree"
    echo "  $0 /path/to/project   # Switch to any project directory"
    echo "  $0 -l                 # List available worktrees"
    echo "  $0 -p                 # List available projects"
}

# Function to list available worktrees
list_worktrees() {
    print_status "Available source directories:"

    # Check if we're in a git repository
    if git rev-parse --git-dir >/dev/null 2>&1; then
        echo ""
        print_status "Git worktrees:"
        git worktree list 2>/dev/null | sed 's/^/  /' || print_warning "No git worktree information available"
    fi

    echo ""
    print_status "Local directories:"

    # List common source directories
    for dir in "src" "trees" "magento" "magento-src"; do
        if [[ -d "$dir" ]]; then
            echo "  - $dir"
            if [[ "$dir" == "trees" ]]; then
                # List subdirectories in trees folder
                find "$dir" -maxdepth 1 -type d | sed 's/^/    /'
            fi
        fi
    done

    echo ""
    print_status "Current symlink (if exists):"
    if [[ -L "src" ]]; then
        echo "  - src -> $(readlink src)"
    elif [[ -d "src" ]]; then
        echo "  - src (direct directory)"
    else
        echo "  - src does not exist"
    fi
}

# Parse command line arguments
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_usage
    exit 0
fi

if [[ "$1" == "-l" || "$1" == "--list" ]]; then
    list_worktrees
    exit 0
fi

if [[ "$1" == "-p" || "$1" == "--projects" ]]; then
    list_projects
    exit 0
fi

# Get the new source path
NEW_SOURCE_PATH="$1"

if [[ -z "$NEW_SOURCE_PATH" ]]; then
    NEW_SOURCE_PATH="./src"
    print_status "No worktree specified, switching to default 'src' directory"
else
    print_status "Switching to directory: $NEW_SOURCE_PATH"
fi

# Validate if the new path exists
if [[ ! -d "$NEW_SOURCE_PATH" ]]; then
    print_error "The specified worktree directory does not exist: $NEW_SOURCE_PATH"
    print_status "Use '$0 -l' to list available directories"
    exit 1
fi

# Detect project from path
PROJECT_NAME=$(detect_project "$NEW_SOURCE_PATH")

if [[ -z "$PROJECT_NAME" ]]; then
    print_error "Cannot identify project from path: $NEW_SOURCE_PATH"
    echo ""
    list_projects
    echo ""
    print_status "Create a project configuration with:"
    echo "  ./create-project-config.sh '$NEW_SOURCE_PATH'"
    exit 1
fi

PROJECT_ENV="project-configs/${PROJECT_NAME}.env"
print_status "Detected project: $PROJECT_NAME"

# Check if project config exists
if [[ ! -f "$PROJECT_ENV" ]]; then
    print_error "Project configuration not found: $PROJECT_ENV"
    print_status "Create one with:"
    echo "  ./create-project-config.sh '$NEW_SOURCE_PATH'"
    exit 1
fi

# Load project configuration and update SOURCE_PATH
cp "$PROJECT_ENV" .env
sed -i.bak "s|SOURCE_PATH=.*|SOURCE_PATH=$NEW_SOURCE_PATH|" .env
rm -f .env.bak

print_success "Loaded project configuration: $PROJECT_ENV"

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

# Check if containers are currently running
if docker compose ps --services --filter "status=running" | grep -q .; then
    print_status "Stopping currently running containers..."

    if ! docker compose --profile full down; then
        print_error "Error occurred while stopping containers!"
        exit 1
    fi

    print_success "Containers stopped successfully"
else
    print_status "No containers running, starting directly..."
fi

# Get current source path if possible
CURRENT_SOURCE_PATH=""
if [[ -f ".env" ]]; then
    CURRENT_SOURCE_PATH=$(grep "^SOURCE_PATH=" .env 2>/dev/null | cut -d'=' -f2)
fi

echo ""
print_status "Switch details:"
if [[ -n "$CURRENT_SOURCE_PATH" ]]; then
    echo "  - Original source: $CURRENT_SOURCE_PATH"
fi
echo "  - New source: $(realpath "$NEW_SOURCE_PATH")"

# Export the new source path as environment variable
export SOURCE_PATH="$NEW_SOURCE_PATH"

echo ""
print_status "Starting new Docker environment..."

# Start the Docker containers with the new source path
if docker compose --profile full up -d; then
    print_success "Docker environment restarted successfully with new source!"

    # Show container status
    echo ""
    print_status "Container status:"
    docker compose ps

    # Show useful URLs
    echo ""
    print_status "Available URLs:"
    echo "  - Magento: http://localhost"
    echo "  - MySQL: localhost:3306"

    # Save the current source path to .env file for future reference
    echo "SOURCE_PATH=$NEW_SOURCE_PATH" > .env
    echo ""
    print_status "SOURCE_PATH saved to .env file"

else
    print_error "Error occurred while starting Docker environment!"
    exit 1
fi

echo ""
print_status "Switch completed successfully!"
print_status "You are now working from $(realpath "$NEW_SOURCE_PATH") directory."