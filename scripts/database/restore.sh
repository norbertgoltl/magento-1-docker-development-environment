#!/bin/bash

# Magento Docker Development Environment - Database Restore Script
# This script restores a database backup to the current project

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
    echo "Usage: $0 <backup_source> [OPTIONS]"
    echo ""
    echo "Parameters:"
    echo "  backup_source    Path to backup file or directory"
    echo ""
    echo "Options:"
    echo "  -d, --drop       Drop existing database before restore"
    echo "  -m, --media      Restore media files (if available)"
    echo "  -v, --verbose    Show verbose output"
    echo "  -h, --help       Show help"
    echo ""
    echo "Examples:"
    echo "  $0 backups/project_name/20241103_143000"
    echo "  $0 backups/project_name/20241103_143000.tar.gz"
    echo "  $0 backups/project_name/latest"
    echo "  $0 ../external_backup.sql --drop --verbose"
}

# Default values
DROP_DATABASE=false
RESTORE_MEDIA=false
VERBOSE=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -d|--drop)
            DROP_DATABASE=true
            shift
            ;;
        -m|--media)
            RESTORE_MEDIA=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        -*)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
        *)
            if [[ -z "$BACKUP_SOURCE" ]]; then
                BACKUP_SOURCE="$1"
            else
                print_error "Multiple backup sources specified"
                exit 1
            fi
            shift
            ;;
    esac
done

# Check if backup source is specified
if [[ -z "$BACKUP_SOURCE" ]]; then
    print_error "Backup source is required"
    show_usage
    exit 1
fi

# Check if docker-compose.yml exists
if [[ ! -f "docker-compose.yml" ]]; then
    print_error "docker-compose.yml not found in current directory!"
    print_error "Please run this script from the project root."
    exit 1
fi

# Check if .env exists and load it
if [[ -f ".env" ]]; then
    source .env
    print_status "Loaded configuration from .env"
else
    print_error "No .env file found. Please run switch-dev.sh to set up a project."
    exit 1
fi

# Check if required variables are set
if [[ -z "$PROJECT_NAME" ]]; then
    print_error "PROJECT_NAME not set in .env file"
    exit 1
fi

if [[ -z "$MYSQL_DATABASE" ]]; then
    print_error "MYSQL_DATABASE not set in .env file"
    exit 1
fi

if [[ -z "$MYSQL_USER" ]]; then
    MYSQL_USER="magento"
    print_warning "MYSQL_USER not set, using default: magento"
fi

if [[ -z "$MYSQL_PASSWORD" ]]; then
    MYSQL_PASSWORD="magento"
    print_warning "MYSQL_PASSWORD not set, using default: magento"
fi

if [[ -z "$SOURCE_PATH" ]]; then
    print_error "SOURCE_PATH not set in .env file"
    exit 1
fi

# Resolve backup source (handle symlinks)
BACKUP_SOURCE=$(realpath "$BACKUP_SOURCE")

# Check if backup source exists
if [[ ! -e "$BACKUP_SOURCE" ]]; then
    print_error "Backup source does not exist: $BACKUP_SOURCE"
    exit 1
fi

# Check if MySQL container is running
if ! docker compose ps --services --filter "status=running" | grep -q "mysql"; then
    print_error "MySQL container is not running!"
    print_status "Please start the environment first:"
    echo "  ./start-dev.sh"
    echo "  ./switch-dev.sh <project_path>"
    exit 1
fi

# Determine backup type and extract if needed
TEMP_EXTRACT_DIR=""
RESTORE_DIR=""

if [[ -f "$BACKUP_SOURCE" ]]; then
    # It's a file, check if it's compressed
    if [[ "$BACKUP_SOURCE" == *.tar.gz ]] || [[ "$BACKUP_SOURCE" == *.tgz ]]; then
        print_status "Extracting compressed backup..."

        TEMP_EXTRACT_DIR=$(mktemp -d)
        if tar -xzf "$BACKUP_SOURCE" -C "$TEMP_EXTRACT_DIR" 2>/dev/null; then
            # Find the extracted directory
            RESTORE_DIR=$(find "$TEMP_EXTRACT_DIR" -maxdepth 1 -type d | head -2 | tail -1)
            if [[ "$VERBOSE" == "true" ]]; then
                echo "Extracted to: $RESTORE_DIR"
            fi
        else
            print_error "Failed to extract backup file"
            rm -rf "$TEMP_EXTRACT_DIR"
            exit 1
        fi
    else
        # It's a direct SQL file
        RESTORE_DIR=$(dirname "$BACKUP_SOURCE")
    fi
elif [[ -d "$BACKUP_SOURCE" ]]; then
    # It's a directory
    RESTORE_DIR="$BACKUP_SOURCE"
else
    print_error "Invalid backup source type"
    exit 1
fi

# Check for database backup file
DB_FILE=""
if [[ -f "$RESTORE_DIR/database.sql" ]]; then
    DB_FILE="$RESTORE_DIR/database.sql"
elif [[ -f "$RESTORE_DIR" ]]; then
    # Check if RESTORE_DIR itself is a SQL file
    if [[ "$RESTORE_DIR" == *.sql ]]; then
        DB_FILE="$RESTORE_DIR"
    fi
fi

if [[ -z "$DB_FILE" ]]; then
    print_error "Database backup file not found in backup source"
    print_status "Looking for: database.sql"
    if [[ -d "$RESTORE_DIR" ]]; then
        print_status "Contents of backup directory:"
        ls -la "$RESTORE_DIR" 2>/dev/null | head -10
    fi
    rm -rf "$TEMP_EXTRACT_DIR"
    exit 1
fi

# Check for media backup
MEDIA_DIR=""
if [[ "$RESTORE_MEDIA" == "true" ]]; then
    if [[ -d "$RESTORE_DIR/media" ]]; then
        MEDIA_DIR="$RESTORE_DIR/media"
        if [[ "$VERBOSE" == "true" ]]; then
            echo "Found media backup: $MEDIA_DIR"
        fi
    else
        print_warning "Media backup not found in backup source"
        RESTORE_MEDIA=false
    fi
fi

# Show restore details
print_status "Database Restore Details:"
echo "  - Project: $PROJECT_NAME"
echo "  - Database: $MYSQL_DATABASE"
echo "  - User: $MYSQL_USER"
echo "  - Backup source: $BACKUP_SOURCE"
echo "  - Database file: $DB_FILE"
echo "  - Restore media: $RESTORE_MEDIA"
echo "  - Drop database: $DROP_DATABASE"
echo ""

# Confirm restore
print_warning "This will replace the current database '$MYSQL_DATABASE'!"
read -p "Are you sure you want to continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_status "Restore cancelled."
    rm -rf "$TEMP_EXTRACT_DIR"
    exit 0
fi

print_status "Starting database restore..."

# Drop database if requested
if [[ "$DROP_DATABASE" == "true" ]]; then
    print_status "Dropping existing database..."
    if docker compose exec -T mysql mysql -u root -p"${MYSQL_ROOT_PASSWORD:-magento}" -e "DROP DATABASE IF EXISTS \`$MYSQL_DATABASE\`;"; then
        print_status "Database dropped successfully"
    else
        print_error "Failed to drop database"
        rm -rf "$TEMP_EXTRACT_DIR"
        exit 1
    fi

    print_status "Creating fresh database..."
    if docker compose exec -T mysql mysql -u root -p"${MYSQL_ROOT_PASSWORD:-magento}" -e "CREATE DATABASE \`$MYSQL_DATABASE\`;"; then
        print_status "Database created successfully"
    else
        print_error "Failed to create database"
        rm -rf "$TEMP_EXTRACT_DIR"
        exit 1
    fi

    print_status "Granting privileges..."
    if docker compose exec -T mysql mysql -u root -p"${MYSQL_ROOT_PASSWORD:-magento}" -e "GRANT ALL PRIVILEGES ON \`$MYSQL_DATABASE\`.* TO '$MYSQL_USER'@'%';"; then
        print_status "Privileges granted successfully"
    else
        print_error "Failed to grant privileges"
        rm -rf "$TEMP_EXTRACT_DIR"
        exit 1
    fi
fi

# Restore database
print_status "Restoring database from backup..."

if [[ "$VERBOSE" == "true" ]]; then
    echo "Restore command:"
    echo "docker compose exec -T mysql mysql -u $MYSQL_USER -p$MYSQL_PASSWORD $MYSQL_DATABASE < $DB_FILE"
    echo ""
fi

DB_RESTORE_SUCCESS=false
if docker compose exec -T mysql mysql -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" < "$DB_FILE"; then
    DB_RESTORE_SUCCESS=true
    print_success "Database restore completed successfully!"
else
    print_error "Database restore failed!"
fi

# Check result
if [[ "$DB_RESTORE_SUCCESS" == "true" ]]; then
    # Show table count
    print_status "Checking restored tables..."
    TABLE_COUNT=$(docker compose exec -T mysql mysql -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = '$MYSQL_DATABASE';" 2>/dev/null | tail -n 1)

    if [[ -n "$TABLE_COUNT" ]] && [[ "$TABLE_COUNT" =~ ^[0-9]+$ ]]; then
        echo "  - Restored tables: $TABLE_COUNT"
    fi

    # Show database size
    DB_SIZE=$(docker compose exec -T mysql mysql -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" -e "SELECT ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'DB Size in MB' FROM information_schema.tables WHERE table_schema = '$MYSQL_DATABASE';" 2>/dev/null | tail -n 1)

    if [[ -n "$DB_SIZE" ]] && [[ "$DB_SIZE" =~ ^[0-9]+\.?[0-9]*$ ]]; then
        echo "  - Database size: ${DB_SIZE} MB"
    fi
fi

# Restore media if requested
if [[ "$RESTORE_MEDIA" == "true" ]] && [[ -n "$MEDIA_DIR" ]]; then
    print_status "Restoring media files..."

    MEDIA_SUCCESS=true
    if [[ -d "$SOURCE_PATH/media" ]]; then
        # Backup existing media first
        MEDIA_BACKUP_DIR="$SOURCE_PATH/media_backup_$(date +%Y%m%d_%H%M%S)"
        if [[ "$VERBOSE" == "true" ]]; then
            echo "Backing up existing media to: $MEDIA_BACKUP_DIR"
        fi
        mv "$SOURCE_PATH/media" "$MEDIA_BACKUP_DIR" 2>/dev/null
    fi

    # Copy media files
    if cp -r "$MEDIA_DIR" "$SOURCE_PATH/" 2>/dev/null; then
        print_success "Media files restored successfully"

        # Set permissions
        if [[ -d "$SOURCE_PATH/media" ]]; then
            chmod -R 777 "$SOURCE_PATH/media" 2>/dev/null
            if [[ "$VERBOSE" == "true" ]]; then
                echo "Set permissions on media directory"
            fi
        fi
    else
        print_error "Failed to restore media files"
        MEDIA_SUCCESS=false
    fi
fi

# Cleanup
if [[ -n "$TEMP_EXTRACT_DIR" ]]; then
    rm -rf "$TEMP_EXTRACT_DIR"
fi

# Final result
echo ""
if [[ "$DB_RESTORE_SUCCESS" == "true" ]]; then
    print_success "Restore completed successfully!"
    echo ""
    print_status "Database connection details:"
    echo "  - Host: localhost"
    echo "  - Port: 3306"
    echo "  - Database: $MYSQL_DATABASE"
    echo "  - Username: $MYSQL_USER"
    echo "  - Password: $MYSQL_PASSWORD"

    if [[ "$RESTORE_MEDIA" == "true" ]]; then
        echo ""
        echo "  - Media files: $SOURCE_PATH/media"
    fi

else
    print_error "Restore failed!"
    print_status "Please check:"
    echo "  - Backup file is valid"
    echo "  - MySQL container is running properly"
    echo "  - Database credentials are correct"
    exit 1
fi