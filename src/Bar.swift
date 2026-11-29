import AppKit

struct BarModel: Equatable {
    let display: Display
    let isTiled: Bool
    let sticky: [Launcher]
    let frontmost: pid_t?
    let badges: [String: String]
    let launcherHasBadge: Bool
}

final class Bar {
    let screen: NSScreen
    private let panel: NSPanel
    private let row = NSStackView()
    private let appsButton = IconView(image: NSWorkspace.shared.icon(forFile: Config.appsApp.path), label: { "Apps" }) { _ in
        openApp(Config.appsApp)
    }
    private let favoritesImage = Bar.symbol(Config.favoritesSymbol)
    private let windowsButton: IconView
    private let separator = NSBox()
    private let statsView = StatsView()
    private unowned let controller: Controller
    private var shown: BarModel?

    init(screen: NSScreen, controller: Controller) {
        self.screen = screen
        self.controller = controller
        let frame = NSRect(x: screen.frame.minX, y: screen.frame.minY, width: screen.frame.width, height: Config.barHeight)
        panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isMovable = false

        let trash = FileManager.default.urls(for: .trashDirectory, in: .userDomainMask)[0]
        let missionControl = IconView(image: NSWorkspace.shared.icon(forFile: Config.missionControlApp.path), label: { "Mission Control" }) { _ in
            openApp(Config.missionControlApp)
        }
        windowsButton = IconView(image: Bar.symbol(Config.windowsSymbol), label: { "Windows" }) { [unowned controller] view in
            controller.showWindowMenu(from: view)
        }
        row.setViews([
            IconView(image: NSImage(named: NSImage.trashEmptyName)!, label: { "Trash" }) { _ in NSWorkspace.shared.open(trash) },
            missionControl,
            windowsButton,
            statsView,
        ], in: .trailing)
        row.setCustomSpacing(Config.statsGap, after: windowsButton)
        separator.boxType = .separator
        separator.widthAnchor.constraint(equalToConstant: 1).isActive = true
        separator.heightAnchor.constraint(equalToConstant: Config.separatorHeight).isActive = true

        let glass = NSGlassEffectView()
        let content = NSView()
        glass.contentView = content
        panel.contentView = glass
        let line = NSBox()
        line.boxType = .separator
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = Config.itemSpacing
        row.edgeInsets = NSEdgeInsets(top: 0, left: Config.edgePadding, bottom: 0, right: Config.edgePadding)
        for view in [row, line] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            row.topAnchor.constraint(equalTo: content.topAnchor),
            row.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            line.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            line.topAnchor.constraint(equalTo: content.topAnchor),
        ])
        panel.orderFrontRegardless()
        makeSticky(panel.windowNumber)
    }

    func close() {
        HoverLabel.hide()
        panel.close()
    }

    func showStats(_ stats: [Stat]) { statsView.show(stats) }

    func show(_ model: BarModel) {
        guard model != shown else { return }
        shown = model
        windowsButton.image = Bar.symbol(model.isTiled ? Config.tiledWindowsSymbol : Config.windowsSymbol)
        let favoritesButton = IconView(image: favoritesImage, label: { "Favorites" }, badge: model.launcherHasBadge ? "" : nil) { [unowned controller] view in
            controller.showFavorites(from: view)
        }
        let sticky = model.sticky.map { launcher in
            let name = Apps.name(launcher.url)
            return IconView(image: Apps.icon(launcher.url), label: { name }, dot: launcher.pid != nil,
                            badge: model.badges[name],
                            rightClick: { [unowned controller] view in controller.showMenu(for: launcher, from: view) }) { _ in
                openApp(launcher.url)
            }
        }
        let spaces = model.display.spaces.map { spaceView($0, model) }
        let newDesktop = IconView(image: Bar.symbol(Config.newDesktopSymbol, size: Config.newDesktopSymbolSize, color: .secondaryLabelColor),
                                  label: { "New Desktop" }) { [unowned self] _ in
            controller.addDesktop(on: screen)
        }
        row.setViews([appsButton, favoritesButton] + sticky + [separator] + spaces + [newDesktop], in: .leading)
        row.setCustomSpacing(Config.groupSpacing, after: sticky.last ?? favoritesButton)
        row.setCustomSpacing(Config.groupSpacing, after: separator)
        spaces.forEach { row.setCustomSpacing(Config.spaceSpacing, after: $0) }
    }

    private static func symbol(_ name: String, size: CGFloat = Config.favoritesSymbolSize, color: NSColor = .labelColor) -> NSImage {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)!
            .withSymbolConfiguration(.init(pointSize: size, weight: .medium).applying(.init(hierarchicalColor: color)))!
    }

    private func spaceView(_ space: Space, _ model: BarModel) -> SpaceView {
        let isCurrent = space.id == model.display.current
        let focused = isCurrent ? space.windows.first { $0.pid == model.frontmost } : nil
        let ordered = space.windowsByApp
        let icons = ordered.enumerated().map { index, window in
            let name = Apps.name(window.pid)
            let isFirstOfApp = index == 0 || ordered[index - 1].pid != window.pid
            return IconView(image: NSRunningApplication(processIdentifier: window.pid)?.icon ?? NSImage(),
                            label: { Windows.title(window).map { "\(name): \($0)" } ?? name },
                            dot: window == focused, badge: isFirstOfApp ? model.badges[name] : nil,
                            rightClick: { [unowned controller] view in controller.showMenu(for: window, in: space, of: model.display, from: view) }) { [unowned controller] _ in
                controller.focus(window)
            }
        }
        return SpaceView(number: space.desktop, isCurrent: isCurrent, icons: icons) { [unowned controller] in
            controller.switchTo(space)
        }
    }
}

final class IconView: NSView {
    var image: NSImage { didSet { needsDisplay = true } }
    private let label: () -> String
    private let dot: Bool
    private let badge: String?
    private let onClick: (NSView) -> Void
    private let rightClick: ((NSView) -> Void)?
    private var hovering = false { didSet { needsDisplay = true } }

    init(image: NSImage, label: @escaping () -> String, dot: Bool = false, badge: String? = nil,
         rightClick: ((NSView) -> Void)? = nil, onClick: @escaping (NSView) -> Void) {
        self.image = image
        self.label = label
        self.dot = dot
        self.badge = badge
        self.rightClick = rightClick
        self.onClick = onClick
        super.init(frame: NSRect(x: 0, y: 0, width: Config.cellSize, height: Config.cellSize))
        widthAnchor.constraint(equalToConstant: Config.cellSize).isActive = true
        heightAnchor.constraint(equalToConstant: Config.cellSize).isActive = true
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect], owner: self))
    }

    required init?(coder: NSCoder) { nil }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) {
        hovering = true
        HoverLabel.show(label(), above: self)
    }

    // A view rebuilt under a resting pointer gets no mouseEntered, and AppKit may deliver a neighbor's
    // mouseExited after this mouseEntered, so a move shows the label again when it belongs to another view.
    override func mouseMoved(with event: NSEvent) {
        if HoverLabel.owner !== self { mouseEntered(with: event) }
    }

    override func mouseExited(with event: NSEvent) {
        hovering = false
        HoverLabel.hide(from: self)
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil { HoverLabel.hide(from: self) }
    }

    override func mouseDown(with event: NSEvent) {
        HoverLabel.hide()
        onClick(self)
    }

    override func rightMouseDown(with event: NSEvent) {
        HoverLabel.hide()
        rightClick?(self)
    }

    override func draw(_ dirtyRect: NSRect) {
        if hovering {
            NSColor.labelColor.withAlphaComponent(Config.hoverAlpha).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: Config.hoverCornerRadius, yRadius: Config.hoverCornerRadius).fill()
        }
        let inset = (Config.cellSize - Config.iconSize) / 2
        let iconRect = NSRect(x: inset, y: inset + 1, width: Config.iconSize, height: Config.iconSize)
        image.draw(in: iconRect)
        if dot {
            NSColor.labelColor.withAlphaComponent(Config.dotAlpha).setFill()
            NSBezierPath(ovalIn: NSRect(x: bounds.midX - Config.dotSize / 2, y: 0, width: Config.dotSize, height: Config.dotSize)).fill()
        }
        if let badge { drawBadge(badge) }
    }

    private func drawBadge(_ text: String) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: Config.badgeFontSize, weight: .semibold), .foregroundColor: NSColor.white,
        ]
        let size = (text as NSString).size(withAttributes: attributes)
        let width = max(Config.badgeHeight, size.width + Config.badgeTextPadding)
        let rect = NSRect(x: bounds.maxX - width, y: bounds.maxY - Config.badgeHeight, width: width, height: Config.badgeHeight)
        NSColor.systemRed.setFill()
        NSBezierPath(roundedRect: rect, xRadius: Config.badgeHeight / 2, yRadius: Config.badgeHeight / 2).fill()
        (text as NSString).draw(at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2), withAttributes: attributes)
    }
}

final class SpaceView: NSView {
    private let isCurrent: Bool
    private let onClick: () -> Void

    init(number: Int?, isCurrent: Bool, icons: [IconView], onClick: @escaping () -> Void) {
        self.isCurrent = isCurrent
        self.onClick = onClick
        let isEmpty = icons.isEmpty
        super.init(frame: .zero)
        var views: [NSView] = icons
        if let number {
            let label = NSTextField(labelWithString: "\(number)")
            label.font = .monospacedDigitSystemFont(ofSize: Config.numberFontSize, weight: .semibold)
            label.textColor = isCurrent ? .labelColor : isEmpty ? .tertiaryLabelColor : .secondaryLabelColor
            views.insert(label, at: 0)
        }
        let stack = NSStackView(views: views)
        stack.spacing = Config.itemSpacing
        stack.edgeInsets = NSEdgeInsets(top: 0, left: number == nil ? Config.pillIconPadding : Config.pillNumberPadding,
                                        bottom: 0, right: isEmpty ? Config.pillNumberPadding : Config.pillIconPadding)
        stack.setHuggingPriority(.required, for: .horizontal)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            heightAnchor.constraint(equalToConstant: Config.pillHeight),
        ])
    }

    required init?(coder: NSCoder) { nil }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { onClick() }

    override func draw(_ dirtyRect: NSRect) {
        guard isCurrent else { return }
        NSColor.labelColor.withAlphaComponent(Config.currentSpaceFillAlpha).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: Config.pillCornerRadius, yRadius: Config.pillCornerRadius).fill()
    }
}

/// Names the hovered icon above the bar, the way the Dock names its icons.
enum HoverLabel {
    private(set) static weak var owner: NSView?
    private static let text: NSTextField = {
        let text = NSTextField(labelWithString: "")
        text.font = .systemFont(ofSize: Config.hoverLabelFontSize, weight: .medium)
        text.translatesAutoresizingMaskIntoConstraints = false
        return text
    }()

    private static let panel: NSPanel = {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        let background = NSVisualEffectView()
        background.material = .toolTip
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = Config.hoverLabelCornerRadius
        background.layer?.masksToBounds = true
        background.addSubview(text)
        NSLayoutConstraint.activate([
            text.centerXAnchor.constraint(equalTo: background.centerXAnchor),
            text.centerYAnchor.constraint(equalTo: background.centerYAnchor),
        ])
        panel.contentView = background
        return panel
    }()

    static func show(_ string: String, above view: NSView) {
        guard let window = view.window, let screen = window.screen else { return }
        owner = view
        text.stringValue = string
        let anchor = window.convertToScreen(view.convert(view.bounds, to: nil))
        let width = text.intrinsicContentSize.width + 2 * Config.hoverLabelPadding
        let x = min(max(anchor.midX - width / 2, screen.frame.minX), screen.frame.maxX - width)
        panel.setFrame(NSRect(x: x, y: window.frame.maxY + Config.hoverLabelGap, width: width, height: Config.hoverLabelHeight),
                       display: true)
        panel.orderFrontRegardless()
    }

    static func hide() {
        owner = nil
        panel.orderOut(nil)
    }

    static func hide(from view: NSView) {
        if owner === view { hide() }
    }
}
