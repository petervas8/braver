#!/usr/bin/env bash
# Re-sync an existing checkout: Chromium deps, brave-core deps, patches, hooks.
# Brave's own sync passes the Chromium tag to gclient, which makes it fetch
# every branch head into the shallow clone and stall for a long time. Passing
# the tag's commit hash instead lets gclient skip that fetch.
set -euo pipefail
source "$(dirname "$0")/env.sh"

chromium_tag="$(cd "$BRAVE_CORE_DIR" && node -p "require('./package.json').config.projects.chrome.tag")"
chromium_sha="$(git -C "$BRAVER_ROOT/src" rev-parse "refs/tags/$chromium_tag^{commit}")"

braver_container_up
podman exec -w "$BRAVER_ROOT" "$BRAVER_CONTAINER" bash -lc "
  export PATH=$BRAVE_CORE_DIR/vendor/depot_tools:\$PATH DEPOT_TOOLS_UPDATE=0
  gclient sync --nohooks --reset --upstream --force --no-history --revision src@$chromium_sha
  cd $BRAVE_CORE_DIR && pnpm run sync -C false --no-history"
