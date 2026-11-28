import AppKit

enum Windows {
    static func focus(_ window: SpaceWindow) {
        frontWindow(window.id, of: window.pid)
        if let element = axWindows(window.pid)[window.id] {
            AXUIElementPerformAction(element, kAXRaiseAction as CFString)
        }
    }

    static func titles(_ app: AppWindows) -> [CGWindowID: String] {
        axWindows(app.pid).compactMapValues { axString($0, kAXTitleAttribute) }
    }

    // Without SIP disabled, the "Switch to Desktop N" shortcut is the only way to reach an empty Space. It
    // exists for desktops 1 to 16 as symbolic hotkeys 118 to 133.
    static func switchToDesktop(_ number: Int) -> Bool {
        let domain = "com.apple.symbolichotkeys" as CFString
        CFPreferencesAppSynchronize(domain)
        guard (1...16).contains(number),
              let hotkeys = CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, domain) as? [String: Any],
              let hotkey = hotkeys[String(117 + number)] as? [String: Any],
              hotkey["enabled"] as? Bool == true,
              let parameters = (hotkey["value"] as? [String: Any])?["parameters"] as? [Int], parameters.count == 3
        else { return false }
        let source = CGEventSource(stateID: .hidSystemState)
        for keyDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(parameters[1]), keyDown: keyDown)
            event?.flags = CGEventFlags(rawValue: UInt64(parameters[2]))
            event?.post(tap: .cghidEventTap)
        }
        return true
    }

    private static func axWindows(_ pid: pid_t) -> [CGWindowID: AXUIElement] {
        var byID: [CGWindowID: AXUIElement] = [:]
        for element in axChildren(AXUIElementCreateApplication(pid), kAXWindowsAttribute) {
            var id: CGWindowID = 0
            if _AXUIElementGetWindow(element, &id) == .success { byID[id] = element }
        }
        return byID
    }
}

func axString(_ element: AXUIElement, _ attribute: String) -> String? {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
    return (value as? String).flatMap { $0.isEmpty ? nil : $0 }
}

func axChildren(_ element: AXUIElement, _ attribute: String = kAXChildrenAttribute) -> [AXUIElement] {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
    return value as? [AXUIElement] ?? []
}
