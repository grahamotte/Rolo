import Foundation

struct TouchFrame {
    let device: UnsafeMutableRawPointer?
    let count: Int
    let x: Float
    let y: Float
    let time: Double
}

protocol GestureHandler: AnyObject {
    func begin(_ step: Int)
    func move(_ step: Int)
    func commit()
    func cancel()
}

// Three-finger vertical swipes, from raw touch frames
final class Gesture {
    enum State { case idle, tracking, picking, ignoring }

    weak var handler: GestureHandler?
    var state = State.idle
    private var device: UnsafeMutableRawPointer?
    private var startX: Float = 0
    private var startY: Float = 0
    private var refY: Float = 0 // where the next step is measured from
    private var openedAt: Double = 0

    func handle(_ frame: TouchFrame) {
        if state != .idle && frame.device != device { return } // stick to the trackpad that started it
        switch state {
        case .idle:
            if frame.count == 3 {
                state = .tracking; device = frame.device; startX = frame.x; startY = frame.y
            } else if frame.count > 3 {
                state = .ignoring; device = frame.device
            }
        case .ignoring:
            // A 4+ finger gesture or a sideways (desktop) swipe: wait for the fingers to come off
            if frame.count < 3 { state = .idle }
        case .tracking:
            if frame.count != 3 { state = frame.count > 3 ? .ignoring : .idle; return }
            let dx = frame.x - startX, dy = frame.y - startY
            if abs(dx) >= Tuning.openDistance && abs(dx) > abs(dy) { state = .ignoring; log("sideways, ignoring"); return }
            if abs(dy) >= Tuning.openDistance {
                state = .picking; openedAt = frame.time; refY = frame.y
                handler?.begin(dy < 0 ? 1 : -1) // down = next, up = previous
            }
        case .picking:
            if frame.count < 3 { state = .idle; handler?.commit(); return }
            if frame.count > 3 { state = .ignoring; handler?.cancel(); return }
            if frame.time - openedAt < Tuning.flickTime { refY = frame.y; return }
            while frame.y - refY <= -Tuning.stepDistance { refY -= Tuning.stepDistance; handler?.move(1) }
            while frame.y - refY >= Tuning.stepDistance { refY += Tuning.stepDistance; handler?.move(-1) }
        }
    }
}
