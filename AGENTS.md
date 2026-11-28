# Rules for AI agents working on makadok

Read this file before you change anything.

makadok replaces the macOS Dock with a 40 pt bar along the bottom of every screen. The bar shows the macOS Apps
button, a Favorites button with the favorite apps in a menu, the native macOS Spaces with one icon per window,
CPU, memory, and storage use, Trash, and Mission Control. ⌥1 to ⌥0 switch desktops. The right-click menu moves a window
to another desktop. A click on an
app icon switches to that Space and focuses the window. The project is worth having because it uses native
Spaces, keeps windows above the bar without a window manager, stays small, and asks for one permission.

## Hard rules

1. **Ask for one permission, Accessibility.** On macOS 27 it is **System Settings → Privacy & Security →
   Device Control and Data Access**. Never add screen capture, camera, microphone, or audio APIs, and never
   add `NS…UsageDescription` keys. `scripts/check-permissions.sh` enforces this rule in CI.
2. **Never need SIP disabled.** Space switching uses only what works with SIP on: the user's **Switch to
   Desktop N** shortcut, and focusing a window. Do not inject into the Dock or call
   `CGSManagedDisplaySetCurrentSpace`.
3. **Give the Dock settings back.** `DockControl.takeOver` saves the user's values once in
   `~/Library/Application Support/Makadok/dock-backup.plist`. **Disable Makadok**, **Quit Makadok**,
   `--restore`, and `uninstall.sh` call `DockControl.restore`. SIGTERM does not restore on purpose: at logout
   the Dock keeps the makadok values, so login does not restart the Dock.
4. **Depend on no third-party window manager.** Windows end above the bar only because the visible Dock under
   the bar reserves the space. Users do not have Moom or AeroSpace.
5. **The bar spans 100% of the screen width.** It is not a floating, centered dock.
6. **Support macOS 27 on Apple Silicon only.** Add no `#available` checks.
7. **Add no dependencies and no build system.** `build.sh` compiles `src/*.swift` with `swiftc`.
8. **Run everything on the main thread.** The only exception is the update check in `Menu.swift`.
9. **Keep private APIs in `src/Private.swift`.** Name who else uses a new one, such as AltTab, AeroSpace, or
   yabai.
10. **Never change `CFBundleIdentifier`** (`io.github.grzegorzbartman.makadok`). macOS keys the permission to
    it.
11. **Keep tunable values in `src/Config.swift`.**
12. **Keep the Swift code to about 1200 lines.** `wc -l src/*.swift` counts them. It is about 1150 today.
13. **Keep the bar for Spaces.** Favorite apps live in the Favorites button menu, not as icons on the bar.
14. **Look like macOS.** Use neutral, translucent label colors for state. The current Space has a light
    gray fill, not the accent color. Space groups hug their content and never stretch.

## Code map

| File | Responsibility |
|---|---|
| `src/main.swift` | Entry point, `--list`, `--restore`, log, permission prompt |
| `src/Controller.swift` | Refresh loop, bars per screen, click and menu actions, Apps menu, enable and disable |
| `src/Hotkeys.swift` | ⌥1 to ⌥0 through Carbon `RegisterEventHotKey` |
| `src/Bar.swift` | The bar panel, `IconView`, `SpaceView` |
| `src/Stats.swift` | CPU, memory, and storage numbers ported from makaron, and `StatsView` |
| `src/Spaces.swift` | Model: `Display` → `Space` → `SpaceWindow`, read from the window server |
| `src/Apps.swift` | Pinned apps file, Dock import, launcher list, badges from the Dock's Accessibility tree |
| `src/Windows.swift` | Focus a window, read titles, press **Switch to Desktop N**, move a window by dragging |
| `src/DockControl.swift` | Save, change, and restore the Dock settings |
| `src/Menu.swift` | Menu bar icon: version, update status, enable, permission, quit |
| `src/Private.swift` | SkyLight and HIServices declarations, the window focus record, the sticky Space |
| `src/Config.swift` | Sizes, intervals, paths |
| `tests/main.swift` | Tests for `Spaces.displays`, `Space.windowsByApp`, and the bar layout |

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
- **The Dock reserves `tilesize + 20` pt.** Measured for tile sizes 16, 20, 24, and 42. The reserve exists
  only when the Dock is visible, and it spans the full screen width.
- **Only a Dock restart applies `tilesize` to the reserve.** `CoreDockSetTileSize` resizes the icons but keeps
  the old reserve, and toggling autohide does not help. `DockControl` writes the preferences and runs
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
- **The bar must hide the Dock under it.** The panel is opaque, because Liquid Glass blurs whatever is under
  the window, and the Dock icons showed through as colored spots. `makeSticky` moves the panel into a Space
  of its own at absolute level 0 (SketchyBar's sticky bar), so it stays still while macOS animates a Space
  switch. A panel that only joins all Spaces moves with the animation.
- **AppKit tooltips showed a neighboring icon's text on the bar.** Both `addToolTip` rectangles and the
  `toolTip` property failed for icons of other Spaces, as the user saw it. `HoverLabel` draws the label above
  the hovered icon instead, the way the Dock names an icon, from the `IconView` under the pointer.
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
build/Makadok.app/Contents/MacOS/Makadok --list
wc -l src/*.swift
```

A live run from `build/` changes the user's Dock. Run `build/Makadok.app/Contents/MacOS/Makadok --restore`
after you stop it. You cannot see the screen or click, so ask the human to run the manual checklist.

Ask before you run `install.sh`, `uninstall.sh`, `scripts/signing-cert.sh`, `tccutil`, or `launchctl` against
the user's real setup.

### Manual checklist

1. The bar spans the full width of every screen, and no part of the Dock shows around it.
2. A maximized window and a window from the green Fill button end at the top edge of the bar.
3. The current Space has a light gray fill. Switching Spaces with a gesture updates it within a
   second.
4. A click on an app icon on another Space switches to that Space and focuses that window.
5. Two windows of one app on one Space show two icons. Hovering shows each window title.
6. A click on an empty desktop number switches to it when **Switch to Desktop N** is on. ⌥ and that digit
   do the same.
7. The Favorites menu lists the favorite apps. Holding ⌥ shows **Remove from Favorites**, and right-click
   **Add to Favorites** on a Space icon adds an app. Both update `~/.config/makadok/pinned`.
8. Right-click **Move to Desktop N** moves the window there, and you end on your starting desktop.
9. **Disable Makadok** hides the bar and gives the Dock its old size. **Enable Makadok** brings the bar back.
10. The bar is readable in light and dark mode, and stays off fullscreen Spaces.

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
