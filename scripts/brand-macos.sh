#!/usr/bin/env bash
# Apply Braver's desktop name and icon to the locally built Release app.
set -euo pipefail
source "$(dirname "$0")/env.sh"

app="$BRAVER_ROOT/src/out/Release_arm64/Brave Browser.app"
plist="$app/Contents/Info.plist"
if ! braver_is_mac || [[ ! -f "$plist" ]]; then
  echo "Build the macOS Release version with scripts/build.sh first." >&2
  exit 1
fi

cp "$BRAVER_ROOT/assets/braver-macos.icns" "$app/Contents/Resources/braver.icns"
/usr/bin/plutil -replace CFBundleName -string 'Braver Browser' "$plist"
/usr/bin/plutil -replace CFBundleDisplayName -string 'Braver Browser' "$plist"
/usr/bin/plutil -replace CFBundleIconFile -string braver.icns "$plist"
if /usr/bin/plutil -extract CFBundleIconName raw "$plist" >/dev/null 2>&1; then
  /usr/bin/plutil -remove CFBundleIconName "$plist"
fi
