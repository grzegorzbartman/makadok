import AppKit

struct Launcher: Equatable {
    let url: URL
    let pid: pid_t?
}

enum Apps {
    /// The favorites, then the running apps that are not favorites and have no window on any Space.
    static func launchers(pinned: [URL], displays: [Display]) -> (favorites: [Launcher], running: [Launcher]) {
        let me = getpid()
        let withWindows = Set(displays.flatMap(\.spaces).flatMap(\.windows).map(\.pid))
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && $0.processIdentifier != me }
        let favorites = pinned.map { url in
            Launcher(url: url, pid: apps.first { isSameApp($0.bundleURL, url) }?.processIdentifier)
        }
        let running = apps.compactMap { app -> Launcher? in
            guard !withWindows.contains(app.processIdentifier), let url = app.bundleURL,
                  !pinned.contains(where: { isSameApp(url, $0) }) else { return nil }
            return Launcher(url: url, pid: app.processIdentifier)
        }
        return (favorites, running)
    }

    // Safari runs from a Cryptex path while the Dock pins /Applications/Safari.app, so paths alone do not match.
    static func isSameApp(_ a: URL?, _ b: URL) -> Bool {
        guard let a else { return false }
        if a.standardizedFileURL == b.standardizedFileURL { return true }
        guard let idA = Bundle(url: a)?.bundleIdentifier else { return false }
        return idA == Bundle(url: b)?.bundleIdentifier
    }

    static func name(_ url: URL) -> String {
        url.deletingPathExtension().lastPathComponent
    }

    static func name(_ pid: pid_t) -> String {
        NSRunningApplication(processIdentifier: pid)?.localizedName ?? "pid \(pid)"
    }

    static func loadPinned() -> [URL] {
        guard let text = try? String(contentsOf: Config.pinnedFile, encoding: .utf8) else {
            let dockPinned = dockPinned()
            savePinned(dockPinned)
            return dockPinned
        }
        return text.split(separator: "\n").map { URL(fileURLWithPath: String($0)) }
    }

    static func savePinned(_ urls: [URL]) {
        try? FileManager.default.createDirectory(at: Config.pinnedFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? urls.map(\.path).joined(separator: "\n").write(to: Config.pinnedFile, atomically: true, encoding: .utf8)
    }

    private static func dockPinned() -> [URL] {
        let tiles = CFPreferencesCopyAppValue("persistent-apps" as CFString, "com.apple.dock" as CFString) as? [[String: Any]] ?? []
        return tiles.compactMap { tile in
            let file = (tile["tile-data"] as? [String: Any])?["file-data"] as? [String: Any]
            return (file?["_CFURLString"] as? String).flatMap(URL.init(string:))
        }
    }

    // The Dock keeps drawing badges while it sits under the bar, so its Accessibility tree still has them.
    static func badges() -> [String: String] {
        guard AXIsProcessTrusted(),
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        else { return [:] }
        var badges: [String: String] = [:]
        for list in axChildren(AXUIElementCreateApplication(dock.processIdentifier)) {
            for item in axChildren(list) {
                if let title = axString(item, kAXTitleAttribute), let label = axString(item, "AXStatusLabel") { badges[title] = label }
            }
        }
        return badges
    }
}

func openApp(_ url: URL) {
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
}
