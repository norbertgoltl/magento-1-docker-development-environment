#!/bin/bash
# Wrapper script for database/backup.sh
exec "$(dirname "$0")/scripts/database/backup.sh" "$@"