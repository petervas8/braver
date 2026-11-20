# Shared settings for the Braver build scripts. Sourced, not executed.
BRAVER_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BRAVER_IMAGE="localhost/braver-build:latest"
BRAVER_CONTAINER="braver-build"
BRAVE_CORE_DIR="$BRAVER_ROOT/src/brave"

# Create the persistent build container on first use, then start it. The
# memory cap makes an oversized build fail instead of freezing the desktop.
braver_container_up() {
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

# Run a command as the host user inside the build container, in src/brave.
braver_exec() {
  braver_container_up
  podman exec -it -w "$BRAVE_CORE_DIR" "$BRAVER_CONTAINER" bash -lc "$*"
}

# Same, without a TTY (for background or CI-style runs).
braver_exec_batch() {
  braver_container_up
  podman exec -w "$BRAVE_CORE_DIR" "$BRAVER_CONTAINER" bash -lc "$*"
}
