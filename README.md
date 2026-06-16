# Magento 1 Docker Development Environment

A professional Docker-based development environment for Magento 1 projects that enables quick setup, consistent development experience, and project isolation.

## Features

- **Docker-based**: Fully containerized environment with PHP-Apache and MySQL services
- **Magento 1 optimized**: PHP 7.4, mcrypt extension, and custom configurations
- **Multi-project support**: Easy switching between different Magento projects
- **Git worktree compatible**: Supports symbolic links and worktrees
- **Automated scripts**: Database backup, import, and project management
- **Health checks**: Automatic health checks for containers

## Prerequisites

- Docker
- Docker Compose
- Bash (Linux/macOS/WSL)

## Quick Start

### 1. Start Environment

```bash
# With default src directory
./start-dev.sh

# With custom source directory
./start-dev.sh /path/to/your/magento/project
```

### 2. Available URLs

- **Magento**: http://localhost
- **MySQL**: localhost:3306

### 3. Stop Environment

```bash
./stop-dev.sh
```

## Project Management

### Switch Project

```bash
# List available projects
./switch-dev.sh -p

# Switch to another project
./switch-dev.sh /path/to/another/project
```

### Add New Project

```bash
./create-project-config.sh /path/to/new/magento/project
```

## Database Management

### Backup

```bash
./backup-db.sh
```

### Import

```bash
./import-db.sh path/to/backup.sql
```

### Restore

```bash
./restore-db.sh backup_file.tar.gz
```

### Create Admin User

```bash
docker compose exec -T mysql mysql -u magento -pmagento magento < scripts/install/create-admin-user.sql
```

This creates an admin user with the following credentials:
- **Username**: `admin`
- **Password**: `password1234`

> **Note:** Replace `magento` with your actual database name and user from `.env` if using a project-specific configuration (e.g., `magento_iceklima`).

## Docker Architecture

### Services

#### PHP-Apache Container
- **Base image**: `php:7.4-apache`
- **Port**: 80 (HTTP)
- **PHP extensions**: gd, pdo_mysql, mysqli, soap, xsl, zip, bcmath, intl, opcache, mcrypt
- **Memory limit**: 512M
- **Max execution time**: 18000 seconds

#### MySQL Container
- **Base image**: `mysql:8.0`
- **Port**: 3306
- **Character set**: UTF-8MB4
- **Authentication**: mysql_native_password

### Volumes

- **mysql_data**: Persistent database storage
- **Source code**: Bind mount for Magento code

## Configuration

### Environment Variables

Configurable in `.env` file:

```bash
COMPOSE_PROJECT_NAME=magento-local
SOURCE_PATH=./src
MYSQL_ROOT_PASSWORD=magento
MYSQL_DATABASE=magento
MYSQL_USER=magento
MYSQL_PASSWORD=magento
```

### PHP Settings

Customizable in `.docker/php/php.ini`:

- Memory limit: 512M
- Max execution time: 18000s
- Upload max filesize: 10M
- OPCache: disabled (for Magento 1 compatibility)

## Useful Commands

### Docker Operations

```bash
# Container status
docker compose ps

# View logs
docker compose logs -f

# Restart containers
docker compose restart

# Stop and remove everything
docker compose down -v
```

### Direct Script Usage

You can also call scripts directly from the scripts directory:

```bash
# Start environment (direct call)
./scripts/environment/start.sh

# Backup database (direct call)
./scripts/database/backup.sh

# List all available scripts
find scripts/ -name "*.sh" -type f
```

### Debugging

```bash
# Enter PHP container
docker compose exec php-apache bash

# Enter MySQL container
docker compose exec mysql mysql -u magento -p

# View script documentation
cat scripts/README.md
```

## Project Structure

```
magento-1-docker-development-environment/
├── docker-compose.yml          # Docker Compose configuration
├── .env                        # Environment variables
├── .docker/
│   └── php/
│       ├── Dockerfile          # PHP container build
│       └── php.ini            # PHP configuration
├── scripts/                   # Organized scripts directory
│   ├── environment/           # Environment management
│   │   ├── start.sh          # Start Docker environment
│   │   ├── stop.sh           # Stop Docker environment
│   │   └── switch.sh         # Switch between projects
│   ├── project/              # Project management
│   │   └── create-config.sh  # Create project configuration
│   ├── database/             # Database management
│   │   ├── backup.sh         # Database backup
│   │   ├── import.sh         # Database import
│   │   └── restore.sh        # Database restore
│   ├── install/              # Installation scripts
│   │   └── create-admin-user.sql
│   ├── utils/                # Common utilities
│   │   └── common.sh         # Shared functions
│   └── maintenance/          # Maintenance scripts
├── project-configs/           # Project-specific configurations
├── start-dev.sh               # Wrapper for scripts/environment/start.sh
├── stop-dev.sh                # Wrapper for scripts/environment/stop.sh
├── switch-dev.sh              # Wrapper for scripts/environment/switch.sh
├── create-project-config.sh   # Wrapper for scripts/project/create-config.sh
├── backup-db.sh               # Wrapper for scripts/database/backup.sh
├── import-db.sh               # Wrapper for scripts/database/import.sh
└── restore-db.sh              # Wrapper for scripts/database/restore.sh
```

## Troubleshooting

### Common Issues

**Port 80 already in use:**
```bash
# Modify port in docker-compose.yml
ports:
  - "8080:80"  # Use port 8080
```

**Docker not running:**
```bash
# Start Docker
sudo systemctl start docker  # Linux
# or start Docker Desktop application
```

**Permission errors:**
```bash
# Make scripts executable
chmod +x *.sh
```

### Check Logs

```bash
# PHP container logs
docker compose logs php-apache

# MySQL container logs
docker compose logs mysql

# All container logs
docker compose logs
```

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License.

## Support

If you encounter any issues or have questions, please open an issue in the GitHub repository.