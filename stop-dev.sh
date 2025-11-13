#!/bin/bash
# Wrapper script for environment/stop.sh
exec "$(dirname "$0")/scripts/environment/stop.sh" "$@"