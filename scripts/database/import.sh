#!/bin/bash

# Magento Docker Development Environment - Database Import Script
# This script imports a SQL dump into the current project's database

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
    echo "Usage: $0 <sql_file> [OPTIONS]"
    echo ""
    echo "Parameters:"
    echo "  sql_file         Path to the SQL dump file to import"
    echo ""
    echo "Options:"
    echo "  -h, --help       Show help"
    echo "  -c, --compress   Input file is compressed (gzip)"
    echo "  -d, --drop       Drop existing database before import"
    echo "  -v, --verbose    Show verbose output"
    echo ""
    echo "Examples:"
    echo "  $0 /path/to/dump.sql"
    echo "  $0 backup.sql.gz --compress"
    echo "  $0 dump.sql --drop --verbose"
    echo "  $0 ../dumps/magento_backup.sql.gz --compress --drop"
}

# Default values
COMPRESS_FILE=false
DROP_DATABASE=false
VERBOSE=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_usage
            exit 0
            ;;
        -c|--compress)
            COMPRESS_FILE=true
            shift
            ;;
        -d|--drop)
            DROP_DATABASE=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -*)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
        *)
            if [[ -z "$SQL_FILE" ]]; then
                SQL_FILE="$1"
            else
                print_error "Multiple SQL files specified"
                exit 1
            fi
            shift
            ;;
    esac
done

# Check if SQL file is specified
if [[ -z "$SQL_FILE" ]]; then
    print_error "SQL file is required"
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

if [[ -z "$COMPOSE_PROJECT_NAME" ]]; then
    print_error "COMPOSE_PROJECT_NAME not set in .env file"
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

# Check if SQL file exists
if [[ ! -f "$SQL_FILE" ]]; then
    print_error "SQL file does not exist: $SQL_FILE"
    exit 1
fi

# Get absolute path
SQL_FILE=$(realpath "$SQL_FILE")

# Check if MySQL container is running
if ! docker compose ps --services --filter "status=running" | grep -q "mysql"; then
    print_error "MySQL container is not running!"
    print_status "Please start the environment first:"
    echo "  ./start-dev.sh"
    echo "  ./switch-dev.sh <project_path>"
    exit 1
fi

# Show import details
print_status "Database Import Details:"
echo "  - Project: $PROJECT_NAME"
echo "  - Database: $MYSQL_DATABASE"
echo "  - User: $MYSQL_USER"
echo "  - SQL File: $SQL_FILE"
echo "  - Compressed: $COMPRESS_FILE"
echo "  - Drop database: $DROP_DATABASE"
echo ""

# Confirm import
if [[ "$DROP_DATABASE" == "true" ]]; then
    print_warning "WARNING: This will drop the existing database '$MYSQL_DATABASE'!"
    read -p "Are you sure you want to continue? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_status "Import cancelled."
        exit 0
    fi
fi

print_status "Starting database import..."

# Drop database if requested
if [[ "$DROP_DATABASE" == "true" ]]; then
    print_status "Dropping existing database..."
    if docker compose exec -T mysql mysql -u root -p"${MYSQL_ROOT_PASSWORD:-magento}" -e "DROP DATABASE IF EXISTS \`$MYSQL_DATABASE\`;"; then
        print_status "Database dropped successfully"
    else
        print_error "Failed to drop database"
        exit 1
    fi

    print_status "Creating fresh database..."
    if docker compose exec -T mysql mysql -u root -p"${MYSQL_ROOT_PASSWORD:-magento}" -e "CREATE DATABASE \`$MYSQL_DATABASE\`;"; then
        print_status "Database created successfully"
    else
        print_error "Failed to create database"
        exit 1
    fi

    print_status "Granting privileges..."
    if docker compose exec -T mysql mysql -u root -p"${MYSQL_ROOT_PASSWORD:-magento}" -e "GRANT ALL PRIVILEGES ON \`$MYSQL_DATABASE\`.* TO '$MYSQL_USER'@'%';"; then
        print_status "Privileges granted successfully"
    else
        print_error "Failed to grant privileges"
        exit 1
    fi
fi

# Perform the import
print_status "Importing SQL dump..."

if [[ "$VERBOSE" == "true" ]]; then
    echo "Import command:"
    if [[ "$COMPRESS_FILE" == "true" ]]; then
        echo "gunzip < \"$SQL_FILE\" | docker compose exec -T mysql mysql -u $MYSQL_USER -p$MYSQL_PASSWORD $MYSQL_DATABASE"
    else
        echo "docker compose exec -T mysql mysql -u $MYSQL_USER -p$MYSQL_PASSWORD $MYSQL_DATABASE < \"$SQL_FILE\""
    fi
    echo ""
fi

# Execute import
IMPORT_SUCCESS=false
if [[ "$COMPRESS_FILE" == "true" ]]; then
    if gunzip < "$SQL_FILE" | docker compose exec -T mysql mysql -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE"; then
        IMPORT_SUCCESS=true
    fi
else
    if docker compose exec -T mysql mysql -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" < "$SQL_FILE"; then
        IMPORT_SUCCESS=true
    fi
fi

# Check result
if [[ "$IMPORT_SUCCESS" == "true" ]]; then
    print_success "Database import completed successfully!"

    # Show table count
    print_status "Checking imported tables..."
    TABLE_COUNT=$(docker compose exec -T mysql mysql -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = '$MYSQL_DATABASE';" 2>/dev/null | tail -n 1)

    if [[ -n "$TABLE_COUNT" ]] && [[ "$TABLE_COUNT" =~ ^[0-9]+$ ]]; then
        echo "  - Imported tables: $TABLE_COUNT"
    fi

    # Show database size
    DB_SIZE=$(docker compose exec -T mysql mysql -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" -e "SELECT ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'DB Size in MB' FROM information_schema.tables WHERE table_schema = '$MYSQL_DATABASE';" 2>/dev/null | tail -n 1)

    if [[ -n "$DB_SIZE" ]] && [[ "$DB_SIZE" =~ ^[0-9]+\.?[0-9]*$ ]]; then
        echo "  - Database size: ${DB_SIZE} MB"
    fi

    echo ""
    print_status "Database connection details:"
    echo "  - Host: localhost"
    echo "  - Port: 3306"
    echo "  - Database: $MYSQL_DATABASE"
    echo "  - Username: $MYSQL_USER"
    echo "  - Password: $MYSQL_PASSWORD"

else
    print_error "Database import failed!"
    print_status "Please check:"
    echo "  - SQL file format is valid"
    echo "  - MySQL container is running properly"
    echo "  - Database credentials are correct"
    exit 1
fi