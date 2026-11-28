# makadok

makadok replaces the macOS Dock with a slim bar along the bottom of the screen. The bar shows your macOS
Spaces, the desktops from Mission Control, and the apps that have windows on each Space. Click an app icon to
switch to its Space and bring its window to the front.

```
┌──────────────────────────────────────────────────────────────────────────────────────┐
│ ⊞ ☆ │ (1 Safari Safari Ghostty)  2 Messages Mail  3 Sublime  4   CPU 9%  RAM 22/32 GB  SSD 855/995 GB 🗑 ⊞ │
└──────────────────────────────────────────────────────────────────────────────────────┘
```

- **Native Spaces.** makadok uses the desktops that macOS already has. It has no workspaces of its own and
  needs no tiling window manager.
- **Windows end above the bar.** The bar is 40 pt tall and spans the full width of every screen. Maximized
  windows, the green Fill button, and macOS window tiling all stop at the top edge of the bar. No window
  manager such as Moom is needed.
- **One permission.** makadok needs only **Device Control and Data Access**, which was called Accessibility
  before macOS 27. It needs no screen recording, so it shows app icons, not window thumbnails.
- **Small enough to read.** makadok is about 1150 lines of Swift with no dependencies and no Xcode project.
  The installer builds it from source on your Mac.

## Usage

The bar has five parts, from left to right:

1. **Apps button.** Opens the macOS Apps launcher with all your apps.
2. **Favorites button.** Opens a menu with your favorite apps, then the running apps that have no window on
   any Space. A dot beside an app means that it is running. On the first start, makadok copies the pinned
   apps from your Dock into the favorites.
3. **Spaces.** One group per desktop, numbered like Mission Control numbers them, with one icon per window.
   Two Safari windows show two Safari icons. Hover over an icon to see the window title. The current desktop has a light gray background. An empty desktop shows only its
   number. A fullscreen app gets a group without a number.
4. **CPU, memory, and storage use.** The numbers match Activity Monitor and Finder, and update every 5
   seconds. A number turns red at 80% CPU, 80% memory, or 90% storage. Click them to open Activity Monitor.
5. **Trash and Mission Control.** Use Mission Control to add or remove desktops.

| Action | What happens |
|---|---|
| Click a window icon in a Space | Switch to that Space and focus that window |
| Click a Space number | Switch to that Space |
| Press ⌥1 to ⌥9, or ⌥0 for desktop 10 | Switch to that desktop |
| Click an app in the Favorites menu | Open the app, or bring it to the front if it is running |
| Hold ⌥ in the Favorites menu | Each app changes to **Remove from Favorites** or **Add to Favorites** |
| Right-click a window icon | Move the window to another desktop, add the app to Favorites or remove it, or quit the app |

App icons show the same badges as the Dock, such as the unread count in Mail. A red dot on the Favorites button
means that an app in its menu has a badge.

**Move to Desktop N** in the right-click menu moves the window to that desktop, and you stay on your desktop.
macOS has no API that moves another app's window to a Space without SIP disabled. makadok holds the window by
its title bar, presses **Switch to Desktop N**, releases the window, and switches you back. You see the two
desktop switches, which take about one second. Do not move the mouse during that time. A window without the
green zoom button cannot be moved this way.

The ⌥ number shortcuts replace the characters that ⌥ and a digit type, such as `¡` and `™`, in every app.

The menu bar icon has the version, the update status, **Disable Makadok**, and **Quit Makadok**. Disable and
Quit hide the bar and put your Dock settings back.

### Turn on the desktop shortcuts

macOS has no API that switches to a Space. makadok switches by pressing the **Switch to Desktop N** shortcut
for you: for a click on a desktop number, for ⌥ and a digit, for a click on a window on another desktop, and
for **Move to Desktop N**.
Turn these shortcuts on:

1. Open **System Settings → Keyboard → Keyboard Shortcuts → Mission Control**.
2. Turn on **Switch to Desktop 1** and the shortcuts for your other desktops.

Without the shortcuts, makadok can still switch to a desktop that has windows, but not with every app.

## How makadok handles the Dock

macOS cannot run without the Dock, because the Dock also runs Spaces and Mission Control. A visible Dock is
also the only thing that makes macOS keep windows clear of the bottom of the screen. makadok therefore keeps
the Dock visible at the bottom, makes it exactly as tall as the bar, and covers it with the bar.

When makadok starts, it saves your values for these Dock settings and then changes them:

| Setting | makadok sets |
|---|---|
| `autohide` | `false` |
| `magnification` | `false` |
| `orientation` | `bottom` |
| `tilesize` | `20`, so the Dock reserves 40 pt |

The Dock restarts once to apply them. Your pinned Dock apps stay in the Dock. **Disable Makadok**, **Quit
Makadok**, `makadok-uninstall`, and `Makadok --restore` put your saved values back. When macOS stops makadok
at logout, the Dock keeps the makadok values, so the Dock does not restart at every login.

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
5. Links `makadok-update` and `makadok-uninstall` into `~/.local/bin`.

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
source checkout, and the two commands. Your favorite apps stay in `~/.config/makadok/pinned`.

## Configuration

`~/.config/makadok/pinned` lists the favorite apps, one app path per line, in menu order. Edit it to reorder the
apps, then restart makadok. There is no settings window.

## Troubleshooting

**The Dock shows above the bar or windows go under the bar.** Check the Dock values with `Makadok --list`. The
last lines show the Dock settings and the window list. The log is in `~/Library/Logs/Makadok.log`.

**Clicks do nothing.** The permission is missing. Choose **Grant Accessibility…** in the menu bar menu. If
the switch is already on but clicks still do nothing, the switch belongs to an older build. Reset it:

```bash
tccutil reset Accessibility io.github.grzegorzbartman.makadok
launchctl kickstart -k gui/$(id -u)/io.github.grzegorzbartman.makadok
```

**My Dock settings are wrong after I removed makadok by hand.** Put them back:

```bash
~/Applications/Makadok.app/Contents/MacOS/Makadok --restore
```

**The bar shows only one desktop.** AeroSpace keeps every window on one macOS Space. Quit AeroSpace to use
makadok.

## Build from a checkout

```bash
git clone https://github.com/grzegorzbartman/makadok.git
cd makadok
./build.sh              # → build/Makadok.app
scripts/test.sh         # model tests
./install.sh            # install this checkout as it is
```

For the code layout and the rules for changes, read [AGENTS.md](AGENTS.md).

## Credits and license

makadok reuses window server declarations and the window focus record from
[AltTab](https://github.com/lwouis/alt-tab-macos) by lwouis and contributors, so makadok is released under the
same license, [GPL-3.0](LICENSE). The install and update flow comes from
[makaltab](https://github.com/grzegorzbartman/makaltab).
