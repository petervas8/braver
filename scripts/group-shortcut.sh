#!/usr/bin/env bash
# Global shortcuts that open or focus a Braver tab group, on KDE Plasma.
#
# Each group gets a launcher, ~/.local/share/applications/braver-group-*.desktop,
# that runs `scripts/run.sh --braver-group=<title>`. Braver focuses the group
# if a window has it, reopens a saved group with that title, or creates the
# group at its default URL. It starts the browser first if it is closed.
#
# Usage:
#   scripts/group-shortcut.sh add <title> [--key <keys>] [--profile <dir>]
#   scripts/group-shortcut.sh remove <title>
#   scripts/group-shortcut.sh list
#
#   --key      Bind a global key now, e.g. Meta+N or Ctrl+Alt+Shift+F5.
#              Without it, bind the launcher "Braver: <title>" yourself in
#              System Settings → Keyboard → Shortcuts → Add New → Application.
#   --profile  Profile folder name, e.g. "Profile 1". Default: the last used.
#
# Group titles match like in the browser: trimmed and case-insensitive.
set -euo pipefail

BRAVER_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
PREFIX="braver-group-"

die() { echo "group-shortcut: $*" >&2; exit 1; }

usage() { sed -n '2,19s/^# \{0,1\}//p' "$0"; exit "${1:-0}"; }

trim() {
  local t="$1"
  t="${t#"${t%%[![:space:]]*}"}"
  printf '%s' "${t%"${t##*[![:space:]]}"}"
}

# Trimmed, lowercased title: the key the browser matches groups by.
group_key() {
  local t
  t="$(trim "$1")"
  printf '%s' "${t,,}"
}

# Launcher file name for a group. ASCII-only slug, plus a short hash so
# titles that slug the same ("Práca", "Praca!") get different files.
desktop_id() {
  local key slug hash
  key="$(group_key "$1")"
  slug="$(printf '%s' "$key" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null ||
    printf '%s' "$key")"
  slug="$(printf '%s' "$slug" | tr -c 'a-z0-9' '-' | tr -s '-')"
  slug="${slug#-}"
  slug="${slug%-}"
  hash="$(printf '%s' "$key" | sha256sum | cut -c1-6)"
  printf '%s%s-%s.desktop' "$PREFIX" "${slug:-group}" "$hash"
}

# Qt key code (modifiers | key) for a sequence like "Meta+Shift+N".
qt_key_code() {
  local seq="$1" code=0 part key
  local -a parts
  IFS='+' read -r -a parts <<<"$seq"
  [[ ${#parts[@]} -ge 1 && -n "${parts[-1]}" ]] || die "bad key: $seq"
  for part in "${parts[@]:0:${#parts[@]}-1}"; do
    case "${part,,}" in
      shift) ((code |= 0x02000000)) ;;
      ctrl|control) ((code |= 0x04000000)) ;;
      alt) ((code |= 0x08000000)) ;;
      meta|super|win) ((code |= 0x10000000)) ;;
      *) die "unknown modifier '$part' in $seq" ;;
    esac
  done
  ((code != 0)) || die "a global key needs a modifier: $seq"
  key="${parts[-1]}"
  case "${key,,}" in
    [a-z]) ((code |= $(printf '%d' "'${key^^}"))) ;;
    [0-9]) ((code |= $(printf '%d' "'$key"))) ;;
    f[1-9]|f[1-2][0-9]|f3[0-5]) ((code |= 0x01000030 + ${key:1} - 1)) ;;
    space) ((code |= 0x20)) ;;
    tab) ((code |= 0x01000001)) ;;
    backspace) ((code |= 0x01000003)) ;;
    return|enter) ((code |= 0x01000004)) ;;
    insert|ins) ((code |= 0x01000006)) ;;
    delete|del) ((code |= 0x01000007)) ;;
    home) ((code |= 0x01000010)) ;;
    end) ((code |= 0x01000011)) ;;
    left) ((code |= 0x01000012)) ;;
    up) ((code |= 0x01000013)) ;;
    right) ((code |= 0x01000014)) ;;
    down) ((code |= 0x01000015)) ;;
    pgup|pageup) ((code |= 0x01000016)) ;;
    pgdown|pagedown) ((code |= 0x01000017)) ;;
    *) die "unknown key '$key' in $seq" ;;
  esac
  printf '%d' "$code"
}

kglobalaccel() {
  busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel "$@"
}

have_kglobalaccel() {
  command -v busctl >/dev/null &&
    busctl --user status org.kde.kglobalaccel >/dev/null 2>&1
}

refresh_app_cache() {
  if command -v kbuildsycoca6 >/dev/null; then
    kbuildsycoca6 >/dev/null 2>&1 || true
  fi
}

# Title stored in a launcher.
launcher_title() {
  sed -n 's/^X-Braver-Group=//p' "$1" | head -n1
}

cmd_add() {
  local title="" key_seq="" profile=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --key) key_seq="${2:?--key needs a value}"; shift 2 ;;
      --profile) profile="${2:?--profile needs a value}"; shift 2 ;;
      -h|--help) usage ;;
      -*) die "unknown option: $1" ;;
      *) [[ -z "$title" ]] || die "one title at a time"; title="$1"; shift ;;
    esac
  done
  title="$(trim "$title")"
  [[ -n "$title" ]] || die "missing group title"
  # Desktop entry Exec quoting needs these escaped twice; refuse them instead.
  if [[ "$title$profile" == *[\"\`\$\\%]* ]]; then
    die 'title and profile cannot contain " ` $ \ or %'
  fi
  local code=""
  [[ -z "$key_seq" ]] || code="$(qt_key_code "$key_seq")"

  local id file name exec_line
  id="$(desktop_id "$title")"
  file="$APPS_DIR/$id"
  name="Braver: $title"
  exec_line="\"$BRAVER_ROOT/scripts/run.sh\""
  [[ -z "$profile" ]] || exec_line+=" \"--profile-directory=$profile\""
  exec_line+=" \"--braver-group=$title\""

  mkdir -p "$APPS_DIR"
  cat >"$file" <<EOF
[Desktop Entry]
Type=Application
Name=$name
Comment=Open or focus the "$title" tab group in Braver
Exec=$exec_line
Icon=brave-browser
Terminal=false
StartupNotify=true
Categories=Network;WebBrowser;
X-Braver-Group=$title
EOF
  refresh_app_cache
  echo "Launcher: $file"

  if [[ -z "$code" ]]; then
    echo "Bind it in System Settings → Keyboard → Shortcuts → Add New →" \
      "Application → \"$name\"."
    return
  fi
  have_kglobalaccel || die "KDE's shortcut service is not running; bind" \
    "\"$name\" in System Settings instead."

  local owners
  owners="$(kglobalaccel action i "$code")"
  if [[ "$owners" != "as 0" && "$owners" != *"\"$id\""* ]]; then
    die "$key_seq is already used: $owners"
  fi
  local action=(4 "$id" _launch "$name" "$name")
  kglobalaccel doRegister as "${action[@]}" >/dev/null
  # Flags: SetPresent (2) | NoAutoloading (4), so the key replaces any old one.
  kglobalaccel setShortcut asaiu "${action[@]}" 1 "$code" 6 >/dev/null
  local bound
  bound="$(kglobalaccel shortcut as "${action[@]}")"
  [[ "$bound" == "ai 1 $code" ]] ||
    die "KDE did not take $key_seq (got: $bound); bind it in System Settings."
  echo "Bound $key_seq."
}

cmd_remove() {
  local title="${1:-}"
  [[ -n "$(group_key "$title")" ]] || die "missing group title"
  local id file
  id="$(desktop_id "$title")"
  file="$APPS_DIR/$id"
  [[ -f "$file" ]] || die "no launcher for \"$title\" ($file)"
  if have_kglobalaccel; then
    local name="Braver: $(launcher_title "$file")"
    kglobalaccel setShortcut asaiu 4 "$id" _launch "$name" "$name" 0 4 \
      >/dev/null || true
    kglobalaccel unregister ss "$id" _launch >/dev/null || true
  fi
  rm -f "$file"
  refresh_app_cache
  echo "Removed $file"
}

cmd_list() {
  local file id title keys code
  shopt -s nullglob
  for file in "$APPS_DIR/$PREFIX"*.desktop; do
    id="$(basename "$file")"
    title="$(launcher_title "$file")"
    keys="-"
    if have_kglobalaccel; then
      code="$(kglobalaccel shortcut as 4 "$id" _launch "" "" 2>/dev/null |
        awk '$2 > 0 { print $3 }')"
      [[ -z "$code" ]] || keys="Qt key $code"
    fi
    printf '%s\t%s\t%s\n' "$title" "$keys" "$id"
  done
}

case "${1:-}" in
  add) shift; cmd_add "$@" ;;
  remove) shift; cmd_remove "$@" ;;
  list) cmd_list ;;
  -h|--help|help) usage ;;
  *) usage 1 ;;
esac
