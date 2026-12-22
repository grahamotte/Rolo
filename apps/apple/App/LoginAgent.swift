import Foundation
import ServiceManagement

enum LoginAgent {
    static let label = "com.grahamotte.rolo"
    static let service = SMAppService.agent(plistName: "\(label).plist")

    static var isRunningAsAgent: Bool {
        ProcessInfo.processInfo.environment["XPC_SERVICE_NAME"] == label
    }

    static func handOff() -> Bool {
        if service.status != .enabled {
            do {
                try service.register()
            } catch {
                log("couldn't register the launch agent: \(error.localizedDescription)")
            }
        }
        switch service.status {
        case .enabled:
            log("launch agent enabled; handing off to launchd")
            kickstart()
            return true
        case .requiresApproval:
            log("launch agent needs approval in System Settings > General > Login Items; running until logout")
            SMAppService.openSystemSettingsLoginItems()
            return false
        default:
            log("launch agent status \(service.status.rawValue); running until logout")
            return false
        }
    }

    private static func kickstart() {
        let launchctl = Process()
        launchctl.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        launchctl.arguments = ["kickstart", "gui/\(getuid())/\(label)"]
        do {
            try launchctl.run()
            launchctl.waitUntilExit()
        } catch {
            log("couldn't start the launch agent: \(error.localizedDescription)")
        }
    }

    static func unregister() {
        do {
            try service.unregister()
            print("Unregistered \(label)")
        } catch {
            print("Couldn't unregister \(label): \(error.localizedDescription)")
        }
    }
}
