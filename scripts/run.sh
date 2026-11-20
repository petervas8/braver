#!/usr/bin/env bash
# Start the built browser on the host. Uses a separate profile
# (~/.config/BraveSoftware/Brave-Browser-Development), so it runs beside an
# installed Brave. Usage: scripts/run.sh [Component|Release|Static|Debug] [args]
set -euo pipefail
source "$(dirname "$0")/env.sh"
config="${1:-Component}"
shift || true
profile="${BRAVER_PROFILE:-$HOME/.config/BraveSoftware/Brave-Browser-Development}"
components_from="${BRAVER_COMPONENTS_FROM:-$HOME/.config/BraveSoftware/Brave-Browser}"

# Brave's component server needs a private key that Braver lacks, so ad-block
# lists and other components never download. Copy the versions an installed
# Brave has fetched; only while Braver is closed, and never remove anything.
profile_in_use() {
  local lock
  lock="$(readlink "$profile/SingletonLock" 2>/dev/null)" || return 1
  kill -0 "${lock##*-}" 2>/dev/null
}
if [[ -d "$components_from" ]] && ! profile_in_use; then
  mkdir -p "$profile"
  for dir in "$components_from"/*/; do
    id="$(basename "$dir")"
    [[ "$id" =~ ^[a-p]{32}$ ]] || continue
    for version in "$dir"*/; do
      [[ -f "$version/manifest.json" ]] || continue
      target="$profile/$id/$(basename "$version")"
      [[ -e "$target" ]] && continue
      mkdir -p "$profile/$id"
      cp -a "$version" "$target"
    done
  done
fi

# Official builds choose the profile from the install's channel at runtime and
# would share the installed Brave's profile, so always pass it explicitly.
exec "$BRAVER_ROOT/src/out/$config/brave" --user-data-dir="$profile" "$@"
