#!/bin/bash
# Wrapper script for database/restore.sh
exec "$(dirname "$0")/scripts/database/restore.sh" "$@"