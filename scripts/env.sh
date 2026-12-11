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

# macOS: brave-core needs Node 24 and pnpm 11 (the Containerfile's versions),
# which are usually not the ones installed on the Mac. braver_mac_tools puts
# them in .home/tools on first use; download caches stay in .home/cache, next
# to the checkout instead of on the system disk.
BRAVER_NODE_VERSION="24.22.3"
BRAVER_NODE_SHA256_MAC_ARM64="1d64136c8a43d648d1b3bad10797a4c995b1ca032d2bde8799de43b37f058fe5"
BRAVER_PNPM_VERSION="11.28.12"
if braver_is_mac; then
  BRAVER_TOOLS="$BRAVER_ROOT/.home/tools"
  BRAVER_CACHE="$BRAVER_ROOT/.home/cache"
  export PATH="$BRAVER_TOOLS/node/bin:$PATH"
  export npm_config_cache="$BRAVER_CACHE/npm"
  export XDG_CACHE_HOME="$BRAVER_CACHE"
  export VPYTHON_VIRTUALENV_ROOT="$BRAVER_CACHE/vpython-root"
  export CIPD_CACHE_DIR="$BRAVER_CACHE/cipd"
fi

braver_mac_tools() {
  local node_dir="$BRAVER_TOOLS/node"
  if [[ "$(uname -m)" != "arm64" ]]; then
    echo "Only Apple silicon Macs are set up (uname -m: $(uname -m))." >&2
    return 1
  fi
  if [[ ! -x "$node_dir/bin/node" ]] ||
      [[ "$("$node_dir/bin/node" --version)" != "v$BRAVER_NODE_VERSION" ]]; then
    local tarball="$BRAVER_TOOLS/node.tar.xz"
    mkdir -p "$BRAVER_TOOLS"
    curl -fsSLo "$tarball" \
      "https://nodejs.org/dist/v$BRAVER_NODE_VERSION/node-v$BRAVER_NODE_VERSION-darwin-arm64.tar.xz"
    echo "$BRAVER_NODE_SHA256_MAC_ARM64  $tarball" | shasum -a 256 -c - >/dev/null
    rm -rf "$node_dir" && mkdir -p "$node_dir"
    tar -xJf "$tarball" -C "$node_dir" --strip-components=1
    rm "$tarball"
  fi
  if [[ "$(pnpm --version 2>/dev/null)" != "$BRAVER_PNPM_VERSION" ]]; then
    npm install -g --silent "pnpm@$BRAVER_PNPM_VERSION"
  fi
}

# Create the persistent build container on first use, then start it. The
# memory cap makes an oversized build fail instead of freezing the desktop.
braver_container_up() {
  if braver_is_mac; then
    braver_mac_tools
    return
  fi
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
    braver_mac_tools
    (cd "$dir" && bash -c "$*")
  else
    braver_container_up
    podman exec -w "$dir" "$BRAVER_CONTAINER" bash -lc "$*"
  fi
}

# Run a command in src/brave, interactively.
braver_exec() {
  if braver_is_mac; then
    braver_mac_tools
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
