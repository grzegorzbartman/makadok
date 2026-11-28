import AppKit

// Window server calls that AltTab, yabai, and AeroSpace also make. None of them needs SIP disabled or a
// permission beyond Accessibility.

typealias CGSConnectionID = UInt32
typealias CGSSpaceID = UInt64

@_silgen_name("CGSMainConnectionID")
func CGSMainConnectionID() -> CGSConnectionID

@_silgen_name("CGSCopyManagedDisplaySpaces")
func CGSCopyManagedDisplaySpaces(_ cid: CGSConnectionID) -> CFArray

@_silgen_name("CGSCopyWindowsWithOptionsAndTags")
func CGSCopyWindowsWithOptionsAndTags(_ cid: CGSConnectionID, _ owner: Int, _ spaces: CFArray, _ options: Int,
                                      _ setTags: UnsafeMutablePointer<Int>, _ clearTags: UnsafeMutablePointer<Int>) -> CFArray

@_silgen_name("_AXUIElementGetWindow") @discardableResult
func _AXUIElementGetWindow(_ element: AXUIElement, _ wid: UnsafeMutablePointer<CGWindowID>) -> AXError

@_silgen_name("GetProcessForPID") @discardableResult
func GetProcessForPID(_ pid: pid_t, _ psn: UnsafeMutablePointer<ProcessSerialNumber>) -> OSStatus

@_silgen_name("_SLPSSetFrontProcessWithOptions") @discardableResult
func _SLPSSetFrontProcessWithOptions(_ psn: UnsafeMutablePointer<ProcessSerialNumber>, _ wid: CGWindowID, _ mode: UInt32) -> CGError

@_silgen_name("SLPSPostEventRecordTo") @discardableResult
func SLPSPostEventRecordTo(_ psn: UnsafeMutablePointer<ProcessSerialNumber>, _ bytes: UnsafeMutablePointer<UInt8>) -> CGError

let cgsConnection = CGSMainConnectionID()

// Option 0x2 lists only windows that can be on screen, front to back. It leaves out minimized windows and
// the invisible windows that apps such as Safari keep around (AltTab's windowsInSpaces).
func visibleWindowIDs(in space: CGSSpaceID) -> [CGWindowID] {
    var setTags = 0
    var clearTags = 0
    return CGSCopyWindowsWithOptionsAndTags(cgsConnection, 0, [space] as CFArray, 0x2, &setTags, &clearTags) as? [CGWindowID] ?? []
}

// Fronts the process as a user action (0x200) and makes the window key. macOS then switches to the window's
// Space. The key-window record is AltTab's WindowFocusEvent: a mouse down and up aimed off content, declared
// 0xf8 bytes long in a zeroed 0x100-byte buffer because WindowServer reads past the declared length.
func frontWindow(_ wid: CGWindowID, of pid: pid_t) {
    var psn = ProcessSerialNumber()
    GetProcessForPID(pid, &psn)
    _SLPSSetFrontProcessWithOptions(&psn, wid, 0x200)
    var bytes = [UInt8](repeating: 0, count: 0x100)
    var point = CGPoint(x: 300_000, y: 300_000)
    var windowID = wid
    bytes[0x04] = 0xF8
    bytes[0x3A] = 0x10
    memcpy(&bytes[0x10], &point, MemoryLayout<CGPoint>.size)
    memcpy(&bytes[0x20], &point, MemoryLayout<CGPoint>.size)
    memcpy(&bytes[0x3C], &windowID, MemoryLayout<CGWindowID>.size)
    bytes.withUnsafeMutableBufferPointer { buffer in
        let record = buffer.baseAddress!
        record[0x08] = 0x01
        SLPSPostEventRecordTo(&psn, record)
        record[0x08] = 0x02
        SLPSPostEventRecordTo(&psn, record)
    }
}
