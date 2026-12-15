# Braver

A build of Brave (brave-core `v1.98.63`, Chromium 156) for Linux and macOS
with a different tab layout:

- **Vertical tabs by default.**
- **Groups as single rows.** The main tab strip shows each tab group as one
  row. Clicking the row switches to the group's last-used tab.
- **A strip for the active group's tabs.** It runs on the other axis: a row
  above the page when tabs are vertical, a column beside the page when tabs
  are horizontal. It disappears when the active tab is not in a group.
- **New tab in group: `Alt+Shift+N`.** Opens at the group's default URL, else
  the URL of the group's first tab, else the new tab page. Outside a group it
  opens a normal new tab. Set the default URL in the group panel (see
  below). `Ctrl+T` inside a group does the same.
- **Last-used order in a group: `Alt+Shift+Right` / `Alt+Shift+Left`.** Steps
  through the active group's tabs from most to least recently used, like
  Alt+Tab for one group.
- **Numbered tabs.** In the active group's strip, `Ctrl+1..8` on macOS
  (`Alt+1..8` on Linux) select tabs by position. Use `Ctrl+9` on macOS
  (`Alt+9` on Linux) for the last tab. `Cmd+1..9` on macOS and `Ctrl+1..9`
  on Linux stay on the main strip, counting each group as one row.
- **Global group shortcuts.** A key that works from any app and opens a tab
  group: it focuses the group with that title, else reopens a saved group of
  that name, else creates it at its default URL. Set it in the group panel.
  On KDE Plasma the key also starts the browser if needed, and
  `scripts/group-shortcut.sh` sets keys from a shell; on macOS the key works
  while Braver runs (see below). The same works from a shell:
  `scripts/run.sh --braver-group=<title>`.

Switch axes with the "Use vertical tabs" toggle or its command. Turn the group
strip off in Settings → Appearance → Tabs → "Show a group's tabs in their own
strip" to get Brave's normal inline groups back.

## Layout

| Path | What |
| --- | --- |
| `brave-core-patches/` | All code changes, as patches to brave-core `v1.98.63` |
| `Containerfile` | Ubuntu 24.04 build environment (Node 24, pnpm 11) |
| `scripts/` | Build helpers; on Linux they run commands in the `braver-build` container |
| `src/` | Chromium checkout (not tracked here) |
| `src/brave/` | brave-core, branch `braver` = the tag plus the patches (its own git repo) |

## Build

On Linux it needs `podman`, about 120 GB of disk and several hours for the
first build. For macOS, see [Build on macOS](#build-on-macos).

```bash
scripts/init.sh             # first time: clone, apply patches, download Chromium, install deps
scripts/sync.sh             # later re-syncs (avoids a stalled Chromium fetch)
scripts/build.sh            # Component build into src/out/Component
scripts/build.sh Release    # Release build into src/out/Release (slow link)
scripts/run.sh              # start the Release build on the host
scripts/run.sh debug        # start the Component build (DCHECKs on)
scripts/test.sh brave_unit_tests --filter='BraverGroup*:BraveTabPrefs*'
scripts/test.sh brave_browser_tests --filter='GroupTabStripView*:BraverGroup*'
```

`scripts/build.sh` only recompiles what changed, but a Release build always
ends with a slow ThinLTO link. To try a change sooner, build and run the
Component build. `BRAVER_JOBS` (default 4) and `BRAVER_LINK_JOBS` (default 4)
set how many compile and link jobs run at once; raise them only with memory
to spare.

### Build on macOS

A Mac build runs on the host, not in a container. It needs:

- Xcode with the macOS SDK that Chromium 156 requires, selected with
  `xcode-select`
- Xcode's Metal toolchain, a separate download in recent Xcode versions:
  `xcodebuild -downloadComponent MetalToolchain`
- Python 3 (the scripts download Node 24 and pnpm 11 into `.home/tools`
  on first use, whatever Node the Mac has)
- about 120 GB of free disk space and several hours

Then use the same scripts: `scripts/init.sh`, `scripts/build.sh Release`,
`scripts/run.sh`. The build is unsigned, which is fine for running it
locally. On macOS:

- The global group shortcuts work only while Braver runs; see
  [Global group shortcuts (macOS)](#global-group-shortcuts-macos).
- `Alt+Shift+N` is not bound; `Cmd+T` inside a group opens the new tab in
  the group.
- The profile lives in `~/Library/Application Support/BraveSoftware/`
  (`Brave-Browser-Development` by default).
- `BRAVER_JOBS` defaults to 6, since nothing caps the build's memory.

The checkout must be on APFS: Chromium needs symlinks. If the only drive
with room is exFAT, build inside a sparse disk image on it:

```bash
hdiutil create -type SPARSEBUNDLE -fs APFS -size 300g \
  -volname braver /Volumes/<drive>/braver.sparsebundle
hdiutil attach /Volumes/<drive>/braver.sparsebundle   # mounts /Volumes/braver
mdutil -i off /Volumes/braver                          # no Spotlight indexing
git clone https://github.com/petervas8/braver.git /Volumes/braver/braver
```

The image grows as needed but never shrinks on its own; run `hdiutil compact`
on it after deleting build output. Eject it before unplugging the drive.

## Run

```bash
scripts/run.sh                    # Release build, separate profile
scripts/run.sh debug              # Component build, separate profile
scripts/run.sh --braver-group=Mail    # extra arguments go to the browser
```

On Linux, `scripts/build.sh` also adds **Braver** to the application menu
(KDE Plasma, GNOME and other desktops), so you can start it from there or pin
it to the taskbar. The launcher runs `scripts/run.sh`; right-click it for a
new window, a private window or the debug build. Braver's windows show under
this launcher in the taskbar, not under Brave. Manage it by hand with:

```bash
scripts/desktop.sh install   # write the launcher and its icon
scripts/desktop.sh remove    # delete them
```

Set `BRAVER_NO_LAUNCHER=1` to keep `scripts/build.sh` from installing it.

Close Braver before starting a newly built binary. While it runs, a new
`scripts/run.sh` only opens a window in the running browser.

### macOS Applications launcher

After building Release, run `scripts/install-macos.sh` to install
`/Applications/Braver.app`. Open **Braver Browser** from Applications or Spotlight.
The launcher runs the build in your checkout, so keep its volume mounted.

By default, the launcher uses Braver's separate development profile. To use
an existing copy of your Brave profiles, set its path during installation:

```bash
BRAVER_PROFILE=/Volumes/braver/brave-profile/Brave-Browser scripts/install-macos.sh
```

Choose the copied folder containing `Local State`. Brave and Braver each write
to their own data folder.

### Separate profile (default)

Braver uses its own profile folder,
`~/.config/BraveSoftware/Brave-Browser-Development`, so it runs beside an
installed Brave and cannot damage its data. Choose another folder with
`BRAVER_PROFILE`:

```bash
BRAVER_PROFILE=~/braver-test scripts/run.sh
```

Each start copies the ad-block lists and other components that the installed
Brave has downloaded into this folder (Braver cannot download them itself).
This happens only while Braver is closed, and never removes anything.

### Your Brave profile

To use the bookmarks, tabs, history, extensions and logins of the installed
Brave, point `BRAVER_PROFILE` at its profile folder:

```bash
BRAVER_PROFILE=~/.config/BraveSoftware/Brave-Browser scripts/run.sh
```

Before you do:

- **Quit Brave first.** Only one browser can use a profile at a time. If Brave
  is running, the command above opens a window in Brave, not in Braver. The
  same happens the other way round: starting Brave while Braver has the
  profile opens a Braver window.
- **Back up the profile.** Braver is based on Chromium 156. When the
  installed Brave is newer (check `brave-browser --version`), Braver opens a
  profile written by a newer version, which Chromium does not support. Parts
  of it may fail to load or be changed in ways the newer Brave then has to
  repair.
  ```bash
  cp -a ~/.config/BraveSoftware/Brave-Browser ~/Brave-Browser.backup
  ```
- **Or use a copy** to try it without touching Brave's data:
  ```bash
  cp -a ~/.config/BraveSoftware/Brave-Browser ~/braver-profile
  BRAVER_PROFILE=~/braver-profile scripts/run.sh
  ```

Services that need Brave's private keys, such as Leo, stay unavailable in
Braver. To pick a profile inside the folder (as in Brave's profile menu), add
`--profile-directory="Profile 1"`.

## Tab group panel

Right-click a group in the tab strip to open its panel. Under the group name,
Braver adds two fields:

- **Default URL for new tabs.** Tabs opened with `Alt+Shift+N` or `Ctrl+T`
  inside the group start here. Leave it empty to use the URL of the group's
  first tab.
- **Global shortcut** (KDE Plasma and macOS). Click the field and press a
  key combination, such as `Meta+N` (`⌃⌥N` on macOS). It needs at least one
  of Ctrl, Alt, Shift or Meta (Control, Option, Shift or Command on macOS).
  The key then opens this group from any app (see below).
  - `Backspace` or `Delete` removes the shortcut.
  - `Tab` moves to the next field; `Escape` or `Enter` closes the panel.
  - If another app already uses the key, the field says which one; nothing
    changes. macOS does not say which app, and it cannot see keys reserved
    in System Settings → Keyboard → Keyboard Shortcuts (Spotlight's `⌘Space`,
    for example): those keep going to macOS.
  - The shortcut belongs to the group's title in this profile. Renaming the
    group shows the shortcut of the new title, if any; the old title keeps
    its key, so remove the shortcut before renaming to free it. A group
    without a title cannot have one.

## Global group shortcuts (macOS)

Braver registers the keys set in the group panel with macOS itself, for every
loaded profile, using Chromium's global shortcut support (the one extension
commands with `"global": true` use). So:

- A key works while Braver runs, also with all windows closed, since Braver
  keeps running until `⌘Q`. It does not start Braver; add Braver to System
  Settings → General → Login Items to keep it running.
- A profile's keys work once the profile is loaded, which happens when one of
  its windows opens.
- A key opens its group in the profile it was set in. If two profiles set the
  same key, the first one loaded gets it.
- Letter keys follow the keyboard layout: `⌃⌥Z` stays on the Z key in a
  QWERTZ layout.
- Keys pressed while the shortcut field is focused go to the field, even
  ones that already open another group.

`scripts/group-shortcut.sh` is KDE only.

## Global group shortcuts (KDE Plasma)

A global shortcut is a launcher,
`~/.local/share/applications/braver-group-*.desktop`, named "Braver: <title>",
that starts Braver with `--braver-group=<title>`, plus a key bound to it in
KDE's shortcut service. Titles match as in the browser: trimmed and
case-insensitive.

**From the browser:** set the key in the group panel. The launcher opens the
same profile folder and profile the browser was using, through
`scripts/run.sh` when the browser was started with it. This is the only way
to get a shortcut for your Brave profile.

**From a shell:**

```bash
scripts/group-shortcut.sh add Notion --key Meta+N    # launcher + global key
scripts/group-shortcut.sh add Mail --profile "Profile 1"
scripts/group-shortcut.sh list                       # also lists panel shortcuts
scripts/group-shortcut.sh remove Notion
```

These launchers run `scripts/run.sh` without `BRAVER_PROFILE`, so they always
open the separate profile. Without `--key`, bind the launcher in System
Settings → Keyboard → Shortcuts → Add New → Application. Remove shortcuts set
in the panel from the panel; `remove` only finds the script's own launchers.

## Where the changes are

All code changes are commits on the `braver` branch of `src/brave`
(brave-core), which is its own git repo and not part of this one:

```bash
git -C src/brave log --oneline v1.98.63..braver
```

This repo carries those commits as patches in `brave-core-patches/`.
`scripts/init.sh` clones brave-core at `v1.98.63` and applies them, so a new
machine gets the same branch. Changes to Chromium itself are also in there:
brave-core keeps them as `.patch` files under `src/brave/patches/`, and
Brave's sync applies them.

After committing a change in `src/brave`, export it, then commit here:

```bash
scripts/patches.sh export          # rewrite brave-core-patches/ from the branch
git add brave-core-patches && git commit
```

To update an existing checkout to the patches in this repo (for example after
pulling on another machine):

```bash
scripts/patches.sh apply --force   # replaces the local braver branch
scripts/sync.sh                    # reapply Chromium patches
```

`--force` throws away commits on the local `braver` branch that are not in
the patches, so export them first.
