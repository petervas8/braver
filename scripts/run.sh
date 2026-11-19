#!/usr/bin/env bash
# Start the built browser on the host. Uses the separate development profile
# (~/.config/BraveSoftware/Brave-Browser-Development), so it runs beside an
# installed Brave. Usage: scripts/run.sh [Component|Release|Static|Debug] [args]
set -euo pipefail
source "$(dirname "$0")/env.sh"
config="${1:-Component}"
shift || true
exec "$BRAVER_ROOT/src/out/$config/brave" "$@"
