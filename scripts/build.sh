#!/usr/bin/env bash
# Build Braver. Usage: scripts/build.sh [Component|Release|Static|Debug] [extra args]
# BRAVER_JOBS caps parallel local build steps (default 4); brave's --ninja j:N
# only takes effect with RBE. Cargo and Go steps run their own parallel builds,
# so they are capped too. Uncapped, the build exhausts 32 GB of memory.
set -euo pipefail
source "$(dirname "$0")/env.sh"
config="${1:-Component}"
shift || true
# A Mac has no container memory cap, so the default leaves room for the
# desktop: 6 jobs fit in 24 GB.
if braver_is_mac; then
  jobs="${BRAVER_JOBS:-6}"
else
  jobs="${BRAVER_JOBS:-4}"
fi
extra=()
if [[ "$config" == "Release" ]]; then
  # Official builds require Brave's private service keys. Braver has none, so
  # placeholders satisfy the checks; those services stay unavailable.
  for key in brave_services_key service_key_aichat service_key_search \
      service_key_stt; do
    extra+=(--gn "$key:braver-no-key")
  done
  # The ThinLTO link uses all 24 threads by default and runs out of memory.
  extra+=(--gn "thinlto_jobs:${BRAVER_LINK_JOBS:-4}")
fi
# ${extra[*]-}: macOS bash 3.2 treats an empty array as unset under set -u.
braver_exec_batch "SISO_LIMITS=local=$jobs CARGO_BUILD_JOBS=2 GOFLAGS=-p=2 pnpm run build $config ${extra[*]-} $*"

if braver_is_mac && [[ "$config" == "Release" ]]; then
  "$BRAVER_ROOT/scripts/brand-macos.sh"
fi

# Keep the app-menu launcher in place. BRAVER_NO_LAUNCHER=1 skips it.
if ! braver_is_mac && [[ -z "${BRAVER_NO_LAUNCHER:-}" ]]; then
  "$BRAVER_ROOT/scripts/desktop.sh" install
fi
