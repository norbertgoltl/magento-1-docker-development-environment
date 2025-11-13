#!/bin/bash
# Wrapper script for environment/switch.sh
exec "$(dirname "$0")/scripts/environment/switch.sh" "$@"