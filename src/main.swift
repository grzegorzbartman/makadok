import AppKit

func log(_ message: String) {
    let line = "\(Date().formatted(.iso8601)) \(message)\n"
    FileHandle.standardError.write(Data(line.utf8))
    if let handle = try? FileHandle(forWritingTo: Config.logFile) {
        handle.seekToEndOfFile()
        handle.write(Data(line.utf8))
        try? handle.close()
    } else {
        try? line.write(to: Config.logFile, atomically: false, encoding: .utf8)
    }
}

func printList() {
    let start = Date()
    let displays = Spaces.snapshot()
    let readTime = Int(Date().timeIntervalSince(start) * 1000)
    for display in displays {
        print("display \(display.uuid)")
        for space in display.spaces {
            let label = space.desktop.map { "Desktop \($0)" } ?? "Full Screen"
            print("  \(label)\(space.id == display.current ? " (current)" : "") id=\(space.id)")
            for window in space.windowsByApp {
                print("    \(Apps.name(window.pid)) #\(window.id) \(Windows.title(window) ?? "")")
            }
        }
    }
    let launchers = Apps.launchers(pinned: Apps.loadPinned(), displays: displays)
    print("favorites: " + launchers.favorites.map { Apps.name($0.url) + ($0.pid == nil ? "" : "•") }.joined(separator: " "))
    print("running without windows: " + launchers.running.map { Apps.name($0.url) }.joined(separator: " "))
    print("badges: \(Apps.badges())")
    print("stats: " + Stats.read().map(\.text).joined(separator: "  "))
    print("dock: \(DockControl.status)")
    print("AX trusted: \(AXIsProcessTrusted()), Spaces read in \(readTime) ms")
}

// Set on the system-wide element, the timeout applies to every AX call, including calls to hung apps.
AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), Config.axTimeout)

let args = CommandLine.arguments
if args.contains("--restore") {
    DockControl.restore()
    print("Dock settings restored: \(DockControl.status)")
    exit(0)
}
if args.contains("--list") {
    printList()
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
if !AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) {
    log("no Accessibility permission yet: the bar shows Spaces, but clicks cannot switch windows or Spaces")
}
if !NSRunningApplication.runningApplications(withBundleIdentifier: "bobko.aerospace").isEmpty {
    log("AeroSpace is running: it keeps every window on one macOS Space, so the bar shows a single desktop")
}
let controller = Controller()
let menu = Menu(controller: controller)
log("ready")
app.run()
