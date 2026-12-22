import XCTest
@testable import RoloCore

final class WinTests: XCTestCase {
    func window(_ id: UInt32, pid: pid_t, title: String? = nil) -> Win {
        Win(id: id, pid: pid, frame: .zero, title: title)
    }

    func testSingleWindowsUseTheAppName() {
        let names = Win.names([window(1, pid: 10), window(2, pid: 20)]) { $0 == 10 ? "Safari" : "Mail" }

        XCTAssertEqual(names, [1: Win.Name(app: "Safari", detail: nil), 2: Win.Name(app: "Mail", detail: nil)])
    }

    func testRepeatsUseTheTitleOrANumberByWindowID() {
        let windows = [window(1, pid: 10, title: "Docs"), window(2, pid: 10), window(3, pid: 10, title: ""), window(4, pid: 20)]

        let names = Win.names(windows) { $0 == 10 ? "Safari" : "Mail" }

        XCTAssertEqual(names, [
            1: Win.Name(app: "Safari", detail: "Docs"),
            2: Win.Name(app: "Safari", detail: "2"),
            3: Win.Name(app: "Safari", detail: "3"),
            4: Win.Name(app: "Mail", detail: nil),
        ])
    }
}
