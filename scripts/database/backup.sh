#!/bin/bash

# Magento Docker Development Environment - Database Backup Script
# This script creates a backup of the current project's database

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
    echo "  -o, --output DIR      Output directory (default: backups)"
    echo "  -c, --compress       Compress the backup with gzip"
    echo "  -m, --media          Include media files backup"
    echo "  -v, --verbose        Show verbose output"
    echo "  -h, --help           Show help"
    echo ""
    echo "Examples:"
    echo "  $0                                    # Database backup only"
    echo "  $0 --compress                          # Compressed database backup"
    echo "  $0 --media --compress                # Database + media, compressed"
    echo "  $0 --output /custom/backup/path      # Custom output directory"
}

# Default values
OUTPUT_DIR="backups"
COMPRESS_BACKUP=false
INCLUDE_MEDIA=false
VERBOSE=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -o|--output)
            OUTPUT_DIR="$2"
            shift 2
            ;;
        -c|--compress)
            COMPRESS_BACKUP=true
            shift
            ;;
        -m|--media)
            INCLUDE_MEDIA=true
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
            print_error "Unknown parameter: $1"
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

# Check if source directory exists
if [[ ! -d "$SOURCE_PATH" ]]; then
    print_error "Source directory does not exist: $SOURCE_PATH"
    exit 1
fi

# Create output directory
PROJECT_BACKUP_DIR="$OUTPUT_DIR/$PROJECT_NAME"
mkdir -p "$PROJECT_BACKUP_DIR"

# Generate timestamp
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="$PROJECT_BACKUP_DIR/$TIMESTAMP"
mkdir -p "$BACKUP_DIR"

# Check if MySQL container is running
if ! docker compose ps --services --filter "status=running" | grep -q "mysql"; then
    print_error "MySQL container is not running!"
    print_status "Please start the environment first:"
    echo "  ./start-dev.sh"
    echo "  ./switch-dev.sh <project_path>"
    exit 1
fi

# Show backup details
print_status "Database Backup Details:"
echo "  - Project: $PROJECT_NAME"
echo "  - Database: $MYSQL_DATABASE"
echo "  - User: $MYSQL_USER"
echo "  - Output directory: $BACKUP_DIR"
echo "  - Compress: $COMPRESS_BACKUP"
echo "  - Include media: $INCLUDE_MEDIA"
echo ""

# Create backup info file
cat > "$BACKUP_DIR/backup-info.txt" << EOF
=== Magento 1 Database Backup ===
Project: $PROJECT_NAME
Database: $MYSQL_DATABASE
User: $MYSQL_USER
Date: $(date)
Source Path: $SOURCE_PATH
Docker Compose Project: $COMPOSE_PROJECT_NAME
MySQL Container: $(docker compose ps --services --format "table" | grep mysql | awk '{print $1}')
========================================
EOF

print_status "Starting database backup..."

# Database backup
DB_FILE="$BACKUP_DIR/database.sql"
if [[ "$VERBOSE" == "true" ]]; then
    echo "Dumping database to: $DB_FILE"
fi

if docker compose exec -T mysql mysqldump -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" --single-transaction --routines --triggers --databases "$MYSQL_DATABASE" > "$DB_FILE"; then
    DB_SUCCESS=true
    print_success "Database backup completed successfully"
else
    DB_SUCCESS=false
    print_error "Database backup failed!"
fi

# Check database backup
if [[ "$DB_SUCCESS" == "true" ]]; then
    DB_SIZE=$(du -h "$DB_FILE" | cut -f1)
    echo "  - Database backup size: $DB_SIZE"

    # Count tables
    TABLE_COUNT=$(docker compose exec -T mysql mysql -u "$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = '$MYSQL_DATABASE';" 2>/dev/null | tail -n 1)
    if [[ -n "$TABLE_COUNT" ]] && [[ "$TABLE_COUNT" =~ ^[0-9]+$ ]]; then
        echo "  - Tables backed up: $TABLE_COUNT"
    fi
fi

# Media backup
if [[ "$INCLUDE_MEDIA" == "true" ]]; then
    print_status "Starting media backup..."

    MEDIA_DIR="$BACKUP_DIR/media"
    mkdir -p "$MEDIA_DIR"

    # Common Magento media directories
    MEDIA_DIRS=("media" "media/catalog" "media/wysiwyg" "media/css" "media/js")

    MEDIA_SUCCESS=true
    TOTAL_MEDIA_SIZE=0

    for dir in "${MEDIA_DIRS[@]}"; do
        if [[ -d "$SOURCE_PATH/$dir" ]]; then
            if [[ "$VERBOSE" == "true" ]]; then
                echo "Backing up: $dir"
            fi

            # Copy media directory
            if cp -r "$SOURCE_PATH/$dir" "$MEDIA_DIR/" 2>/dev/null; then
                DIR_SIZE=$(du -sb "$MEDIA_DIR/$(basename "$dir")" 2>/dev/null | cut -f1)
                if [[ -n "$DIR_SIZE" ]]; then
                    TOTAL_MEDIA_SIZE=$((TOTAL_MEDIA_SIZE + DIR_SIZE))
                fi
            else
                MEDIA_SUCCESS=false
                print_warning "Failed to backup: $dir"
            fi
        fi
    done

    if [[ "$MEDIA_SUCCESS" == "true" ]]; then
        print_success "Media backup completed successfully"
        MEDIA_SIZE=$(du -sh "$MEDIA_DIR" 2>/dev/null | cut -f1)
        echo "  - Media backup size: $MEDIA_SIZE"
    else
        print_warning "Media backup had some issues"
    fi
fi

# Compress backup if requested
if [[ "$COMPRESS_BACKUP" == "true" ]]; then
    print_status "Compressing backup..."

    COMPRESSED_FILE="$PROJECT_BACKUP_DIR/${TIMESTAMP}.tar.gz"

    if tar -czf "$COMPRESSED_FILE" -C "$PROJECT_BACKUP_DIR" "$TIMESTAMP" 2>/dev/null; then
        COMPRESS_SUCCESS=true
        print_success "Backup compressed successfully"

        # Show compressed size
        COMPRESSED_SIZE=$(du -h "$COMPRESSED_FILE" | cut -f1)
        echo "  - Compressed backup size: $COMPRESSED_SIZE"

        # Remove uncompressed directory
        rm -rf "$BACKUP_DIR"

        FINAL_FILE="$COMPRESSED_FILE"
    else
        COMPRESS_SUCCESS=false
        print_error "Compression failed!"
        FINAL_FILE="$BACKUP_DIR"
    fi
else
    FINAL_FILE="$BACKUP_DIR"
fi

# Update latest symlink
if [[ -f "$FINAL_FILE" ]] || [[ -d "$FINAL_FILE" ]]; then
    ln -sfn "$(basename "$FINAL_FILE")" "$PROJECT_BACKUP_DIR/latest"
    print_status "Updated latest symlink"
fi

# Final summary
echo ""
if [[ "$DB_SUCCESS" == "true" ]]; then
    print_success "Backup completed successfully!"
    echo ""
    print_status "Backup location:"
    echo "  - Final backup: $FINAL_FILE"
    echo "  - Latest symlink: $PROJECT_BACKUP_DIR/latest"

    # Show restore command
    echo ""
    print_status "To restore this backup:"
    if [[ "$COMPRESS_BACKUP" == "true" ]]; then
        echo "  ./restore-db.sh $COMPRESSED_FILE"
    else
        echo "  ./restore-db.sh $BACKUP_DIR"
    fi

else
    print_error "Backup failed!"
    exit 1
fi