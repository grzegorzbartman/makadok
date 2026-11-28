import Carbon

// Carbon hot keys need no permission and swallow only their own key combination, unlike an event tap.
enum Hotkeys {
    private static var onDesktop: (Int) -> Void = { _ in }
    private static var registered: [EventHotKeyRef] = []

    static func install(_ handler: @escaping (Int) -> Void) {
        onDesktop = handler
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &id)
            Hotkeys.onDesktop(Int(id.id))
            return noErr
        }, 1, &pressed, nil, nil)
    }

    static func setRegistered(_ isOn: Bool) {
        registered.forEach { UnregisterEventHotKey($0) }
        registered = []
        guard isOn else { return }
        for (index, keyCode) in Config.desktopKeyCodes.enumerated() {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: Config.hotkeySignature, id: UInt32(index + 1))
            RegisterEventHotKey(keyCode, UInt32(optionKey), id, GetApplicationEventTarget(), 0, &ref)
            if let ref { registered.append(ref) }
        }
    }
}
