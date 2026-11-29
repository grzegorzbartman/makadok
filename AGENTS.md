# Rules for AI agents working on makadok

Read this file before you change anything.

makadok replaces the macOS Dock with a 40 pt bar along the bottom of every screen. The bar shows the macOS Apps
button, a Favorites button with the favorite apps in a menu, the native macOS Spaces with one icon per window,
CPU, memory, and storage use, Trash, and Mission Control. ⌥1 to ⌥0 switch desktops. The right-click menu moves a window
to another desktop. A click on an
app icon switches to that Space and focuses the window. The project is worth having because it uses native
Spaces, needs no window manager, stays small, and asks for one permission.

## Hard rules

1. **Ask for one permission, Accessibility.** On macOS 27 it is **System Settings → Privacy & Security →
   Device Control and Data Access**. Never add screen capture, camera, microphone, or audio APIs, and never
   add `NS…UsageDescription` keys. `scripts/check-permissions.sh` enforces this rule in CI.
2. **Never need SIP disabled.** Space switching uses only what works with SIP on: the user's **Switch to
   Desktop N** shortcut, and focusing a window. Do not inject into the Dock or call
   `CGSManagedDisplaySetCurrentSpace`.
3. **Give the Dock settings back.** `DockControl.takeOver` saves the user's values once in
   `~/Library/Application Support/Makadok/dock-backup.plist`. **Disable Makadok**, **Quit Makadok**,
   `makadok restore`, and `uninstall.sh` call `DockControl.restore`. SIGTERM does not restore on purpose: at logout
   the Dock keeps the makadok values, so login does not restart the Dock.
4. **Depend on no third-party window manager.** Users do not have Moom or AeroSpace. makadok moves and resizes
   windows only on a Move & Zoom command and on desktops where the user turned tiling on.
5. **The bar spans 100% of the screen width.** It is not a floating, centered dock.
6. **Support macOS 27 on Apple Silicon only.** Add no `#available` checks.
7. **Add no dependencies and no build system.** `build.sh` compiles `src/*.swift` with `swiftc`.
8. **Run everything on the main thread.** The only exception is the update check in `Menu.swift`.
9. **Keep private APIs in `src/Private.swift`.** Name who else uses a new one, such as AltTab, AeroSpace, or
   yabai.
10. **Never change `CFBundleIdentifier`** (`io.github.grzegorzbartman.makadok`). macOS keys the permission to
    it.
11. **Keep tunable values in `src/Config.swift`.**
12. **Keep the Swift code to about 3000 lines.** `wc -l src/*.swift` counts them. It is about 2500 today.
13. **Keep the bar for Spaces.** Favorite apps live in the Favorites button menu. Only the favorites that the
    user keeps on the bar show as icons, right after the star.
14. **Look like macOS.** Use neutral, translucent label colors for state. The current Space has a light
    gray fill, not the accent color. Space groups hug their content and never stretch.
15. **Never bind ⌥ with a, c, e, l, n, o, s, x, or z.** On a Polish keyboard these type ą ć ę ł ń ó ś ź ż.
    Tiling keys are registered only while the current desktop tiles, so ⌥ and a letter type their character on
    other desktops.

## Code map

| File | Responsibility |
|---|---|
| `src/main.swift` | Entry point, `list`, `restore`, CLI dispatch, log, permission prompt |
| `src/CLI.swift` | Usage, `Command(arguments:)`, sending a command to the running app |
| `src/Controller.swift` | Refresh loop, bars per screen, menus, `Command` dispatch, key bindings per desktop |
| `src/Hotkeys.swift` | Carbon `RegisterEventHotKey` for a list of `KeyCombo`s, reports combos another app owns |
| `src/WindowFrame.swift` | Work area above the bar, Moom's gap math, setting a frame the way Rectangle does |
| `src/Tiling.swift` | Pure dwindle tree, accordion, reconcile, neighbor search |
| `src/Tiler.swift` | Tiled desktops, `AXObserver` per app, layout, mouse drop to swap or resize |
| `src/Bar.swift` | The bar panel, `IconView`, `SpaceView` |
| `src/Stats.swift` | CPU, memory, and storage numbers ported from makaron, and `StatsView` |
| `src/Spaces.swift` | Model: `Display` → `Space` → `SpaceWindow`, read from the window server |
| `src/Apps.swift` | Favorites and sticky files, Dock import, launcher list, badges from the Dock's Accessibility tree |
| `src/DockMenu.swift` | Read, cache, and press an app's Dock menu through the hidden Dock |
| `src/MissionControl.swift` | Add a desktop by pressing Mission Control's Add Desktop button |
| `src/Windows.swift` | Focus a window, read titles, press **Switch to Desktop N**, move a window by dragging |
| `src/DockControl.swift` | Save, change, and restore the Dock settings |
| `src/Menu.swift` | Menu bar icon: version, update status, enable, permission, quit |
| `src/Private.swift` | SkyLight and HIServices declarations, the window focus record, the sticky Space |
| `src/Config.swift` | Sizes, intervals, paths, the Moom actions, the tiling keys, floating apps |
| `tests/main.swift` | Tests for the Spaces model, the bar layout, Moom frames, and the tiling tree |

One refresh runs `Spaces.snapshot` and `Apps.badges`, then `Bar.show` for every screen.
`Bar.show` rebuilds the views only when the `BarModel` changed. The refresh runs every second and on every
`NSWorkspace` Space and app notification. `Stats.read` runs every 5 seconds and updates `StatsView` in place,
so the Space icons are not rebuilt for a new CPU number.

## Facts learned the hard way

Verified on macOS 27.2.1. Do not "fix" them away.

- **Reading Spaces needs no permission.** `CGSCopyManagedDisplaySpaces` lists the Spaces per display.
  `CGSCopyWindowsWithOptionsAndTags` with option `0x2` lists the visible windows of one Space, front to back.
  A full read takes about 20 ms.
- **Option `0x2` drops phantom windows.** Option `0x7` also returns minimized windows and the invisible
  windows that Safari keeps.
- **A visible Dock under the bar shows its own app names.** The Dock tracks the pointer even when the bar
  covers it, so its name labels appeared over the bar. That is why `DockControl` hides the Dock with
  `autohide` and an `autohide-delay` of 1000 s. A hidden Dock reserves no screen space, so windows can reach
  the bottom of the screen under the bar.
- **The Dock reads `autohide-delay` only at launch.** `DockControl` writes the preferences and runs
  `killall Dock`.
- **The bar sits one level above the Dock** (`kCGDockWindowLevel + 1`, layer 21). The Dock window is layer 20.
- **Linking SkyLight prints an `ld` warning about `SwiftUICore`.** It is harmless and is not a Swift warning,
  so `-warnings-as-errors` passes.
- **Fronting a process does not switch to a window on another Space.** Verified with Sublime Text. macOS
  gives no Accessibility element for a window on another Space, so `kAXRaiseAction` cannot run either.
  `Controller.focus` presses **Switch to Desktop N** first and focuses the window on
  `activeSpaceDidChangeNotification`, with a 1 s fallback.
- **Moving another app's window to a Space needs a drag.** Without SIP, `Windows.move` posts a mouse down
  just right of the zoom button, presses **Switch to Desktop N**, and releases after 0.5 s (Amethyst's
  method). Verified by the user on macOS 27.2.1. The user goes along with the window, so `Windows.move`
  then presses the shortcut of the desktop the user started on.
- **An `NSStackView` stretches a view that has no intrinsic width.** A content hugging priority on such a
  view does nothing. The inner stack of `SpaceView` and `StatsView` hugs its views at `.required`, or the first
  Space fills the bar. `scripts/test.sh` lays the bar out offscreen and checks this.
- **A panel that joins all Spaces moves with the Space switch animation.** `makeSticky` moves the panel into a
  Space of its own at absolute level 0 (SketchyBar's sticky bar), so it stays still like the Dock.
- **The bar draws its own hover labels.** `HoverLabel` shows the app name and window title above the hovered
  icon, the way the Dock names an icon.
- **macOS creates the Switch to Desktop N shortcut of a new desktop turned off, or not at all.** Seen with
  desktop 5: the `AppleSymbolicHotKeys` entry 122 did not exist. `Windows.turnOnDesktopShortcuts` adds the
  missing ones as Ctrl+N whenever the number of desktops changes. It writes the preferences, and
  `CGSSetSymbolicHotKeyValue` and `CGSSetSymbolicHotKeyEnabled` make them work without a logout. The user
  agreed to this on 2026-11-28.
- **Accessibility reaches only the windows of the current desktop.** The tiler lays out a desktop when it
  becomes current, and it never touches windows on other desktops.
- **makadok's own frame changes send window moved and resized events.** The tiler ignores those events for
  `Config.ownChangeQuietTime` after it sets frames, or a layout would start another layout.
- **Tiling assumes "Displays have separate Spaces".** With the setting off, macOS reports one display named
  "Main", and the tiler lays out its windows on the main screen only. Not fixed yet.
- **`CGRect(x: 1 / 2, ...)` is integer division.** CGRect has an `Int` initializer, so all-integer literals
  pick it and `1 / 2` becomes 0. Write Move & Zoom fractions through `unit(_:_:_:_:)` in `Config.swift`. A test
  checks every configured action.
- **The CLI runs without Accessibility.** A command typed in a shell runs with the shell's permissions, so
  `makadok` posts the command as a distributed notification, and the running app, which holds the permission,
  runs it. `makadok list` reads Spaces and window frames without Accessibility, so an agent can check a layout.
- **Apps with a minimum window size overlap their tile.** Safari stays at about 574 pt wide in a narrower tile.
- **macOS 27 hides menu item images by default.** Set `preferredImageVisibility = .visible` on an item whose
  image matters, such as a Move & Zoom frame or an app icon.
- **The hidden Dock still has each app's Dock menu, but builds it only on screen.** `DockMenu` opens it with
  `kAXShowMenuAction`, reads it, and cancels it after 0.2 s. The user sees it flash, so the entries are cached
  per pid while the app keeps the same number of windows. The menu keeps the app's window list, like the Dock.
  Alternates such as Force Quit have the option bit in `kAXMenuItemCmdModifiersAttribute`. The window list at
  the top moves every index when a window opens or closes, so `DockMenu.press` matches titles, and uses the
  index only to tell equal titles apart. A closed
  submenu such as Options lists its entries.
- **On macOS 27, Mission Control belongs to `com.apple.WindowManager`, not to the Dock.** Its elements exist
  only while Mission Control is open, and its application element may list no children until then. The Add
  Desktop button has the identifier `mc.spaces.add`. Each desktop button has an `AXRemoveDesktop` action.
  `CoreDockSendNotification("com.apple.expose.awake")` opens and closes Mission Control. Opening the Mission
  Control app from makadok did not.
- **Read a Dock menu before cancelling it.** Cancelling first leaves the entries without titles.
- **Two apps cannot own the same hot key.** `RegisterEventHotKey` fails for a combo that Moom holds. The
  Windows menu reports the count.
- **Carbon hot keys need no permission.** `RegisterEventHotKey` swallows only ⌥ and a digit. An event tap
  would read every key and need Accessibility for that.
- **No titles and no focus without Accessibility.** Window titles come from `kAXTitleAttribute`. Focus uses
  `_SLPSSetFrontProcessWithOptions`, the key-window record, and `kAXRaiseAction`.
- **The permission is tied to the signature.** An ad-hoc build loses the grant on every rebuild. See the
  makaltab AGENTS.md for the stale-grant symptoms and the `tccutil reset` fix.

## How to verify a change

Run these checks yourself:

```bash
SWIFT_FLAGS=-warnings-as-errors ./build.sh
scripts/test.sh
scripts/check-permissions.sh
shellcheck --severity=warning build.sh install.sh uninstall.sh bin/makadok-update scripts/*.sh
build/Makadok.app/Contents/MacOS/Makadok list
wc -l src/*.swift
```

A live run from `build/` changes the user's Dock. Run `build/Makadok.app/Contents/MacOS/Makadok restore`
after you stop it. You cannot see the screen or click, so ask the human to run the manual checklist.

Ask before you run `install.sh`, `uninstall.sh`, `scripts/signing-cert.sh`, `tccutil`, or `launchctl` against
the user's real setup.

### Manual checklist

1. The bar spans the full width of every screen. The Dock does not appear, even with the pointer at the
   bottom edge.
2. Hovering over an icon shows one label, the makadok label, with the app name and window title.
3. The current Space has a light gray fill. Switching Spaces with a gesture updates it within a
   second.
4. A click on an app icon on another Space switches to that Space and focuses that window.
5. Two windows of one app on one Space show two icons. Hovering shows each window title.
6. A click on an empty desktop number switches to it when **Switch to Desktop N** is on. ⌥ and that digit
   do the same.
7. The Favorites menu lists the favorite apps. Holding ⌥ shows **Remove from Favorites**, and holding ⇧ shows
   **Keep on Bar**. Right-click **Keep on Bar** on a window icon puts the app next to the star. The files
   `~/.config/makadok/pinned` and `~/.config/makadok/sticky` follow.
8. Right-click **Move to Desktop N** moves the window there, and you end on your starting desktop.
9. **Disable Makadok** hides the bar and gives the Dock its old settings. **Enable Makadok** brings the bar back.
10. The bar is readable in light and dark mode, and stays off fullscreen Spaces.
11. ⌃⌥C and the other Move & Zoom shortcuts resize the focused window with a 6 pt gap above the bar. The
    Windows menu shows the same actions with icons and shortcuts.
12. ⌥⇧T tiles the current desktop. New windows split the focused one. ⌃⌥ arrows move the focus, ⌥⇧ arrows
    swap, ⌥, and ⌥/ switch accordion and dwindle, ⌥F floats, ⌥M zooms, ⌥- and ⌥= resize, ⌥B balances.
13. Dragging a tiled window onto another swaps them. Dragging a tiled window edge moves the split.
14. On a desktop without tiling, ⌃⌥← and ⌃⌥→ set halves, and ⌥F types ƒ.

## Code style

- Use Swift 5 language mode and plain AppKit. Prefer small free functions and `enum` namespaces.
- Write comments only for platform behavior that the code cannot show.
- Write user-facing strings, code, comments, and docs in English.
- Write shell scripts in bash with `set -euo pipefail`, clean under `shellcheck`.

## Git and releases

- Make one logical change per commit, with a short imperative subject.
- Never commit `build/` or `tmp/`.
- Do not push, tag, create releases, or open pull requests unless asked.
- To release, follow [docs/RELEASING.md](docs/RELEASING.md).
