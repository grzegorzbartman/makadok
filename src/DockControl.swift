import AppKit

// A visible Dock makes macOS stop maximized and tiled windows above it. The bar covers a Dock of its own height.
enum DockControl {
    private static let domain = "com.apple.dock" as CFString
    private static let wanted: [String: Any] = [
        "autohide": false, "magnification": false, "orientation": "bottom",
        "tilesize": Int(Config.barHeight - Config.dockFrameOverTile),
    ]

    static func takeOver() {
        if !FileManager.default.fileExists(atPath: Config.dockBackupFile.path) {
            let saved = wanted.keys.reduce(into: [String: Any]()) { saved, key in saved[key] = read(key) }
            try? FileManager.default.createDirectory(at: Config.dockBackupFile.deletingLastPathComponent(), withIntermediateDirectories: true)
            (saved as NSDictionary).write(to: Config.dockBackupFile, atomically: true)
        }
        apply(wanted)
    }

    static func restore() {
        guard let saved = NSDictionary(contentsOf: Config.dockBackupFile) as? [String: Any] else { return }
        let unset = wanted.keys.filter { saved[$0] == nil }
        apply(saved, removing: unset)
        try? FileManager.default.removeItem(at: Config.dockBackupFile)
    }

    static var status: String {
        wanted.keys.sorted().map { "\($0)=\(read($0).map { "\($0)" } ?? "unset")" }.joined(separator: " ")
    }

    private static func read(_ key: String) -> Any? {
        CFPreferencesAppSynchronize(domain)
        return CFPreferencesCopyAppValue(key as CFString, domain)
    }

    private static func apply(_ values: [String: Any], removing unset: [String] = []) {
        let changed = values.filter { key, value in (read(key) as? NSObject) != (value as? NSObject) }
        let removed = unset.filter { read($0) != nil }
        guard !changed.isEmpty || !removed.isEmpty else { return }
        for (key, value) in changed { CFPreferencesSetAppValue(key as CFString, value as CFPropertyList, domain) }
        for key in removed { CFPreferencesSetAppValue(key as CFString, nil, domain) }
        CFPreferencesAppSynchronize(domain)
        // CoreDockSetTileSize resizes the icons but keeps the old reserved area. Only a Dock restart applies it.
        let killall = Process()
        killall.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        killall.arguments = ["Dock"]
        try? killall.run()
        killall.waitUntilExit()
        log("Dock settings applied: \(status)")
    }
}
