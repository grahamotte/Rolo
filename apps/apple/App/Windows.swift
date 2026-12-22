import Cocoa

// Private SkyLight calls to know which desktop is current. During a desktop switch
// animation both desktops' windows count as on-screen; the current space only flips
// once the animation lands, so filtering by it avoids a flash of mixed windows.
@_silgen_name("SLSMainConnectionID") func SLSMainConnectionID() -> Int32
@_silgen_name("SLSCopyManagedDisplaySpaces") func SLSCopyManagedDisplaySpaces(_ cid: Int32) -> CFArray
@_silgen_name("SLSCopySpacesForWindows") func SLSCopySpacesForWindows(_ cid: Int32, _ mask: Int32, _ wids: CFArray) -> CFArray
@_silgen_name("SLSGetActiveSpace") func SLSGetActiveSpace(_ cid: Int32) -> Int
@_silgen_name("SLSMoveWindowsToManagedSpace") func SLSMoveWindowsToManagedSpace(_ cid: Int32, _ wids: CFArray, _ space: Int)

// Private calls (as used by AltTab) to activate an app on a specific window. Activating
// the app alone lets macOS jump to whichever desktop it thinks the app's main window is on.
@_silgen_name("_SLPSSetFrontProcessWithOptions")
func _SLPSSetFrontProcessWithOptions(_ psn: inout ProcessSerialNumber, _ wid: CGWindowID, _ mode: UInt32) -> CGError
@_silgen_name("SLPSPostEventRecordTo")
func SLPSPostEventRecordTo(_ psn: inout ProcessSerialNumber, _ bytes: inout UInt8) -> CGError
@_silgen_name("GetProcessForPID") // deprecated, and hidden from Swift
func getProcessForPID(_ pid: pid_t, _ psn: inout ProcessSerialNumber) -> OSStatus
@_silgen_name("_AXUIElementGetWindow")
func _AXUIElementGetWindow(_ element: AXUIElement, _ id: UnsafeMutablePointer<CGWindowID>) -> AXError

enum Windows {
    static let connection = SLSMainConnectionID()

    static func currentSpaces() -> Set<Int> {
        Set((SLSCopyManagedDisplaySpaces(connection) as? [[String: Any]] ?? []).compactMap {
            ($0["Current Space"] as? [String: Any])?["id64"] as? Int
        })
    }

    // Normal windows on the current desktop, front to back
    static func stack() -> [Win] {
        let spaces = currentSpaces()
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return info.compactMap { item -> Win? in
            guard (item[kCGWindowLayer as String] as? Int) == 0,
                  (item[kCGWindowAlpha as String] as? Double ?? 0) > 0,
                  let id = item[kCGWindowNumber as String] as? CGWindowID,
                  let pid = item[kCGWindowOwnerPID as String] as? pid_t,
                  let bounds = item[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds),
                  frame.width > 50, frame.height > 50,
                  spaces.isEmpty || !spaces.isDisjoint(with: SLSCopySpacesForWindows(connection, 7, [id] as CFArray) as? [Int] ?? [])
            else { return nil }
            return Win(id: id, pid: pid, frame: frame, title: item[kCGWindowName as String] as? String)
        }
    }

    // Windows in cycle order: by window id, so the order stays put as focus changes
    static func ordered() -> [Win] { stack().sorted { $0.id < $1.id } }

    static func axWindowID(_ window: AXUIElement) -> CGWindowID? {
        var id: CGWindowID = 0
        return _AXUIElementGetWindow(window, &id) == .success ? id : nil
    }

    // The focused window, which isn't always first in the on-screen list
    static func focusedID(in windows: [Win]) -> CGWindowID? {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier else { return windows.first?.id }
        var value: CFTypeRef?
        if AXUIElementCopyAttributeValue(AXUIElementCreateApplication(pid), kAXFocusedWindowAttribute as CFString, &value) == .success,
           let window = value, let id = axWindowID(window as! AXUIElement), windows.contains(where: { $0.id == id }) {
            return id
        }
        return windows.first { $0.pid == pid }?.id ?? windows.first?.id
    }

    static func activate(_ target: Win) {
        var psn = ProcessSerialNumber()
        _ = getProcessForPID(target.pid, &psn)
        _ = _SLPSSetFrontProcessWithOptions(&psn, target.id, 0x200) // userGenerated

        // Make the target the key window by posting the synthetic event WindowServer uses
        var bytes = [UInt8](repeating: 0, count: 0xf8)
        bytes[0x04] = 0xf8
        bytes[0x3a] = 0x10
        withUnsafeBytes(of: target.id) { for (k, b) in $0.enumerated() { bytes[0x3c + k] = b } }
        for k in 0x20..<0x30 { bytes[k] = 0xff }
        bytes[0x08] = 0x01
        _ = SLPSPostEventRecordTo(&psn, &bytes[0])
        bytes[0x08] = 0x02
        _ = SLPSPostEventRecordTo(&psn, &bytes[0])

        // Raise it above the app's other windows
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(AXUIElementCreateApplication(target.pid), kAXWindowsAttribute as CFString, &value)
        if let window = (value as? [AXUIElement] ?? []).first(where: { axWindowID($0) == target.id }) {
            AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        }
    }
}
