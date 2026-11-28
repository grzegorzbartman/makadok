import AppKit

var failures = 0

func expect(_ condition: Bool, _ name: String) {
    print("\(condition ? "ok  " : "FAIL") \(name)")
    if !condition { failures += 1 }
}

func log(_ message: String) {}

let raw: [[String: Any]] = [
    ["Display Identifier": "A", "Current Space": ["ManagedSpaceID": NSNumber(value: 2)],
     "Spaces": [["ManagedSpaceID": NSNumber(value: 1), "type": 0],
                ["ManagedSpaceID": NSNumber(value: 9), "type": 4],
                ["ManagedSpaceID": NSNumber(value: 2), "type": 0]]],
    ["Display Identifier": "B", "Current Space": ["ManagedSpaceID": NSNumber(value: 5)],
     "Spaces": [["ManagedSpaceID": NSNumber(value: 5), "type": 0]]],
]
let windowsBySpace: [CGSSpaceID: [SpaceWindow]] = [
    1: [SpaceWindow(id: 30, pid: 100), SpaceWindow(id: 10, pid: 200), SpaceWindow(id: 20, pid: 100)],
    9: [SpaceWindow(id: 40, pid: 300)],
]
let displays = Spaces.displays(raw) { windowsBySpace[$0] ?? [] }

expect(displays.map(\.uuid) == ["A", "B"], "displays keep their order")
expect(displays.map(\.current) == [2, 5], "current Space per display")
expect(displays[0].spaces.map(\.desktop) == [1, nil, 2], "a fullscreen Space has no desktop number")
expect(displays[1].spaces.map(\.desktop) == [3], "desktop numbers continue across displays")
let icons = displays[0].spaces[0].windowsByApp
expect(icons.map(\.pid) == [200, 100, 100], "one icon per window, apps ordered by their oldest window")
expect(icons.map(\.id) == [10, 20, 30], "an app's windows are ordered by when they opened")
expect(displays[0].spaces[2].windowsByApp.isEmpty, "an empty Space has no icons")

let content = NSView(frame: NSRect(x: 0, y: 0, width: 1470, height: Config.barHeight))
let row = NSStackView()
row.translatesAutoresizingMaskIntoConstraints = false
content.addSubview(row)
NSLayoutConstraint.activate([
    row.leadingAnchor.constraint(equalTo: content.leadingAnchor), row.trailingAnchor.constraint(equalTo: content.trailingAnchor),
    row.topAnchor.constraint(equalTo: content.topAnchor), row.bottomAnchor.constraint(equalTo: content.bottomAnchor),
])
let spaceViews = [3, 0].map { count in
    SpaceView(number: 1, isCurrent: count > 0, icons: (0..<count).map { _ in IconView(image: NSImage(), toolTip: { "" }) { _ in } }) {}
}
let stats = StatsView()
stats.show(Stats.read())
row.setViews(spaceViews, in: .leading)
row.setViews([stats], in: .trailing)
content.layoutSubtreeIfNeeded()
expect(spaceViews[0].frame.width < 4 * Config.cellSize, "a Space group is as wide as its icons, not stretched")
expect(spaceViews[1].frame.minX < content.bounds.midX, "the next Space group stays on the left")
expect(stats.frame.maxX == content.bounds.maxX, "the stats sit at the right edge")

exit(failures == 0 ? 0 : 1)
