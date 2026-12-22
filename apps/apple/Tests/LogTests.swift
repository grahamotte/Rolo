import XCTest
@testable import RoloCore

final class LogTests: XCTestCase {
    let home = URL(filePath: "/Users/someone")

    func testInstalledAppLogsToRoloLog() {
        XCTAssertEqual(Log.path(bundleIdentifier: "com.grahamotte.rolo", home: home).path, "/Users/someone/Library/Logs/rolo.log")
    }

    func testDebugBuildsLogBesideIt() {
        XCTAssertEqual(Log.path(bundleIdentifier: "com.grahamotte.rolo.debug.mr-1", home: home).path, "/Users/someone/Library/Logs/rolo.debug.mr-1.log")
    }

    func testOtherBundleIdentifiersKeepTheirName() {
        XCTAssertEqual(Log.path(bundleIdentifier: "org.example.app", home: home).path, "/Users/someone/Library/Logs/org.example.app.log")
    }
}
