#!/usr/bin/env bash
# Install a launcher for the Release build in this checkout.
set -euo pipefail
source "$(dirname "$0")/env.sh"

if ! braver_is_mac; then
  echo "This installer requires macOS." >&2
  exit 1
fi

app="${1:-/Applications/Braver.app}"
if [[ -e "$app" || -L "$app" ]]; then
  echo "A launcher already exists at $app." >&2
  exit 1
fi

icon="$BRAVER_ROOT/src/out/Release_arm64/Brave Browser.app/Contents/Resources/app.icns"
if [[ ! -f "$icon" ]]; then
  echo "Build the macOS Release version with scripts/build.sh first." >&2
  exit 1
fi

profile="${BRAVER_PROFILE:-}"
if [[ -n "$profile" ]]; then
  if [[ ! -r "$profile/Local State" ]]; then
    echo "BRAVER_PROFILE must point to an existing profile data folder." >&2
    exit 1
  fi
  profile="$(cd "$profile" && pwd -P)"
fi

stage="$(mktemp -d "$(dirname "$app")/.braver-install.XXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
bundle="$stage/$(basename "$app")"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"

cat > "$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Braver</string>
  <key>CFBundleDisplayName</key><string>Braver</string>
  <key>CFBundleIdentifier</key><string>local.braver.launcher</string>
  <key>CFBundleExecutable</key><string>Braver</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleIconFile</key><string>app.icns</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

{
  printf '#!/bin/bash\nset -eu\nlauncher=%q\nprofile=%q\n' "$BRAVER_ROOT/scripts/run.sh" "$profile"
  cat <<'LAUNCHER'
if [[ ! -x "$launcher" || ( -n "$profile" && ! -r "$profile/Local State" ) ]]; then
  /usr/bin/osascript -e 'display alert "Braver is unavailable" message "Make sure the checkout and copied profile are available. If they are on an external drive, check that its volume is mounted."'
  exit 1
fi
export BRAVER_PROFILE="$profile"
exec "$launcher" "$@"
LAUNCHER
} > "$bundle/Contents/MacOS/Braver"
chmod 755 "$bundle/Contents/MacOS/Braver"
cp "$icon" "$bundle/Contents/Resources/app.icns"
/usr/bin/codesign --sign - "$bundle"
/usr/bin/codesign --verify "$bundle"
mv -n "$bundle" "$(dirname "$app")/"
if [[ -d "$bundle" ]]; then
  echo "A launcher already exists at $app." >&2
  exit 1
fi
echo "Installed $app"
