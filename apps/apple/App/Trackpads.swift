import Foundation

// Raw trackpad touches from the private MultitouchSupport framework, so lifting is seen immediately
enum Trackpads {
    static var gesture: Gesture?

    // Called on MultitouchSupport's thread for every frame from every trackpad
    private static let callback: MTContactCallbackFunction = { device, touches, count, timestamp, _ in
        var fingers = 0, x: Float = 0, y: Float = 0
        if let touches {
            for i in 0..<Int(count) {
                let touch = touches[i]
                guard touch.state == Int32(MTTouchStateMakeTouch) || touch.state == Int32(MTTouchStateTouching) else { continue }
                fingers += 1; x += touch.normalized.position.x; y += touch.normalized.position.y
            }
        }
        if fingers > 0 { x /= Float(fingers); y /= Float(fingers) }
        let frame = TouchFrame(device: device, count: fingers, x: x, y: y, time: timestamp)
        DispatchQueue.main.async { Trackpads.gesture?.handle(frame) }
        return 0
    }

    // The device list owns the devices: keep it alive for as long as we listen to them
    private static var deviceList: CFArray?
    private static var devices: [MTDeviceRef] = []

    static func start() {
        for device in devices { MTUnregisterContactFrameCallback(device, callback); _ = MTDeviceStop(device) }
        let list = MTDeviceCreateList().takeRetainedValue()
        deviceList = list
        devices = (0..<CFArrayGetCount(list)).compactMap { CFArrayGetValueAtIndex(list, $0).map { UnsafeMutableRawPointer(mutating: $0) } }
        let started = devices.map { device -> Int32 in MTRegisterContactFrameCallback(device, callback); return MTDeviceStart(device, 0) }
        gesture?.state = .idle
        log("listening to \(devices.count) trackpad(s), start results \(started)")
    }
}
