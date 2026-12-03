#!/usr/bin/env bash
# Start the built browser on the host. Uses a separate profile
# (~/.config/BraveSoftware/Brave-Browser-Development), so it runs beside an
# installed Brave.
#
# Usage: scripts/run.sh [debug|Release|Component|Static|Debug] [browser args]
#   (none)  the Release build, for everyday browsing
#   debug   the Component build: DCHECKs on, so failed checks crash the page
#           and print a stack trace here
set -euo pipefail
source "$(dirname "$0")/env.sh"
config="Release"
case "${1:-}" in
  debug) config="Component"; shift ;;
  Release|Component|Static|Debug) config="$1"; shift ;;
esac
if [[ ! -x "$BRAVER_ROOT/src/out/$config/brave" ]]; then
  echo "No $config build; run scripts/build.sh $config first." >&2
  exit 1
fi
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

# Global group shortcuts set in the browser write launchers that run this
# script (see braver_group_global_shortcut_linux.cc).
export BRAVER_LAUNCHER="$BRAVER_ROOT/scripts/run.sh"

# Official builds choose the profile from the install's channel at runtime and
# would share the installed Brave's profile, so always pass it explicitly.
exec "$BRAVER_ROOT/src/out/$config/brave" --user-data-dir="$profile" "$@"
