#!/bin/bash
# Wrapper script for project/create-config.sh
exec "$(dirname "$0")/scripts/project/create-config.sh" "$@"