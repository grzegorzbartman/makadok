import AppKit

enum Config {
    static let barHeight: CGFloat = 40
    // A visible Dock reserves its tile size plus 20 pt at the bottom of the screen. Measured on macOS 27.2.1
    // for tile sizes 16 to 42.
    static let dockFrameOverTile: CGFloat = 20
    static let cellSize: CGFloat = 32
    static let iconSize: CGFloat = 24
    static let dotSize: CGFloat = 4
    static let dotAlpha: CGFloat = 0.7
    static let hoverAlpha: CGFloat = 0.1
    static let hoverCornerRadius: CGFloat = 7
    static let pillHeight: CGFloat = 34
    static let pillCornerRadius: CGFloat = 10
    static let pillNumberPadding: CGFloat = 9
    static let pillIconPadding: CGFloat = 3
    static let currentSpaceFillAlpha: CGFloat = 0.12
    static let spaceSpacing: CGFloat = 6
    static let statsGap: CGFloat = 16
    static let numberFontSize: CGFloat = 13
    static let badgeFontSize: CGFloat = 9
    static let badgeHeight: CGFloat = 13
    static let badgeTextPadding: CGFloat = 6
    static let itemSpacing: CGFloat = 2
    static let groupSpacing: CGFloat = 8
    static let edgePadding: CGFloat = 8
    static let separatorHeight: CGFloat = 22
    static let menuOffset: CGFloat = 6
    static let hoverLabelFontSize: CGFloat = 13
    static let hoverLabelHeight: CGFloat = 24
    static let hoverLabelPadding: CGFloat = 10
    static let hoverLabelCornerRadius: CGFloat = 7
    static let hoverLabelGap: CGFloat = 6
    static let favoritesSymbol = "star"
    static let favoritesSymbolSize: CGFloat = 16
    static let menuIconSize: CGFloat = 18
    static let runningDotSize: CGFloat = 5
    // ⌥1 to ⌥9 switch to desktops 1 to 9, ⌥0 to desktop 10. Virtual key codes of the ANSI digit keys.
    static let desktopKeyCodes: [UInt32] = [18, 19, 20, 21, 23, 22, 26, 28, 25, 29]
    static let hotkeySignature: OSType = 0x6D6B_646B
    static let spaceSwitchTimeout: TimeInterval = 1
    static let titleBarGrabOffset: CGFloat = 4
    static let raiseDelay: TimeInterval = 0.2
    static let returnDelay: TimeInterval = 0.1
    static let grabDelay: TimeInterval = 0.1
    static let dragSwitchDelay: TimeInterval = 0.5
    static let statsFontSize: CGFloat = 12
    static let statsSpacing: CGFloat = 10
    static let statsIconSpacing: CGFloat = 3
    static let statsInterval: TimeInterval = 5
    static let cpuAlertPercent = 80
    static let memoryAlertPercent: UInt64 = 80
    static let storageAlertPercent = 90
    static let minWindowSide: CGFloat = 50
    static let refreshInterval: TimeInterval = 1
    static let updateCheckInterval: TimeInterval = 6 * 3600
    static let axTimeout: Float = 0.1

    static let home = FileManager.default.homeDirectoryForCurrentUser
    static let pinnedFile = home.appendingPathComponent(".config/makadok/pinned")
    static let dockBackupFile = home.appendingPathComponent("Library/Application Support/Makadok/dock-backup.plist")
    static let logFile = home.appendingPathComponent("Library/Logs/Makadok.log")
    static let checkout = home.appendingPathComponent(".local/share/makadok")
    static let appsApp = URL(fileURLWithPath: "/System/Applications/Apps.app")
    static let missionControlApp = URL(fileURLWithPath: "/System/Applications/Mission Control.app")
    static let activityMonitorApp = URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")
}
