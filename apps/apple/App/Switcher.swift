import Cocoa

// Picks windows (swipe) and switches to them (swipe end, fn+up/down)
final class Switcher: GestureHandler {
    let hud: HUD
    var last: (id: CGWindowID, at: CFTimeInterval)?

    init(hud: HUD) {
        self.hud = hud
    }

    // Where a new pick or switch starts: the window just switched to, else the focused one
    func origin(in windows: [Win]) -> CGWindowID? {
        if let last, CACurrentMediaTime() - last.at < Tuning.chainTime, windows.contains(where: { $0.id == last.id }) { return last.id }
        return Windows.focusedID(in: windows)
    }

    func switchTo(_ id: CGWindowID, in windows: [Win]) {
        last = (id, CACurrentMediaTime())
        guard let window = windows.first(where: { $0.id == id }), id != Windows.focusedID(in: windows) else { return }
        Windows.activate(window)
    }

    // Swipe: open the list with the first step already taken
    func begin(_ step: Int) {
        let windows = Windows.ordered()
        guard let origin = origin(in: windows) else { return }
        hud.picking = true
        hud.current = origin
        hud.present() // opens with the starting window in the middle...
        hud.current = Rolodex.neighbor(of: origin, step, in: windows.map(\.id))
        hud.render() // ...and slides to the first pick
        if hud.current != origin { Trackpads.tick() }
        log("pick \(origin) -> \(hud.current!)")
    }

    func move(_ step: Int) {
        guard hud.picking, let current = hud.current else { return }
        let windows = Windows.ordered()
        guard !windows.isEmpty else { return }
        let next = Rolodex.neighbor(of: current, step, in: windows.map(\.id))
        hud.current = next
        hud.render()
        if next != current { Trackpads.tick() }
        log("pick -> \(next)")
    }

    // Fingers lifted: close the list first, then switch
    func commit() {
        guard hud.picking else { return }
        let picked = hud.current
        hud.picking = false; hud.holdUntil = 0; hud.maybeHide()
        if let id = picked { switchTo(id, in: Windows.ordered()); log("switch \(id)") }
    }

    func cancel() {
        guard hud.picking else { return }
        hud.picking = false; hud.holdUntil = 0; hud.maybeHide()
        log("cancel")
    }

    // fn+up/down
    func cycle(_ step: Int) {
        let windows = Windows.ordered()
        let ids = windows.map(\.id)
        guard let origin = (hud.visible ? hud.current.flatMap { ids.contains($0) ? $0 : nil } : nil) ?? origin(in: windows) else { return }
        let target = ids.count > 1 ? Rolodex.neighbor(of: origin, step, in: ids) : origin
        if !hud.visible { hud.current = origin; hud.holdUntil = CACurrentMediaTime() + Tuning.minShow; hud.present() }
        hud.current = target
        hud.holdUntil = CACurrentMediaTime() + Tuning.minShow
        hud.present()
        DispatchQueue.main.asyncAfter(deadline: .now() + Tuning.minShow + 0.005) { [hud] in hud.maybeHide() }
        log("fn \(step > 0 ? "down" : "up") \(origin) -> \(target)")
        if target != origin { switchTo(target, in: windows) }
    }

    // Preview the list without switching anything (for tuning the look): shows it for 3s
    // and slides one step after 1s, writing before/after PNGs to the folder if given.
    func preview(snapshotsIn folder: String?) {
        let windows = Windows.ordered()
        guard let origin = origin(in: windows) else { return }
        hud.current = origin
        hud.holdUntil = CACurrentMediaTime() + 3
        hud.present()
        if let folder { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [hud] in hud.snapshot("\(folder)/preview-1.png") } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [hud] in
            hud.current = Rolodex.neighbor(of: origin, 1, in: windows.map(\.id)); hud.render()
            log("preview \(origin) -> \(hud.current!) of \(windows.map(\.id))")
        }
        if let folder { DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [hud] in hud.snapshot("\(folder)/preview-2.png") } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.05) { [hud] in hud.maybeHide() }
    }
}
