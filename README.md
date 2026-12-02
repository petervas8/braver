# Braver

A Linux build of Brave (brave-core `v1.98.63`, Chromium 156) with a different
tab layout:

- **Vertical tabs by default.**
- **Groups as single rows.** The main tab strip shows each tab group as one
  row. Clicking the row switches to the group's last-used tab.
- **A strip for the active group's tabs.** It runs on the other axis: a row
  above the page when tabs are vertical, a column beside the page when tabs
  are horizontal. It disappears when the active tab is not in a group.
- **New tab in group: `Alt+Shift+N`.** Opens at the group's default URL, else
  the URL of the group's first tab, else the new tab page. Outside a group it
  opens a normal new tab. Set the default URL in the group's edit bubble
  (right-click the group). `Ctrl+T` inside a group does the same.
- **Last-used order in a group: `Alt+Shift+Right` / `Alt+Shift+Left`.** Steps
  through the active group's tabs from most to least recently used, like
  Alt+Tab for one group.
- **Numbered tabs.** `Alt+1..8` pick tabs in the group strip and `Alt+9` its
  last tab. With the group strip on, `Ctrl+1..9` count each group in the main
  strip as one row.
- **Global group shortcuts.** `brave --braver-group=<title>` focuses the
  group with that title, else reopens a saved group of that name, else
  creates it at its default URL. It starts the browser first if needed. Bind
  it to a key on KDE Plasma with `scripts/group-shortcut.sh` (see below).

Switch axes with the "Use vertical tabs" toggle or its command. Turn the group
strip off in Settings → Appearance → Tabs → "Show a group's tabs in their own
strip" to get Brave's normal inline groups back.

## Layout

| Path | What |
| --- | --- |
| `Containerfile` | Ubuntu 24.04 build environment (Node 24, pnpm 11) |
| `scripts/` | Build helpers; they run commands in the `braver-build` container |
| `src/` | Chromium checkout (not tracked here) |
| `src/brave/` | brave-core, branch `braver` (its own git repo, holds all code changes) |

## Build

Needs `podman`, about 120 GB of disk and several hours for the first build.

```bash
scripts/init.sh             # first time: clone, download Chromium, install deps
scripts/sync.sh             # later re-syncs (avoids a stalled Chromium fetch)
scripts/build.sh            # Component build into src/out/Component
scripts/build.sh Release    # Release build into src/out/Release (slow link)
scripts/run.sh              # start the Release build on the host
scripts/run.sh debug        # start the Component build (DCHECKs on)
scripts/test.sh brave_unit_tests --filter='BraverGroupTab*:BraveTabPrefs*'
scripts/test.sh brave_browser_tests --filter='GroupTabStripView*:BraverGroupLauncher*'
```

The build uses its own profile folder,
`~/.config/BraveSoftware/Brave-Browser-Development`, so it runs beside an
installed Brave.

## Global group shortcuts (KDE Plasma)

```bash
scripts/group-shortcut.sh add Notion --key Meta+N    # launcher + global key
scripts/group-shortcut.sh add Mail --profile "Profile 1"
scripts/group-shortcut.sh list
scripts/group-shortcut.sh remove Notion
```

Each group gets a launcher, `~/.local/share/applications/braver-group-*.desktop`,
named "Braver: <title>", that runs `scripts/run.sh --braver-group=<title>`.
Without `--key`, bind that launcher in System Settings → Keyboard → Shortcuts
→ Add New → Application. Titles match as in the browser: trimmed and
case-insensitive.

## Where the changes are

All code changes are commits on the `braver` branch of `src/brave`:

```bash
git -C src/brave log --oneline v1.98.63..braver
```
