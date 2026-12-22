import Cocoa

@main
enum RoloMain {
    static func main() {
        if CommandLine.arguments.contains("--unregister") {
            LoginAgent.unregister()
            return
        }
        let bundleIdentifier = Bundle.main.bundleIdentifier ?? LoginAgent.label
        Log.start(bundleIdentifier: bundleIdentifier)
        #if !APP_DEV
        if !LoginAgent.isRunningAsAgent && LoginAgent.handOff() { return }
        #endif
        Rolo(bundleIdentifier: bundleIdentifier).run()
    }
}

final class Rolo {
    let bundleIdentifier: String
    let app = NSApplication.shared
    let hud = HUD()
    let gesture = Gesture()
    let switcher: Switcher

    init(bundleIdentifier: String) {
        self.bundleIdentifier = bundleIdentifier
        switcher = Switcher(hud: hud)
        gesture.handler = switcher
    }

    func run() {
        app.setActivationPolicy(.accessory)
        for running in NSWorkspace.shared.runningApplications where running.activationPolicy == .regular { _ = hud.appInfo(running.processIdentifier) }
        hud.render(front: false) // warm up views, fonts and icons so the first open is fast

        let trusted = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
        log("started \(bundleIdentifier); accessibility \(trusted ? "granted" : "NOT granted, switching won't work until it is")")
        Trackpads.gesture = gesture
        Trackpads.start()
        Keys.start(switcher: switcher)
        observePreview()
        observeWorkspace()
        #if APP_DEV
        DebugHooks.install { [switcher] name, arguments in
            guard name == "preview" else { throw DebugHooks.Failure("unknown command \(name)") }
            switcher.preview(snapshotsIn: arguments.first)
        }
        #endif
        app.run()
    }

    // Preview the list without switching anything. Post <bundle id>.preview, optionally with
    // a folder as its object to write before/after PNGs of the list there.
    private func observePreview() {
        DistributedNotificationCenter.default().addObserver(forName: .init("\(bundleIdentifier).preview"), object: nil, queue: .main) { [switcher] note in
            switcher.preview(snapshotsIn: note.object as? String)
        }
    }

    private func observeWorkspace() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [hud, gesture, switcher] _ in
            if hud.picking { gesture.state = .ignoring; switcher.cancel() }
            guard hud.visible else { return }
            hud.current = nil // new desktop, new list: select that desktop's focused window
            hud.render()
        }
        center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [hud] _ in
            if hud.visible && hud.current == nil { hud.render() }
        }
        center.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [hud] note in
            if let running = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication, running.activationPolicy == .regular {
                _ = hud.appInfo(running.processIdentifier)
            }
        }
        center.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [hud] note in
            if let pid = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.processIdentifier {
                hud.apps[pid] = nil
            }
        }
        // Trackpads stop sending touches after sleep, and a Magic Trackpad can come and go
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in Trackpads.start() }
        center.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { _ in Trackpads.start() }
    }
}
