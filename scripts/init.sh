#!/usr/bin/env bash
# First-time setup: download Chromium and dependencies, then install the
# Ubuntu build dependencies inside the container. Takes a long time.
set -euo pipefail
source "$(dirname "$0")/env.sh"

if [[ ! -d "$BRAVE_CORE_DIR/.git" ]]; then
  git clone --branch v1.98.63 https://github.com/brave/brave-core "$BRAVE_CORE_DIR"
  git -C "$BRAVE_CORE_DIR" switch -c braver
fi

braver_container_up
braver_exec_batch "pnpm run init --no-history"
podman exec -u root -w "$BRAVER_ROOT/src" "$BRAVER_CONTAINER" \
  bash -lc "./build/install-build-deps.sh --no-prompt --no-arm --no-chromeos-fonts --no-nacl || ./build/install-build-deps.sh --no-prompt --no-arm --no-chromeos-fonts"
