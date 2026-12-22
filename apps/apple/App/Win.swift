import CoreGraphics
import Foundation

struct Win: Equatable {
    let id: CGWindowID
    let pid: pid_t
    let frame: CGRect
    let title: String?

    // Display names: app name; repeats disambiguated by title or a number (by window id,
    // so a window keeps its number)
    static func names(_ byID: [Win], appName: (pid_t) -> String) -> [CGWindowID: String] {
        var seen: [pid_t: Int] = [:]
        var out: [CGWindowID: String] = [:]
        let counts = Dictionary(byID.map { ($0.pid, 1) }, uniquingKeysWith: +)
        for window in byID {
            var name = appName(window.pid)
            if counts[window.pid, default: 0] > 1 {
                seen[window.pid, default: 0] += 1
                if let title = window.title, !title.isEmpty { name += " — \(title)" } else { name += " \(seen[window.pid, default: 0])" }
            }
            out[window.id] = name
        }
        return out
    }
}
