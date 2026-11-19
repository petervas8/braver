#!/usr/bin/env bash
# Build Braver. Usage: scripts/build.sh [Component|Release|Static|Debug] [extra args]
# BRAVER_JOBS caps parallel local build steps (default 6); brave's --ninja j:N
# only takes effect with RBE. Cargo and Go steps run their own parallel builds,
# so they are capped too. Uncapped, the build exhausts 32 GB of memory.
set -euo pipefail
source "$(dirname "$0")/env.sh"
config="${1:-Component}"
shift || true
jobs="${BRAVER_JOBS:-6}"
braver_exec_batch "SISO_LIMITS=local=$jobs CARGO_BUILD_JOBS=2 GOFLAGS=-p=2 pnpm run build $config $*"
