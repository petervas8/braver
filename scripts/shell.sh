#!/usr/bin/env bash
# Open an interactive shell in the build container.
set -euo pipefail
source "$(dirname "$0")/env.sh"
braver_exec bash
