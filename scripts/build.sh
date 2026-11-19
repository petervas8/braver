#!/usr/bin/env bash
# Build Braver. Usage: scripts/build.sh [Component|Release|Static|Debug] [extra args]
set -euo pipefail
source "$(dirname "$0")/env.sh"
config="${1:-Component}"
shift || true
braver_exec_batch "pnpm run build $config $*"
