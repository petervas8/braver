#!/usr/bin/env bash
# Braver's code changes are commits on the `braver` branch of src/brave
# (brave-core), on top of $BRAVE_CORE_TAG. This repo carries them as a patch
# series in brave-core-patches/, so another machine can rebuild that branch.
#
# Usage:
#   scripts/patches.sh export          write the braver branch's commits to
#                                      brave-core-patches/ (commit them first)
#   scripts/patches.sh apply [--force] recreate the braver branch from the tag
#                                      plus the patches; --force replaces an
#                                      existing braver branch
set -euo pipefail
source "$(dirname "$0")/env.sh"

die() { echo "patches: $*" >&2; exit 1; }
core() { git -C "$BRAVE_CORE_DIR" "$@"; }

require_clean() {
  [[ -z "$(core status --porcelain)" ]] ||
    die "src/brave has uncommitted changes; commit or stash them first"
}

cmd_export() {
  [[ -d "$BRAVE_CORE_DIR/.git" ]] || die "no brave-core checkout at src/brave"
  require_clean
  [[ "$(core rev-parse --abbrev-ref HEAD)" == "braver" ]] ||
    die "src/brave is not on the braver branch"
  mkdir -p "$BRAVER_PATCHES_DIR"
  rm -f "$BRAVER_PATCHES_DIR"/*.patch
  # --zero-commit and no signature keep re-exports of unchanged commits
  # byte-identical, so diffs of this folder show only real changes.
  core format-patch --quiet --zero-commit --no-signature \
    -o "$BRAVER_PATCHES_DIR" "$BRAVE_CORE_TAG..braver"
  echo "Exported $(ls "$BRAVER_PATCHES_DIR"/*.patch | wc -l | tr -d ' ')" \
    "patches to brave-core-patches/"
}

cmd_apply() {
  local force=0
  [[ "${1:-}" == "--force" ]] && force=1
  [[ -d "$BRAVE_CORE_DIR/.git" ]] || die "no brave-core checkout at src/brave"
  require_clean
  if core rev-parse --verify --quiet refs/heads/braver >/dev/null &&
      [[ "$(core rev-parse braver)" != "$(core rev-parse "$BRAVE_CORE_TAG^{commit}")" ]] &&
      ((force == 0)); then
    die "src/brave already has a braver branch with commits; pass --force" \
      "to replace it (export it first if it has work to keep)"
  fi
  local patches=("$BRAVER_PATCHES_DIR"/*.patch)
  [[ -e "${patches[0]}" ]] || die "no patches in brave-core-patches/"
  core switch --quiet -C braver "$BRAVE_CORE_TAG"
  # git am records a committer; supply one on machines without a git identity.
  if ! core config user.email >/dev/null; then
    export GIT_COMMITTER_NAME="Braver" GIT_COMMITTER_EMAIL="braver@localhost"
  fi
  core am --quiet --3way "${patches[@]}"
  echo "src/brave: branch braver = $BRAVE_CORE_TAG + ${#patches[@]} patches"
}

case "${1:-}" in
  export) cmd_export ;;
  apply) shift; cmd_apply "$@" ;;
  *) sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
