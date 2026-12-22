import XCTest
@testable import RoloCore

final class GestureTests: XCTestCase {
    final class Recorder: GestureHandler {
        var events: [String] = []
        func begin(_ step: Int) { events.append("begin \(step)") }
        func move(_ step: Int) { events.append("move \(step)") }
        func commit() { events.append("commit") }
        func cancel() { events.append("cancel") }
    }

    let trackpad = UnsafeMutableRawPointer(bitPattern: 1)
    let otherTrackpad = UnsafeMutableRawPointer(bitPattern: 2)
    var gesture: Gesture!
    var recorder: Recorder!

    override func setUp() {
        gesture = Gesture()
        recorder = Recorder()
        gesture.handler = recorder
    }

    func frame(_ count: Int, x: Float = 0.5, y: Float, time: Double, device: UnsafeMutableRawPointer? = nil) -> TouchFrame {
        TouchFrame(device: device ?? trackpad, count: count, x: x, y: y, time: time)
    }

    func testFlickDownMovesOneWindowAndCommitsOnLift() {
        gesture.handle(frame(3, y: 0.5, time: 0))
        gesture.handle(frame(3, y: 0.46, time: 0.05))
        gesture.handle(frame(3, y: 0.2, time: 0.1))
        gesture.handle(frame(0, y: 0, time: 0.15))

        XCTAssertEqual(recorder.events, ["begin 1", "commit"])
        XCTAssertEqual(gesture.state, .idle)
    }

    func testSwipeUpPicksThePreviousWindow() {
        gesture.handle(frame(3, y: 0.5, time: 0))
        gesture.handle(frame(3, y: 0.54, time: 0.05))

        XCTAssertEqual(recorder.events, ["begin -1"])
        XCTAssertEqual(gesture.state, .picking)
    }

    func testHoldingAndSlidingStepsAfterTheFlickTime() {
        gesture.handle(frame(3, y: 0.5, time: 0))
        gesture.handle(frame(3, y: 0.46, time: 0.05))
        gesture.handle(frame(3, y: 0.44, time: 0.1))
        gesture.handle(frame(3, y: 0.44 - 0.17, time: 0.5))
        gesture.handle(frame(3, y: 0.37, time: 0.6))

        XCTAssertEqual(recorder.events, ["begin 1", "move 1", "move 1", "move -1"])
    }

    func testSmallMovementDoesNotOpen() {
        gesture.handle(frame(3, y: 0.5, time: 0))
        gesture.handle(frame(3, y: 0.48, time: 0.05))
        gesture.handle(frame(0, y: 0, time: 0.1))

        XCTAssertEqual(recorder.events, [])
        XCTAssertEqual(gesture.state, .idle)
    }

    func testSidewaysSwipeIsIgnoredUntilFingersLift() {
        gesture.handle(frame(3, x: 0.5, y: 0.5, time: 0))
        gesture.handle(frame(3, x: 0.6, y: 0.47, time: 0.05))
        gesture.handle(frame(3, x: 0.6, y: 0.2, time: 0.1))

        XCTAssertEqual(gesture.state, .ignoring)
        XCTAssertEqual(recorder.events, [])

        gesture.handle(frame(2, y: 0.2, time: 0.15))
        XCTAssertEqual(gesture.state, .idle)
    }

    func testFourFingersAreIgnored() {
        gesture.handle(frame(4, y: 0.5, time: 0))
        gesture.handle(frame(3, y: 0.2, time: 0.1))

        XCTAssertEqual(gesture.state, .ignoring)
        XCTAssertEqual(recorder.events, [])
    }

    func testAFourthFingerCancelsAPick() {
        gesture.handle(frame(3, y: 0.5, time: 0))
        gesture.handle(frame(3, y: 0.46, time: 0.05))
        gesture.handle(frame(4, y: 0.46, time: 0.1))

        XCTAssertEqual(recorder.events, ["begin 1", "cancel"])
        XCTAssertEqual(gesture.state, .ignoring)
    }

    func testTrackingEndsWhenAFingerLifts() {
        gesture.handle(frame(3, y: 0.5, time: 0))
        gesture.handle(frame(2, y: 0.5, time: 0.05))

        XCTAssertEqual(gesture.state, .idle)
    }

    func testOtherTrackpadsAreIgnoredWhileTracking() {
        gesture.handle(frame(3, y: 0.5, time: 0))
        gesture.handle(frame(0, y: 0, time: 0.05, device: otherTrackpad))
        gesture.handle(frame(3, y: 0.46, time: 0.1))

        XCTAssertEqual(recorder.events, ["begin 1"])
    }
}
