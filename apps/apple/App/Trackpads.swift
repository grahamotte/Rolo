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
        DispatchQueue.main.async { if Preferences.shared.swipe { Trackpads.gesture?.handle(frame) } }
        return 0
    }

    // The device list owns the devices: keep it alive for as long as we listen to them
    private static var deviceList: CFArray?
    private static var devices: [MTDeviceRef] = []
    private static var actuators: [CFTypeRef] = []

    static func start() {
        for device in devices { MTUnregisterContactFrameCallback(device, callback); _ = MTDeviceStop(device) }
        for actuator in actuators { _ = MTActuatorClose(actuator) }
        let list = MTDeviceCreateList().takeRetainedValue()
        deviceList = list
        devices = (0..<CFArrayGetCount(list)).compactMap { CFArrayGetValueAtIndex(list, $0).map { UnsafeMutableRawPointer(mutating: $0) } }
        let started = devices.map { device -> Int32 in MTRegisterContactFrameCallback(device, callback); return MTDeviceStart(device, 0) }
        actuators = devices.compactMap { device in
            var id: UInt64 = 0
            guard MTDeviceGetDeviceID(device, &id) == 0, let actuator = MTActuatorCreateFromDeviceID(id), MTActuatorOpen(actuator) == 0 else { return nil }
            return actuator
        }
        gesture?.state = .idle
        log("listening to \(devices.count) trackpad(s), start results \(started), \(actuators.count) with haptics")
    }

    static func tick() {
        guard Preferences.shared.haptics else { return }
        for actuator in actuators { _ = MTActuatorActuate(actuator, Tuning.stepHaptic, 0, 0, 0) }
    }
}
