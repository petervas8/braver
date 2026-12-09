# Shared settings for the Braver build scripts. Sourced, not executed.
# On Linux, build commands run in an Ubuntu container; on macOS they run on
# the host (a Mac build needs Xcode, so it cannot run in a container).
BRAVER_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BRAVER_IMAGE="localhost/braver-build:latest"
BRAVER_CONTAINER="braver-build"
BRAVE_CORE_DIR="$BRAVER_ROOT/src/brave"
# brave-core release that the patches in brave-core-patches/ apply to.
BRAVE_CORE_TAG="v1.98.63"
BRAVER_PATCHES_DIR="$BRAVER_ROOT/brave-core-patches"

braver_is_mac() {
  [[ "$(uname -s)" == "Darwin" ]]
}

# Create the persistent build container on first use, then start it. The
# memory cap makes an oversized build fail instead of freezing the desktop.
braver_container_up() {
  braver_is_mac && return 0
  if ! podman image exists "$BRAVER_IMAGE"; then
    podman build -t "$BRAVER_IMAGE" -f "$BRAVER_ROOT/Containerfile" "$BRAVER_ROOT"
  fi
  if ! podman container exists "$BRAVER_CONTAINER"; then
    mkdir -p "$BRAVER_ROOT/.home"
    podman create --name "$BRAVER_CONTAINER" \
      --userns=keep-id \
      --security-opt label=disable \
      --pids-limit -1 \
      --memory "${BRAVER_MEMORY:-14g}" --memory-swap "${BRAVER_MEMORY:-14g}" \
      -v "$BRAVER_ROOT:$BRAVER_ROOT" \
      -e HOME="$BRAVER_ROOT/.home" \
      -w "$BRAVE_CORE_DIR" \
      "$BRAVER_IMAGE" sleep infinity >/dev/null
  fi
  podman start "$BRAVER_CONTAINER" >/dev/null
}

# Run a shell command as the host user in a directory, without a TTY: in the
# build container on Linux, on the host on macOS.
# Usage: braver_exec_in <dir> <command...>
braver_exec_in() {
  local dir="$1"
  shift
  if braver_is_mac; then
    (cd "$dir" && bash -c "$*")
  else
    braver_container_up
    podman exec -w "$dir" "$BRAVER_CONTAINER" bash -lc "$*"
  fi
}

# Run a command in src/brave, interactively.
braver_exec() {
  if braver_is_mac; then
    (cd "$BRAVE_CORE_DIR" && bash -c "$*")
  else
    braver_container_up
    podman exec -it -w "$BRAVE_CORE_DIR" "$BRAVER_CONTAINER" bash -lc "$*"
  fi
}

# Same, without a TTY (for background or CI-style runs).
braver_exec_batch() {
  braver_exec_in "$BRAVE_CORE_DIR" "$@"
}
