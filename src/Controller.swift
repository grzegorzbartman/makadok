import AppKit

final class Controller {
    private(set) var isEnabled = !UserDefaults.standard.bool(forKey: "disabled")
    private var bars: [Bar] = []
    private var pinned = Apps.loadPinned()
    private var displays: [Display] = []
    private var focusAfterSpaceChange: (window: SpaceWindow, then: () -> Void, timeout: DispatchWorkItem)?

    private var spaces: [Space] { displays.flatMap(\.spaces) }

    init() {
        let workspace = NSWorkspace.shared.notificationCenter
        let names = [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didActivateApplicationNotification, NSWorkspace.didHideApplicationNotification,
                     NSWorkspace.didUnhideApplicationNotification]
        for name in names {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [unowned self] _ in refresh() }
        }
        workspace.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [unowned self] _ in
            focusWaitingWindow()
            refresh()
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil,
                                               queue: .main) { [unowned self] _ in placeBars() }
        // No notification covers a window that opens, closes, or moves to another Space.
        Timer.scheduledTimer(withTimeInterval: Config.refreshInterval, repeats: true) { [unowned self] _ in refresh() }
        Timer.scheduledTimer(withTimeInterval: Config.statsInterval, repeats: true) { [unowned self] _ in showStats() }
        Hotkeys.install { [unowned self] number in
            guard let space = spaces.first(where: { $0.desktop == number }) else { return NSSound.beep() }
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

    func switchTo(_ space: Space) {
        guard !isCurrent(space) else { return }
        if let desktop = space.desktop, Windows.switchToDesktop(desktop) { return }
        if let front = space.windows.first {
            Windows.focus(front)
            return
        }
        NSSound.beep()
        log("cannot switch to an empty Space: grant Accessibility, and turn on Keyboard Shortcuts > Mission Control > Switch to Desktop \(space.desktop ?? 0)")
    }

    // A window on another Space has no Accessibility element, and fronting its process does not switch Spaces.
    func focus(_ window: SpaceWindow, then completion: @escaping () -> Void = {}) {
        focusAfterSpaceChange?.timeout.cancel()
        focusAfterSpaceChange = nil
        guard let space = spaces.first(where: { $0.windows.contains(window) }), !isCurrent(space),
              let desktop = space.desktop, Windows.switchToDesktop(desktop)
        else {
            Windows.focus(window)
            return completion()
        }
        let timeout = DispatchWorkItem { [unowned self] in focusWaitingWindow() }
        focusAfterSpaceChange = (window, completion, timeout)
        DispatchQueue.main.asyncAfter(deadline: .now() + Config.spaceSwitchTimeout, execute: timeout)
    }

    func showFavorites(from view: NSView) {
        let launchers = Apps.launchers(pinned: pinned, displays: displays)
        let badges = Apps.badges()
        let menu = NSMenu()
        launchers.favorites.forEach { launcherItems($0, badge: badges[Apps.name($0.url)]).forEach(menu.addItem) }
        if !launchers.favorites.isEmpty && !launchers.running.isEmpty { menu.addItem(.separator()) }
        launchers.running.forEach { launcherItems($0, badge: badges[Apps.name($0.url)]).forEach(menu.addItem) }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: view.bounds.maxY + Config.menuOffset), in: view)
    }

    func menu(for window: SpaceWindow, in space: Space, of display: Display) -> NSMenu {
        let menu = NSMenu()
        if let title = Windows.title(window) {
            let titleItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            titleItem.isEnabled = false
            menu.addItem(titleItem)
            menu.addItem(.separator())
        }
        if space.desktop != nil {
            let userDesktop = display.spaces.first { $0.id == display.current }?.desktop
            let targets = display.spaces.compactMap(\.desktop).filter { $0 != space.desktop }
            targets.forEach { menu.addItem(moveItem(window, to: $0, returnTo: userDesktop)) }
            if !targets.isEmpty { menu.addItem(.separator()) }
        }
        if let url = NSRunningApplication(processIdentifier: window.pid)?.bundleURL { menu.addItem(favoriteItem(url)) }
        menu.addItem(ClosureItem("Quit \(Apps.name(window.pid))") { NSRunningApplication(processIdentifier: window.pid)?.terminate() })
        return menu
    }

    private func focusWaitingWindow() {
        guard let waiting = focusAfterSpaceChange else { return }
        waiting.timeout.cancel()
        focusAfterSpaceChange = nil
        Windows.focus(waiting.window)
        waiting.then()
    }

    private func moveItem(_ window: SpaceWindow, to desktop: Int, returnTo userDesktop: Int?) -> ClosureItem {
        ClosureItem("Move to Desktop \(desktop)") { [unowned self] in
            focus(window) {
                DispatchQueue.main.asyncAfter(deadline: .now() + Config.raiseDelay) {
                    guard !Windows.move(window, toDesktop: desktop, returnTo: userDesktop) else { return }
                    NSSound.beep()
                    log("cannot move the window: it has no zoom button, or Switch to Desktop \(desktop) is off")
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
        Hotkeys.setRegistered(isEnabled)
        refresh()
        showStats()
    }

    private func refresh() {
        guard isEnabled else { return }
        displays = Spaces.snapshot()
        let frontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let badges = Apps.badges()
        let launchers = Apps.launchers(pinned: pinned, displays: displays)
        let launcherHasBadge = (launchers.favorites + launchers.running).contains { badges[Apps.name($0.url)] != nil }
        for bar in bars {
            guard let display = displays.first(where: { $0.uuid == bar.screen.uuid }) ?? displays.first else { continue }
            bar.show(BarModel(display: display, frontmost: frontmost, badges: badges, launcherHasBadge: launcherHasBadge))
        }
    }

    private func showStats() {
        guard !bars.isEmpty else { return }
        let stats = Stats.read()
        bars.forEach { $0.showStats(stats) }
    }

    private func launcherItems(_ launcher: Launcher, badge: String?) -> [NSMenuItem] {
        let name = Apps.name(launcher.url)
        let open = ClosureItem(name) { openApp(launcher.url) }
        open.image = NSWorkspace.shared.icon(forFile: launcher.url.path)
        open.image?.size = NSSize(width: Config.menuIconSize, height: Config.menuIconSize)
        open.badge = badge.map(NSMenuItemBadge.init(string:))
        if launcher.pid != nil {
            open.state = .on
            open.onStateImage = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: "running")?
                .withSymbolConfiguration(.init(pointSize: Config.runningDotSize, weight: .regular))
        }
        let favorite = favoriteItem(launcher.url, name: name)
        favorite.image = open.image
        favorite.isAlternate = true
        favorite.keyEquivalentModifierMask = .option
        return [open, favorite]
    }

    private func favoriteItem(_ url: URL, name: String? = nil) -> ClosureItem {
        let index = pinned.firstIndex { Apps.isSameApp(url, $0) }
        let app = name.map { " \($0)" } ?? ""
        return ClosureItem(index == nil ? "Add\(app) to Favorites" : "Remove\(app) from Favorites") { [unowned self] in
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
