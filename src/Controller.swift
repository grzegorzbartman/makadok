import AppKit

final class Controller {
    private(set) var isEnabled = !UserDefaults.standard.bool(forKey: "disabled")
    private var bars: [Bar] = []
    private var pinned = Apps.loadPinned()
    private var displays: [Display] = []
    private var pendingFocus: (window: SpaceWindow, then: () -> Void)?

    init() {
        let workspace = NSWorkspace.shared.notificationCenter
        let names = [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didActivateApplicationNotification, NSWorkspace.didHideApplicationNotification,
                     NSWorkspace.didUnhideApplicationNotification]
        for name in names {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [unowned self] _ in refresh() }
        }
        workspace.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [unowned self] _ in
            focusPending()
            refresh()
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil,
                                               queue: .main) { [unowned self] _ in placeBars() }
        // No notification covers a window that opens, closes, or moves to another Space.
        Timer.scheduledTimer(withTimeInterval: Config.refreshInterval, repeats: true) { [unowned self] _ in refresh() }
        Hotkeys.registerDesktopKeys { [unowned self] number in
            guard isEnabled, let space = displays.flatMap(\.spaces).first(where: { $0.desktop == number }) else { return NSSound.beep() }
            switchTo(space)
        }
        if isEnabled { DockControl.takeOver() }
        placeBars()
    }

    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        UserDefaults.standard.set(!enabled, forKey: "disabled")
        if enabled { DockControl.takeOver() } else { DockControl.restore() }
        placeBars()
    }

    func quit() {
        DockControl.restore()
        NSApp.terminate(nil)
    }

    func open(_ app: AppWindows, from view: NSView) {
        if app.windows.count == 1 {
            focus(SpaceWindow(id: app.windows[0], pid: app.pid))
            return
        }
        let menu = NSMenu()
        windowItems(app).forEach(menu.addItem)
        popUp(menu, from: view)
    }

    func switchTo(_ space: Space) {
        guard !isCurrent(space) else { return }
        if let desktop = space.desktop, Windows.switchToDesktop(desktop) { return }
        if let front = space.windows.first {
            Windows.focus(front)
            return
        }
        NSSound.beep()
        log("cannot switch to an empty Space: turn on Keyboard Shortcuts > Mission Control > Switch to Desktop \(space.desktop ?? 0)")
    }

    func showLaunchers(from view: NSView) {
        let launchers = Apps.launchers(pinned: pinned, displays: displays)
        let badges = Apps.badges()
        let menu = NSMenu()
        for (index, launcher) in launchers.enumerated() {
            if index == pinned.count { menu.addItem(.separator()) }
            launcherItems(launcher, isPinned: index < pinned.count, badge: badges[Apps.name(launcher.url)]).forEach(menu.addItem)
        }
        popUp(menu, from: view)
    }

    func menu(for app: AppWindows, in space: Space) -> NSMenu {
        let menu = NSMenu()
        windowItems(app).forEach(menu.addItem)
        menu.addItem(.separator())
        let targets = displays.first { $0.spaces.contains(space) }?.spaces.filter { $0.desktop != nil && $0 != space } ?? []
        for target in targets {
            let item = moveItem(app.windows.first!, of: app, to: target)
            if app.windows.count > 1 {
                let titles = Windows.titles(app)
                item.submenu = NSMenu()
                for (index, id) in app.windows.enumerated() {
                    item.submenu?.addItem(moveItem(id, of: app, to: target, title: titles[id] ?? "\(Apps.name(app.pid)) \(index + 1)"))
                }
            }
            menu.addItem(item)
        }
        if !targets.isEmpty { menu.addItem(.separator()) }
        if let url = NSRunningApplication(processIdentifier: app.pid)?.bundleURL { menu.addItem(pinItem(url)) }
        menu.addItem(ClosureItem("Quit") { NSRunningApplication(processIdentifier: app.pid)?.terminate() })
        return menu
    }

    // A window on another Space has no Accessibility element, and fronting its process does not switch Spaces.
    // So the desktop shortcut switches first, and the window is focused once macOS reports the new Space.
    private func focus(_ window: SpaceWindow, then completion: @escaping () -> Void = {}) {
        guard let space = displays.flatMap(\.spaces).first(where: { $0.windows.contains(window) }), !isCurrent(space),
              let desktop = space.desktop, Windows.switchToDesktop(desktop)
        else {
            Windows.focus(window)
            return completion()
        }
        pendingFocus = (window, completion)
        DispatchQueue.main.asyncAfter(deadline: .now() + Config.spaceSwitchTimeout) { [unowned self] in focusPending() }
    }

    private func focusPending() {
        guard let pending = pendingFocus else { return }
        pendingFocus = nil
        Windows.focus(pending.window)
        pending.then()
    }

    private func moveItem(_ id: CGWindowID, of app: AppWindows, to target: Space, title: String? = nil) -> ClosureItem {
        ClosureItem(title ?? "Move to Desktop \(target.desktop!)") { [unowned self] in
            let window = SpaceWindow(id: id, pid: app.pid)
            focus(window) {
                DispatchQueue.main.asyncAfter(deadline: .now() + Config.raiseDelay) {
                    guard !Windows.move(window, toDesktop: target.desktop!) else { return }
                    NSSound.beep()
                    log("cannot move the window: it has no zoom button, or Switch to Desktop \(target.desktop!) is off")
                }
            }
        }
    }

    private func isCurrent(_ space: Space) -> Bool {
        displays.contains { $0.current == space.id }
    }

    private func placeBars() {
        bars.forEach { $0.close() }
        bars = isEnabled ? NSScreen.screens.map { Bar(screen: $0, controller: self) } : []
        refresh()
    }

    private func refresh() {
        guard isEnabled else { return }
        displays = Spaces.snapshot()
        let frontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let badges = Apps.badges()
        let launcherHasBadge = Apps.launchers(pinned: pinned, displays: displays).contains { badges[Apps.name($0.url)] != nil }
        for bar in bars {
            guard let display = displays.first(where: { $0.uuid == bar.screen.uuid }) ?? displays.first else { continue }
            bar.show(BarModel(display: display, frontmost: frontmost, badges: badges, launcherHasBadge: launcherHasBadge))
        }
    }

    private func popUp(_ menu: NSMenu, from view: NSView) {
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: view.bounds.maxY + Config.menuOffset), in: view)
    }

    private func windowItems(_ app: AppWindows) -> [NSMenuItem] {
        let titles = Windows.titles(app)
        let name = Apps.name(app.pid)
        return app.windows.enumerated().map { index, id in
            ClosureItem(titles[id] ?? "\(name) \(index + 1)") { [unowned self] in focus(SpaceWindow(id: id, pid: app.pid)) }
        }
    }

    // Holding ⌥ in the menu swaps each app for its pin or unpin item, like alternate items in system menus.
    private func launcherItems(_ launcher: Launcher, isPinned: Bool, badge: String?) -> [NSMenuItem] {
        let name = Apps.name(launcher.url)
        let open = ClosureItem(name) {
            NSWorkspace.shared.openApplication(at: launcher.url, configuration: NSWorkspace.OpenConfiguration())
        }
        open.image = menuIcon(launcher.url)
        open.badge = badge.map(NSMenuItemBadge.init(string:))
        if launcher.pid != nil {
            open.state = .on
            open.onStateImage = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: "running")?
                .withSymbolConfiguration(.init(pointSize: Config.runningDotSize, weight: .regular))
        }
        let pin = pinItem(launcher.url)
        pin.title = isPinned ? "Remove \(name) from Favorites" : "Add \(name) to Favorites"
        pin.image = open.image
        pin.isAlternate = true
        pin.keyEquivalentModifierMask = .option
        return [open, pin]
    }

    private func menuIcon(_ url: URL) -> NSImage {
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: Config.menuIconSize, height: Config.menuIconSize)
        return icon
    }

    private func pinItem(_ url: URL) -> ClosureItem {
        let index = pinned.firstIndex { Apps.isSameApp(url, $0) }
        return ClosureItem(index == nil ? "Add to Favorites" : "Remove from Favorites") { [unowned self] in
            if let index { pinned.remove(at: index) } else { pinned.append(url) }
            Apps.savePinned(pinned)
            refresh()
        }
    }
}

final class ClosureItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, _ handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
    }

    required init(coder: NSCoder) { fatalError("not used") }

    @objc private func run() { handler() }
}

fileprivate extension NSScreen {
    var uuid: String? {
        guard let id = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
              let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
