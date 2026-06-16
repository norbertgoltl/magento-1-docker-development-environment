# Scripts Directory

This directory contains all scripts for the Magento 1 Docker development environment, organized by category.

## Categories

### Environment (`scripts/environment/`)
Environment management scripts for Docker container operations.

- **`start.sh`** - Start Docker environment
- **`stop.sh`** - Stop Docker environment
- **`switch.sh`** - Switch between projects during sessions

### Project (`scripts/project/`)
Project-specific management.

- **`create-config.sh`** - Create new project configuration

### Database (`scripts/database/`)
Database management and backup.

- **`backup.sh`** - Create database backup
- **`import.sh`** - Import database from SQL file
- **`restore.sh`** - Restore database from backup file

### Install (`scripts/install/`)
Installation and initialization scripts.

- **`create-admin-user.sql`** - Create admin user in Magento

### Utils (`scripts/utils/`)
Common utility functions and tools.

- **`common.sh`** - Shared functions for other scripts

### Maintenance (`scripts/maintenance/`)
Maintenance scripts (for future extensions).

## Usage

### Wrapper Scripts (Root Level)
Existing commands still work from the root directory:

```bash
./start-dev.sh           # Calls: scripts/environment/start.sh
./stop-dev.sh            # Calls: scripts/environment/stop.sh
./switch-dev.sh          # Calls: scripts/environment/switch.sh
./backup-db.sh           # Calls: scripts/database/backup.sh
./import-db.sh           # Calls: scripts/database/import.sh
./restore-db.sh          # Calls: scripts/database/restore.sh
./create-project-config.sh # Calls: scripts/project/create-config.sh
```

### Direct Calls
Scripts can also be called directly:

```bash
./scripts/environment/start.sh
./scripts/database/backup.sh
./scripts/project/create-config.sh
```

## Common Functions

The `scripts/utils/common.sh` file contains commonly used functions:

- **Colored output**: `print_status()`, `print_success()`, `print_warning()`, `print_error()`
- **Docker checks**: `check_docker()`, `check_docker_compose()`
- **Configuration loading**: `load_env_config()`, `validate_source_path()`
- **Utility functions**: `show_container_status()`, `show_urls()`, `backup_file()`

### Using Common Functions

```bash
#!/bin/bash
# At the beginning of your custom script
source "$(dirname "$0")/../utils/common.sh"

print_status "This is an information message"
print_success "The operation was successful"
print_warning "Warning message"
print_error "An error occurred"

check_docker
show_container_status
```

## Development Guidelines

1. **New scripts** should be placed in appropriate categories
2. **Common functions** should be used from `common.sh`
3. **Error handling** with colored output
4. **Documentation** should be updated for new scripts
5. **Wrapper script** should be created at root level if needed

## Script Categories Explained

### Environment Scripts
These scripts manage the Docker environment lifecycle:
- **Start**: Initialize containers, check dependencies, show status
- **Stop**: Gracefully shutdown containers
- **Switch**: Change project context without restarting everything

### Project Scripts
Project configuration and management:
- **Create config**: Set up new project configurations

### Database Scripts
Database operations:
- **Backup**: Create timestamped database backups
- **Import**: Import SQL files into database
- **Restore**: Restore from backup archives

### Install Scripts
One-time setup and initialization:
- **Admin user**: Create Magento admin user accounts

```bash
docker compose exec -T mysql mysql -u magento -pmagento magento < scripts/install/create-admin-user.sql
```

Default credentials: `admin` / `password1234`

### Utility Scripts
Shared functionality:
- **Common functions**: Centralized utility functions

### Maintenance Scripts
Future maintenance and cleanup operations.

## Best Practices

1. **Use common functions** for consistent output and error handling
2. **Check dependencies** before executing operations
3. **Provide clear feedback** to users about operations
4. **Handle errors gracefully** with informative messages
5. **Document new scripts** with usage examples
6. **Test scripts** thoroughly before deployment

## File Naming Conventions

- Use lowercase with hyphens: `backup-database.sh`
- Keep names descriptive but concise
- Use action-object pattern: `create-config.sh`, `backup-db.sh`
- Group related scripts in appropriate directories

## Error Handling

All scripts should:
- Use `set -e` to exit on errors
- Check for required dependencies
- Provide clear error messages
- Use colored output for different message types
- Validate input parameters

## Security Considerations

- Validate all input parameters
- Use absolute paths where possible
- Check file permissions
- Handle sensitive data appropriately
- Avoid hardcoding credentials