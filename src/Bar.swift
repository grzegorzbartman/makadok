import AppKit

struct BarModel: Equatable {
    let display: Display
    let frontmost: pid_t?
    let badges: [String: String]
    let launcherHasBadge: Bool
}

final class Bar {
    let screen: NSScreen
    private let panel: NSPanel
    private let row = NSStackView()
    private let appsButton = IconView(image: NSWorkspace.shared.icon(forFile: Config.appsApp.path), toolTip: "Apps") { _ in
        NSWorkspace.shared.openApplication(at: Config.appsApp, configuration: NSWorkspace.OpenConfiguration())
    }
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
        row.setViews([
            statsView,
            IconView(image: NSImage(named: NSImage.trashEmptyName)!, toolTip: "Trash") { _ in NSWorkspace.shared.open(trash) },
            IconView(image: NSWorkspace.shared.icon(forFile: Config.missionControlApp.path), toolTip: "Mission Control") { _ in
                NSWorkspace.shared.openApplication(at: Config.missionControlApp, configuration: NSWorkspace.OpenConfiguration())
            },
        ], in: .trailing)
        row.setCustomSpacing(Config.groupSpacing * 2, after: statsView)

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
    }

    func close() { panel.close() }

    func showStats(_ stats: [Stat]) { statsView.show(stats) }

    func show(_ model: BarModel) {
        guard model != shown else { return }
        shown = model
        let favorites = NSImage(systemSymbolName: Config.favoritesSymbol, accessibilityDescription: "Favorites")!
            .withSymbolConfiguration(.init(pointSize: Config.favoritesSymbolSize, weight: .medium)
                .applying(.init(hierarchicalColor: .labelColor)))!
        let favoritesButton = IconView(image: favorites, toolTip: { "Favorites" }, badge: model.launcherHasBadge ? "" : nil) { [unowned controller] view in
            controller.showLaunchers(from: view)
        }
        let separator = NSBox()
        separator.boxType = .separator
        separator.widthAnchor.constraint(equalToConstant: 1).isActive = true
        separator.heightAnchor.constraint(equalToConstant: Config.separatorHeight).isActive = true
        let spaces = model.display.spaces.map { spaceView($0, model) }
        row.setViews([appsButton, favoritesButton, separator] + spaces, in: .leading)
        row.setCustomSpacing(Config.groupSpacing, after: favoritesButton)
        row.setCustomSpacing(Config.groupSpacing, after: separator)
        spaces.forEach { row.setCustomSpacing(Config.spaceSpacing, after: $0) }
    }

    private func spaceView(_ space: Space, _ model: BarModel) -> SpaceView {
        let isCurrent = space.id == model.display.current
        let focused = isCurrent ? space.windows.first { $0.pid == model.frontmost } : nil
        let ordered = space.icons
        let icons = ordered.enumerated().map { index, window in
            let name = Apps.name(window.pid)
            let isFirstOfApp = index == 0 || ordered[index - 1].pid != window.pid
            return IconView(image: NSRunningApplication(processIdentifier: window.pid)?.icon ?? NSImage(),
                            toolTip: { Windows.title(window).map { "\(name): \($0)" } ?? name },
                            dot: window == focused, badge: isFirstOfApp ? model.badges[name] : nil,
                            menu: { [unowned controller] in controller.menu(for: window, in: space) }) { [unowned controller] _ in
                controller.focus(window)
            }
        }
        return SpaceView(number: space.desktop, isCurrent: isCurrent, icons: icons) { [unowned controller] in
            controller.switchTo(space)
        }
    }
}

final class IconView: NSView, NSViewToolTipOwner {
    private let image: NSImage
    private let toolTipText: () -> String
    private let dot: Bool
    private let badge: String?
    private let onClick: (NSView) -> Void
    private let contextMenu: (() -> NSMenu)?
    private var hovering = false { didSet { needsDisplay = true } }

    convenience init(image: NSImage, toolTip: String, onClick: @escaping (NSView) -> Void) {
        self.init(image: image, toolTip: { toolTip }, onClick: onClick)
    }

    init(image: NSImage, toolTip: @escaping () -> String, dot: Bool = false, badge: String? = nil,
         menu: (() -> NSMenu)? = nil, onClick: @escaping (NSView) -> Void) {
        self.image = image
        self.toolTipText = toolTip
        self.dot = dot
        self.badge = badge
        self.contextMenu = menu
        self.onClick = onClick
        super.init(frame: NSRect(x: 0, y: 0, width: Config.cellSize, height: Config.cellSize))
        addToolTip(bounds, owner: self, userData: nil)
        widthAnchor.constraint(equalToConstant: Config.cellSize).isActive = true
        heightAnchor.constraint(equalToConstant: Config.cellSize).isActive = true
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    required init?(coder: NSCoder) { nil }

    func view(_ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint, userData data: UnsafeMutableRawPointer?) -> String {
        toolTipText()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }
    override func mouseDown(with event: NSEvent) { onClick(self) }

    override func rightMouseDown(with event: NSEvent) {
        guard let menu = contextMenu?() else { return }
        NSMenu.popUpContextMenu(menu, with: event, for: self)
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
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            heightAnchor.constraint(equalToConstant: Config.pillHeight),
        ])
        setContentHuggingPriority(.required, for: .horizontal)
        toolTip = number.map { "Desktop \($0)" } ?? "Full Screen"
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
