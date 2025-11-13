#!/bin/bash
# Wrapper script for database/import.sh
exec "$(dirname "$0")/scripts/database/import.sh" "$@"