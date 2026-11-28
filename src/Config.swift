import AppKit
import Carbon.HIToolbox

enum Config {
    static let barHeight: CGFloat = 40
    static let dockAutohideDelay: Double = 1000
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
    // ⌥1 to ⌥9 switch to desktops 1 to 9, ⌥0 to desktop 10.
    static let desktopKeys = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                              kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9, kVK_ANSI_0]
    static let controlOption = controlKey | optionKey

    static let frameActions = [
        FrameAction(name: "Fill Screen", frame: CGRect(x: 0, y: 0, width: 1, height: 1), combo: KeyCombo(key: kVK_Return, modifiers: controlOption)),
        FrameAction(name: "Left Half", frame: CGRect(x: 0, y: 0, width: 1 / 2, height: 1), combo: KeyCombo(key: kVK_LeftArrow, modifiers: controlOption)),
        FrameAction(name: "Right Half", frame: CGRect(x: 1 / 2, y: 0, width: 1 / 2, height: 1), combo: KeyCombo(key: kVK_RightArrow, modifiers: controlOption)),
        FrameAction(name: "Center Half", frame: CGRect(x: 1 / 4, y: 0, width: 1 / 2, height: 1), combo: KeyCombo(key: kVK_ANSI_C, modifiers: controlOption)),
        FrameAction(name: "Center Large", frame: CGRect(x: 1 / 12, y: 1 / 8, width: 10 / 12, height: 6 / 8), combo: KeyCombo(key: kVK_ANSI_M, modifiers: controlOption)),
        FrameAction(name: "Right Quarter Top", frame: CGRect(x: 3 / 4, y: 0, width: 1 / 4, height: 1 / 2), combo: KeyCombo(key: kVK_ANSI_P, modifiers: controlOption)),
        FrameAction(name: "Right Quarter Bottom", frame: CGRect(x: 3 / 4, y: 1 / 2, width: 1 / 4, height: 1 / 2), combo: KeyCombo(key: kVK_ANSI_L, modifiers: controlOption)),
        FrameAction(name: "Right Quarter", frame: CGRect(x: 3 / 4, y: 0, width: 1 / 4, height: 1), combo: KeyCombo(key: kVK_ANSI_RightBracket, modifiers: controlOption)),
        FrameAction(name: "Left Quarter", frame: CGRect(x: 0, y: 0, width: 1 / 4, height: 1), combo: KeyCombo(key: kVK_ANSI_LeftBracket, modifiers: controlOption)),
        FrameAction(name: "Left Two Thirds", frame: CGRect(x: 0, y: 0, width: 2 / 3, height: 1), combo: KeyCombo(key: kVK_ANSI_W, modifiers: controlOption)),
        FrameAction(name: "Right Two Thirds", frame: CGRect(x: 1 / 3, y: 0, width: 2 / 3, height: 1), combo: KeyCombo(key: kVK_ANSI_E, modifiers: controlOption)),
        FrameAction(name: "Right Third", frame: CGRect(x: 2 / 3, y: 0, width: 1 / 3, height: 1), combo: KeyCombo(key: kVK_ANSI_D, modifiers: controlOption)),
        FrameAction(name: "Left Third", frame: CGRect(x: 0, y: 0, width: 1 / 3, height: 1), combo: KeyCombo(key: kVK_ANSI_A, modifiers: controlOption)),
        FrameAction(name: "Center Third", frame: CGRect(x: 1 / 3, y: 0, width: 1 / 3, height: 1), combo: KeyCombo(key: kVK_ANSI_S, modifiers: controlOption)),
        FrameAction(name: "Right Quarter", frame: CGRect(x: 3 / 4, y: 0, width: 1 / 4, height: 1), combo: KeyCombo(key: kVK_ANSI_RightBracket, modifiers: optionKey | shiftKey)),
        FrameAction(name: "Top Right", frame: CGRect(x: 1 / 2, y: 0, width: 1 / 2, height: 1 / 2), combo: KeyCombo(key: kVK_ANSI_T, modifiers: controlOption)),
        FrameAction(name: "Bottom Right", frame: CGRect(x: 1 / 2, y: 1 / 2, width: 1 / 2, height: 1 / 2), combo: KeyCombo(key: kVK_ANSI_G, modifiers: controlOption)),
        FrameAction(name: "Top Left", frame: CGRect(x: 0, y: 0, width: 1 / 2, height: 1 / 2), combo: KeyCombo(key: kVK_ANSI_R, modifiers: controlOption)),
        FrameAction(name: "Bottom Left", frame: CGRect(x: 0, y: 1 / 2, width: 1 / 2, height: 1 / 2), combo: KeyCombo(key: kVK_ANSI_F, modifiers: controlOption)),
    ]
    // ⌥ with a, c, e, l, n, o, s, x, or z types a Polish letter and is never bound.
    static let tilingKeys: [(KeyCombo, Command)] = [
        (KeyCombo(key: kVK_LeftArrow, modifiers: controlOption), .tile(.focus(.left))),
        (KeyCombo(key: kVK_RightArrow, modifiers: controlOption), .tile(.focus(.right))),
        (KeyCombo(key: kVK_UpArrow, modifiers: controlOption), .tile(.focus(.up))),
        (KeyCombo(key: kVK_DownArrow, modifiers: controlOption), .tile(.focus(.down))),
        (KeyCombo(key: kVK_LeftArrow, modifiers: optionKey | shiftKey), .tile(.swap(.left))),
        (KeyCombo(key: kVK_RightArrow, modifiers: optionKey | shiftKey), .tile(.swap(.right))),
        (KeyCombo(key: kVK_UpArrow, modifiers: optionKey | shiftKey), .tile(.swap(.up))),
        (KeyCombo(key: kVK_DownArrow, modifiers: optionKey | shiftKey), .tile(.swap(.down))),
        (KeyCombo(key: kVK_ANSI_Slash, modifiers: optionKey), .tile(.layout(.dwindle))),
        (KeyCombo(key: kVK_ANSI_Comma, modifiers: optionKey), .tile(.layout(.accordion))),
        (KeyCombo(key: kVK_ANSI_F, modifiers: optionKey), .tile(.toggleFloat)),
        (KeyCombo(key: kVK_ANSI_F, modifiers: optionKey | shiftKey), .tile(.toggleFloatAll)),
        (KeyCombo(key: kVK_ANSI_M, modifiers: optionKey), .tile(.zoom)),
        (KeyCombo(key: kVK_ANSI_Minus, modifiers: optionKey), .tile(.resize(-50))),
        (KeyCombo(key: kVK_ANSI_Equal, modifiers: optionKey), .tile(.resize(50))),
        (KeyCombo(key: kVK_ANSI_B, modifiers: optionKey), .tile(.balance)),
    ]
    static let toggleTilingKey = KeyCombo(key: kVK_ANSI_T, modifiers: optionKey | shiftKey)
    static let previousDesktopKey = KeyCombo(key: kVK_ANSI_Grave, modifiers: optionKey)
    static let windowGap: CGFloat = 6
    static let accordionPadding: CGFloat = 30
    static let minSplitRatio: CGFloat = 0.1
    static let layoutDelay: TimeInterval = 0.04
    static let layoutRetryDelay: TimeInterval = 0.3
    static let edgeTolerance: CGFloat = 2
    static let ownChangeQuietTime: TimeInterval = 0.4
    static let dropCheckDelay: TimeInterval = 0.15
    static let floatingApps: Set<String> = [
        "com.apple.finder", "com.apple.Preview", "com.apple.Passwords", "com.apple.Home", "com.apple.findmy",
        "com.electron.dockerdesktop",
    ]
    static let windowsSymbol = "rectangle.split.2x1"
    static let menuFrameIconSize = NSSize(width: 22, height: 14)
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
    static let tilingFile = home.appendingPathComponent(".config/makadok/tiling")
    static let dockBackupFile = home.appendingPathComponent("Library/Application Support/Makadok/dock-backup.plist")
    static let logFile = home.appendingPathComponent("Library/Logs/Makadok.log")
    static let checkout = home.appendingPathComponent(".local/share/makadok")
    static let appsApp = URL(fileURLWithPath: "/System/Applications/Apps.app")
    static let missionControlApp = URL(fileURLWithPath: "/System/Applications/Mission Control.app")
    static let activityMonitorApp = URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")
}
