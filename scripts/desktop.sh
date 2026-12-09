#!/usr/bin/env bash
# Add Braver to the desktop's application menu (KDE Plasma, GNOME and other
# XDG desktops). The launcher, ~/.local/share/applications/braver.desktop,
# runs scripts/run.sh, so it starts the Release build with the separate
# profile. scripts/build.sh runs `install` after every Linux build.
#
# Usage:
#   scripts/desktop.sh install   write the launcher and its icon
#   scripts/desktop.sh remove    delete them
set -euo pipefail
source "$(dirname "$0")/env.sh"

DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
DESKTOP_FILE="$DATA_DIR/applications/braver.desktop"
ICON_FILE="$DATA_DIR/icons/hicolor/128x128/apps/braver.png"
# Brave's grey development logo, so Braver looks different from Brave.
ICON_SRC="$BRAVE_CORE_DIR/app/theme/brave/linux/product_logo_128_development.png"

die() { echo "desktop: $*" >&2; exit 1; }

# Let the menu and taskbar pick up the change without logging out.
refresh() {
  if command -v update-desktop-database >/dev/null; then
    update-desktop-database -q "$DATA_DIR/applications" 2>/dev/null || true
  fi
  if command -v kbuildsycoca6 >/dev/null; then
    kbuildsycoca6 >/dev/null 2>&1 || true
  fi
}

cmd_install() {
  braver_is_mac && die "the launcher is for Linux desktops only"
  local icon="brave-browser"
  if [[ -f "$ICON_SRC" ]]; then
    mkdir -p "$(dirname "$ICON_FILE")"
    cp "$ICON_SRC" "$ICON_FILE"
    icon="braver"
  fi
  local run="\"$BRAVER_ROOT/scripts/run.sh\""
  mkdir -p "$(dirname "$DESKTOP_FILE")"
  # StartupWMClass matches the --class=braver that run.sh passes, so the
  # taskbar shows Braver windows under this launcher, not under Brave.
  cat >"$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Braver
GenericName=Web Browser
Comment=Brave with grouped vertical tabs
Exec=$run %U
Icon=$icon
Terminal=false
StartupNotify=true
StartupWMClass=braver
Categories=Network;WebBrowser;
Keywords=browser;brave;web;
Actions=new-window;new-private-window;debug;

[Desktop Action new-window]
Name=New Window
Exec=$run --new-window

[Desktop Action new-private-window]
Name=New Private Window
Exec=$run --incognito

[Desktop Action debug]
Name=Debug Build (Component)
Exec=$run debug
EOF
  refresh
  echo "Launcher: $DESKTOP_FILE"
}

cmd_remove() {
  rm -f "$DESKTOP_FILE" "$ICON_FILE"
  refresh
  echo "Removed $DESKTOP_FILE"
}

case "${1:-}" in
  install) cmd_install ;;
  remove) cmd_remove ;;
  *) sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
