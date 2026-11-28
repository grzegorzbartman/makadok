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
let apps = displays[0].spaces[0].apps
expect(apps.map(\.pid) == [200, 100], "apps are ordered by their oldest window")
expect(apps.last?.windows == [30, 20], "an app's windows stay front to back")
expect(displays[0].spaces[2].apps.isEmpty, "an empty Space has no apps")

exit(failures == 0 ? 0 : 1)
