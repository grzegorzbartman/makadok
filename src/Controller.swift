import AppKit

final class Controller {
    private(set) var isEnabled = !UserDefaults.standard.bool(forKey: "disabled")
    private var bars: [Bar] = []
    private var pinned = Apps.loadPinned()

    init() {
        let workspace = NSWorkspace.shared.notificationCenter
        let names = [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didLaunchApplicationNotification,
                     NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didActivateApplicationNotification,
                     NSWorkspace.didHideApplicationNotification, NSWorkspace.didUnhideApplicationNotification]
        for name in names {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [unowned self] _ in refresh() }
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil,
                                               queue: .main) { [unowned self] _ in placeBars() }
        // No notification covers a window that opens, closes, or moves to another Space.
        Timer.scheduledTimer(withTimeInterval: Config.refreshInterval, repeats: true) { [unowned self] _ in refresh() }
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

    func open(_ launcher: Launcher) {
        NSWorkspace.shared.openApplication(at: launcher.url, configuration: NSWorkspace.OpenConfiguration())
    }

    func open(_ app: AppWindows, from view: NSView) {
        if app.windows.count == 1 {
            Windows.focus(SpaceWindow(id: app.windows[0], pid: app.pid))
            return
        }
        let menu = NSMenu()
        windowItems(app).forEach(menu.addItem)
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: view.bounds.maxY + Config.menuOffset), in: view)
    }

    func switchTo(_ space: Space) {
        if let desktop = space.desktop, AXIsProcessTrusted(), Windows.switchToDesktop(desktop) { return }
        if let front = space.windows.first {
            Windows.focus(front)
            return
        }
        NSSound.beep()
        log(AXIsProcessTrusted()
            ? "cannot switch to an empty Space: turn on Keyboard Shortcuts > Mission Control > Switch to Desktop \(space.desktop ?? 0)"
            : "cannot switch Spaces without the Accessibility permission")
    }

    func menu(for launcher: Launcher) -> NSMenu {
        let menu = NSMenu()
        menu.addItem(pinItem(launcher.url))
        if let pid = launcher.pid { menu.addItem(quitItem(pid)) }
        return menu
    }

    func menu(for app: AppWindows) -> NSMenu {
        let menu = NSMenu()
        windowItems(app).forEach(menu.addItem)
        menu.addItem(.separator())
        if let url = NSRunningApplication(processIdentifier: app.pid)?.bundleURL { menu.addItem(pinItem(url)) }
        menu.addItem(quitItem(app.pid))
        return menu
    }

    private func placeBars() {
        bars.forEach { $0.close() }
        bars = isEnabled ? NSScreen.screens.map { Bar(screen: $0, controller: self) } : []
        refresh()
    }

    private func refresh() {
        guard isEnabled else { return }
        let displays = Spaces.snapshot()
        let launchers = Apps.launchers(pinned: pinned, displays: displays)
        let frontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let badges = Apps.badges()
        for bar in bars {
            guard let display = displays.first(where: { $0.uuid == bar.screen.uuid }) ?? displays.first else { continue }
            bar.show(BarModel(launchers: launchers, display: display, frontmost: frontmost, badges: badges))
        }
    }

    private func windowItems(_ app: AppWindows) -> [NSMenuItem] {
        let titles = Windows.titles(app)
        let name = Apps.name(app.pid)
        return app.windows.enumerated().map { index, id in
            ClosureItem(titles[id] ?? "\(name) \(index + 1)") { Windows.focus(SpaceWindow(id: id, pid: app.pid)) }
        }
    }

    private func pinItem(_ url: URL) -> NSMenuItem {
        let index = pinned.firstIndex { Apps.isSameApp(url, $0) }
        return ClosureItem(index == nil ? "Keep in Makadok" : "Remove from Makadok") { [unowned self] in
            if let index { pinned.remove(at: index) } else { pinned.append(url) }
            Apps.savePinned(pinned)
            refresh()
        }
    }

    private func quitItem(_ pid: pid_t) -> NSMenuItem {
        ClosureItem("Quit") { NSRunningApplication(processIdentifier: pid)?.terminate() }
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
