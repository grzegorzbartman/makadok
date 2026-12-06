# makadok

makadok replaces the macOS Dock with a slim bar along the bottom of the screen. The bar shows your macOS
Spaces, the desktops from Mission Control, and the apps that have windows on each Space. Click an app icon to
switch to its Space and bring its window to the front.

![makadok 0.2.2 on a tiled desktop: the bar at the bottom shows desktops 1 to 4 with one icon per window](docs/images/makadok-desktop.png)

An illustration of makadok 0.2.2 on a tiled desktop. Desktop 1, the current one, has a light gray background
and one icon per window. The right end shows Trash, Mission Control, the Windows button, and CPU, memory, and
storage use.

- **Native Spaces.** makadok uses the desktops that macOS already has. It has no workspaces of its own and
  needs no tiling window manager.
- **The bar replaces the Dock.** The bar is 40 pt tall and spans the full width of every screen. The system
  Dock stays hidden.
- **Window management.** Move & Zoom shortcuts like Moom, and tiling like AeroSpace or Hyprland on the
  desktops where you turn it on.
- **One permission.** makadok needs only **Device Control and Data Access**, which was called Accessibility
  before macOS 27. It needs no screen recording, so it shows app icons, not window thumbnails.
- **Small enough to read.** makadok is about 2500 lines of Swift with no dependencies and no Xcode project.
  The installer builds it from source on your Mac.

## Usage

The bar has six parts, from left to right:

1. **Apps button.** Opens the macOS Apps launcher with all your apps.
2. **Favorites.** The star opens a menu with your favorite apps, then the running apps that have no window
   on any Space. Favorites that you keep on the bar show as icons right after the star instead. A dot means
   that an app is running. On the first start, makadok copies the pinned apps from your Dock into the
   favorites.
3. **Spaces.** One group per desktop, numbered like Mission Control numbers them, with one icon per window,
   and a **+** button after the last desktop that adds a desktop.
   Two Safari windows show two Safari icons. Hover over an icon to see the app name and window title. The
   current desktop has a light gray background, and the focused window has a darker tile with a line under it.
   The desktop number sits small in the top-left corner of its group. An empty desktop shows only its number.
   A fullscreen app gets a group without a number.
4. **CPU, memory, and storage use.** CPU and memory on the top line, storage below. The numbers match
   Activity Monitor and Finder, and update every 5 seconds. A number turns red at 80% CPU, 80% memory, or 90%
   storage. Click them to open Activity Monitor.
5. **Trash and the Windows button.** On a desktop without tiling, the Windows button lists the Move & Zoom
   actions and **Tile Desktop N**. On a tiled desktop, it lists the layouts and the tiling commands with their
   shortcuts, and **Stop Tiling Desktop N**. See [Window management](#window-management).
6. **Mission Control** in the bottom-right corner of the screen. Use it to add or remove desktops.

| Action | What happens |
|---|---|
| Click a window icon in a Space | Switch to that Space and focus that window |
| Click a Space number | Switch to that Space |
| Click **+** after the last desktop | Add a desktop and switch to it |
| Press ⌥1 to ⌥9, or ⌥0 for desktop 10 | Switch to that desktop |
| Press ⌥⇧1 to ⌥⇧9, or ⌥⇧0 | Move the focused window to that desktop |
| Press ⌥← or ⌥→ | Switch to the previous or next desktop, wrapping around at the ends |
| Click an app in the Favorites menu | Open the app, or bring it to the front if it is running |
| Hold ⌥ in the Favorites menu | Each app changes to **Remove from Favorites** or **Add to Favorites** |
| Hold ⇧ in the Favorites menu | Each app changes to **Keep on Bar** |
| Right-click a window icon | Move the window to another desktop, use the app's own Dock menu, keep the app on the bar, or add it to Favorites |
| Right-click an app kept on the bar | Use the app's own Dock menu, remove it from the bar, or remove it from Favorites |

App icons show the same badges as the Dock, such as the unread count in Mail. A red dot on the Favorites button
means that an app in its menu has a badge.

**+** adds a desktop the way you would: makadok opens Mission Control, clicks its Add Desktop button, and
closes it again, which takes about a second. It then turns on the new desktop's shortcut and switches to it.
Shortcuts exist for desktops 1 to 10 only, so makadok cannot switch to an empty desktop 11 or later.

The right-click menu includes the app's own Dock menu, such as **New Private Window** in Safari, and
**Options**, **Hide**, and **Quit**. Hold ⌥ for **Force Quit**. makadok reads the Dock menu from the hidden Dock,
which shows the menu for a moment. The first right-click on an app makes the menu flash at the bottom of the
screen. Later right-clicks use the saved menu until the app opens or closes a window.

**Move to Desktop N** in the right-click menu moves the window to that desktop, and you stay on your desktop.
macOS has no API that moves another app's window to a Space without SIP disabled. makadok holds the window by
its title bar, presses **Switch to Desktop N**, releases the window, and switches you back. You see the two
desktop switches, which take about one second. Do not move the mouse during that time. A window without the
green zoom button cannot be moved this way.

The ⌥ number shortcuts replace the characters that ⌥ and a digit type, such as `¡` and `™`, in every app.
⌥← and ⌥→ replace the jump by word in text fields.

The menu bar icon has the version, the update status, **Disable Makadok**, and **Quit Makadok**. Disable and
Quit hide the bar and put your Dock settings back.

### Desktop shortcuts

macOS has no API that switches to a Space. makadok switches by pressing the **Switch to Desktop N** shortcut
for you: for a click on a desktop number, for ⌥ and a digit, for a click on a window on another desktop, and
for moving a window. macOS adds the shortcut of a new desktop turned off, so makadok turns on the missing
shortcuts as Ctrl+1 to Ctrl+0 for desktops 1 to 10, and keeps any key you chose. Desktops 11 to 16 have no
shortcut.

## Window management

makadok needs the same permission for this as for the bar. Quit Moom first, because two apps cannot own the
same shortcut. If another app owns some shortcuts, the Windows menu says how many.

### Move & Zoom

These actions move and resize the focused window, like Moom. The sizes and shortcuts match a common Moom setup.
Each window keeps a 6 pt gap to the screen edges, to its neighbors, and to the bar.

| Shortcut | Frame |
|---|---|
| ⌃⌥↩ | Fill screen |
| ⌃⌥← ⌃⌥→ | Left or right half |
| ⌃⌥C | Center half |
| ⌃⌥M | Large, centered |
| ⌃⌥A ⌃⌥S ⌃⌥D | Left, center, or right third |
| ⌃⌥W ⌃⌥E | Left or right two thirds |
| ⌃⌥[ ⌃⌥] ⌥⇧] | Left or right quarter of the width |
| ⌃⌥P ⌃⌥L | Top or bottom half of the right quarter |
| ⌃⌥R ⌃⌥T ⌃⌥F ⌃⌥G | Top left, top right, bottom left, or bottom right quarter |

The Windows button on the bar lists the same actions with a picture of each frame, on desktops without tiling.

### Tiling

Turn tiling on for the current desktop with ⌥⇧T or **Tile This Desktop** in the Windows menu. makadok
remembers the desktop. On that desktop, windows fill the screen without overlapping:

- **Dwindle**, the default: each new window splits the focused one in half, side by side on a wide area and
  one above the other on a tall area, like Hyprland.
- **Accordion**: windows lie on top of each other, each offset by 30 pt, like AeroSpace.

Finder, Preview, Passwords, Home, Find My, Docker Desktop, dialogs, and windows that cannot be resized float
above the tiles. These shortcuts work only on a tiled desktop:

| Shortcut | What happens |
|---|---|
| ⌃⌥← ⌃⌥→ ⌃⌥↑ ⌃⌥↓ | Focus the neighbor window |
| ⌥⇧← ⌥⇧→ ⌥⇧↑ ⌥⇧↓ | Swap with the neighbor window |
| ⌥/ | Dwindle. Press it again to turn the focused split. |
| ⌥, | Accordion |
| ⌥F | Float the focused window, or tile it again |
| ⌥⇧F | Float all windows, or tile them again |
| ⌥M | Zoom the focused window to the whole area, or back |
| ⌥- ⌥= | Shrink or grow the focused window by 50 pt |
| ⌥B | Balance all splits |

Drag a tiled window onto another to swap them. Drag a window edge to move the split. A Move & Zoom shortcut
on a tiled desktop takes the window out of the tiles first, so the window floats. Press ⌥F to tile it again.
`makadok tile status` writes which windows float to `~/Library/Logs/Makadok.log`.

These shortcuts work on every desktop:

| Shortcut | What happens |
|---|---|
| ⌥1 to ⌥9, ⌥0 | Switch to desktop 1 to 10 |
| ⌥⇧1 to ⌥⇧9, ⌥⇧0 | Move the focused window to desktop 1 to 10, and stay on your desktop |
| ⌘⌥← ⌘⌥→ | Move the focused window to the desktop on the left or right, wrapping around at the ends |
| ⌥← ⌥→ | Switch to the desktop on the left or right. From the first desktop ⌥← goes to the last. |
| ⌥` | Switch back to the desktop you came from |
| ⌥⇧T | Turn tiling on or off for this desktop |

An app with a minimum window size, such as Safari, can be wider than its tile and overlap its neighbor.

macOS lets makadok resize only the windows of the current desktop. A tiled desktop arranges its windows when
you switch to it, so the windows may jump into place right after the switch.

## Command line

The installer links `makadok` into `~/.local/bin`. The commands go to the running app, which acts on the
focused window, so scripts and other tools can drive makadok:

```bash
makadok list               # desktops, windows with frames, tiled desktops
makadok desktop 3          # also: desktop next, desktop previous, desktop back, desktop new
makadok move-to-desktop 2  # also: move-to-desktop next, move-to-desktop previous
makadok frame left-half    # any Move & Zoom action, named in lowercase with dashes
makadok tile on            # also: off, toggle
makadok tile swap left     # also: focus, dwindle, accordion, float, float-all, zoom, grow, shrink, balance
makadok tile status        # writes the tiled, floating, and zoomed windows to the log
```

Run `makadok help` for the full list.

## How makadok handles the Dock

macOS cannot run without the Dock, because the Dock also runs Spaces and Mission Control. makadok therefore
hides the Dock. When makadok starts, it saves your values for these Dock settings and then changes them:

| Setting | makadok sets |
|---|---|
| `autohide` | `true` |
| `autohide-delay` | `1000`, so the hidden Dock does not come back when the pointer reaches the edge |

The Dock restarts once to apply them. Your pinned Dock apps stay in the Dock. **Disable Makadok**, **Quit
Makadok**, `makadok-uninstall`, and `makadok restore` put your saved values back. When macOS stops makadok
at logout, the Dock keeps the makadok values, so the Dock does not restart at every login.

A hidden Dock reserves no space, so maximized windows and the green Fill button reach the bottom of the
screen, under the bar. Move & Zoom and tiling keep windows above the bar. A visible Dock would keep windows
above the bar too, but it showed its own app names when the pointer moved over the bar.

## Requirements

- macOS 27 or later on Apple Silicon.
- Command Line Tools for Xcode, installed with `xcode-select --install`. Full Xcode works too.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/grzegorzbartman/makadok/main/install.sh | bash
```

The installer does five things:

1. Clones the latest release to `~/.local/share/makadok`.
2. On the first install, creates a code-signing certificate named "makadok local signing" in your login
   keychain.
3. Builds `Makadok.app` from source and signs it with that certificate.
4. Installs the app to `~/Applications` and adds a LaunchAgent that starts it at login and restarts it after a
   crash.
5. Links `makadok`, `makadok-update`, and `makadok-uninstall` into `~/.local/bin`.

The app is built on your Mac, so Gatekeeper never quarantines it and it needs no Apple notarization.

macOS ties the permission to the app's signature. The local certificate keeps the signature the same across
updates, so you grant the permission once. If macOS asks whether `codesign` may use the certificate, choose
**Always Allow**. To skip the certificate, install with `MAKADOK_ADHOC=1`. You then grant the permission
again after every update.

### Grant the permission

On first launch, macOS asks for access.

1. Open **System Settings → Privacy & Security → Device Control and Data Access**.
2. Turn on **Makadok**.

Without the permission, the bar shows your Spaces and apps, but clicks cannot switch windows or Spaces.

## Update

```bash
makadok-update
```

`makadok-update` checks out the newest `vX.Y.Z` release, rebuilds, reinstalls, and restarts the app. When a
newer release exists, the menu bar icon changes to a download arrow, and **Update to vX.Y.Z…** runs
`makadok-update` in Terminal.

## Uninstall

```bash
makadok-uninstall
```

`makadok-uninstall` stops the app, puts your Dock settings back, and removes the app, the LaunchAgent, the
source checkout, and the three commands. Your favorite apps stay in `~/.config/makadok/pinned`.

## Configuration

`~/.config/makadok/pinned` lists the favorite apps, one app path per line, in menu order.
`~/.config/makadok/sticky` lists the favorites kept on the bar, in bar order. Edit it to reorder the
apps, then restart makadok. `~/.config/makadok/tiling` lists the tiled desktops by their macOS UUID. There is no
settings window.

## Troubleshooting

**The Dock shows up.** Run `makadok list`. Its `dock:` line
shows the Dock settings. The log is in `~/Library/Logs/Makadok.log`.

**Clicks do nothing.** The permission is missing. Choose **Grant Accessibility…** in the menu bar menu. If
the switch is already on but clicks still do nothing, the switch belongs to an older build. Reset it:

```bash
tccutil reset Accessibility io.github.grzegorzbartman.makadok
launchctl kickstart -k gui/$(id -u)/io.github.grzegorzbartman.makadok
```

**My Dock settings are wrong after I removed makadok by hand.** Put them back:

```bash
makadok restore
```

**⌥ and a number does nothing for a new desktop.** makadok turns the shortcut on within a second of the new
desktop. Check `~/Library/Logs/Makadok.log` for "turned on Switch to Desktop shortcuts". Desktops 11 to 16 have
no shortcut.

**The bar shows only one desktop.** AeroSpace keeps every window on one macOS Space. Quit AeroSpace to use
makadok.

## Build from a checkout

```bash
git clone https://github.com/grzegorzbartman/makadok.git
cd makadok
./build.sh              # → build/Makadok.app
scripts/test.sh         # model, bar layout, frame, and tiling tests
./install.sh            # install this checkout as it is
```

For the code layout and the rules for changes, read [AGENTS.md](AGENTS.md).

## Credits and license

makadok reuses window server declarations and the window focus record from
[AltTab](https://github.com/lwouis/alt-tab-macos) by lwouis and contributors, so makadok is released under the
same license, [GPL-3.0](LICENSE). The window frame method comes from [Rectangle](https://github.com/rxhanson/Rectangle),
the window events from [Amethyst](https://github.com/ianyh/Amethyst), the dwindle layout from
[Hyprland](https://hypr.land), the accordion and shortcuts from [AeroSpace](https://github.com/nikitabobko/AeroSpace),
and the moving of windows between desktops from Amethyst. The install and update flow comes from
[makaltab](https://github.com/grzegorzbartman/makaltab).
