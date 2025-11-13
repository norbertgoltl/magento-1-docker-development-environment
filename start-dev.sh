#!/bin/bash
# Wrapper script for environment/start.sh
exec "$(dirname "$0")/scripts/environment/start.sh" "$@"