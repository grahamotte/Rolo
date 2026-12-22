import Cocoa

enum Keys {
    private static var keyTap: CFMachPort?
    private static var switcher: Switcher?

    static func start(switcher: Switcher) {
        self.switcher = switcher
        monitorFn(hud: switcher.hud)
        startKeyTap()
    }

    // fn is key code 63. Only its own flagsChanged events decide fn state, since arrow
    // key events also carry the fn flag. Any modifier event without fn also counts as released.
    private static func monitorFn(hud: HUD) {
        NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { event in
            let fn = event.modifierFlags.contains(.function)
            if event.keyCode == 63 && fn && Preferences.shared.fn {
                if !hud.fnHeld {
                    hud.fnHeld = true
                    if !hud.visible { hud.current = nil }
                    hud.present()
                }
            } else if !fn && hud.fnHeld {
                hud.fnHeld = false
                hud.maybeHide()
            }
        }
    }

    // fn+up / fn+down. Mac keyboards send these as Page Up / Page Down with the fn flag.
    // Both the key down and key up are swallowed so the app in front doesn't also page.
    private static let pageUp: Int64 = 116
    private static let pageDown: Int64 = 121
    private static let otherModifiers: CGEventFlags = [.maskCommand, .maskAlternate, .maskControl, .maskShift]

    private static func startKeyTap() {
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue) | CGEventMask(1 << CGEventType.keyUp.rawValue)
        keyTap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                   eventsOfInterest: mask, callback: { _, type, event, _ in
            // macOS turns a tap off if it's slow or on some user input; turn it back on
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = Keys.keyTap { CGEvent.tapEnable(tap: tap, enable: true) }
                return Unmanaged.passUnretained(event)
            }
            let code = event.getIntegerValueField(.keyboardEventKeycode)
            guard Preferences.shared.fn, code == Keys.pageUp || code == Keys.pageDown, event.flags.contains(.maskSecondaryFn),
                  event.flags.isDisjoint(with: Keys.otherModifiers) else { return Unmanaged.passUnretained(event) }
            if type == .keyDown { DispatchQueue.main.async { Keys.switcher?.cycle(code == Keys.pageUp ? -1 : 1) } }
            return nil
        }, userInfo: nil)
        guard let keyTap else { log("couldn't catch fn+up/down: no Accessibility permission"); return }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, keyTap, 0), .commonModes)
        CGEvent.tapEnable(tap: keyTap, enable: true)
        log("catching fn+up/down")
    }
}
