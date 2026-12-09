#!/usr/bin/env bash
# First-time setup: clone brave-core at $BRAVE_CORE_TAG, apply Braver's patches
# on a `braver` branch, download Chromium and dependencies, and on Linux
# install the Ubuntu build dependencies in the container. Takes a long time.
set -euo pipefail
source "$(dirname "$0")/env.sh"

if [[ ! -d "$BRAVE_CORE_DIR/.git" ]]; then
  git clone --branch "$BRAVE_CORE_TAG" https://github.com/brave/brave-core \
    "$BRAVE_CORE_DIR"
  "$BRAVER_ROOT/scripts/patches.sh" apply
fi

# Brave's init applies brave-core's Chromium patches, Braver's among them, so
# it runs after the braver branch exists.
braver_container_up
braver_exec_batch "pnpm run init --no-history"
if ! braver_is_mac; then
  podman exec -u root -w "$BRAVER_ROOT/src" "$BRAVER_CONTAINER" \
    bash -lc "apt-get update && ./build/install-build-deps.sh --no-prompt --no-arm --no-chromeos-fonts --no-syms"
fi
