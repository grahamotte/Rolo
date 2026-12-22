import Foundation

func log(_ message: @autoclosure () -> String) {
    FileHandle.standardError.write((String(format: "%.3f ", ProcessInfo.processInfo.systemUptime) + message() + "\n").data(using: .utf8)!)
}

enum Log {
    static let maxBytes = 5_000_000

    static func path(bundleIdentifier: String, home: URL) -> URL {
        let name = bundleIdentifier.hasPrefix("com.grahamotte.") ? String(bundleIdentifier.dropFirst("com.grahamotte.".count)) : bundleIdentifier
        return home.appending(path: "Library/Logs/\(name).log")
    }

    static func start(bundleIdentifier: String, home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        let url = path(bundleIdentifier: bundleIdentifier, home: home)
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        let fd = open(url.path, O_WRONLY | O_CREAT | O_APPEND | (size > maxBytes ? O_TRUNC : 0), 0o644)
        guard fd >= 0 else { return }
        dup2(fd, STDERR_FILENO)
        close(fd)
    }
}
