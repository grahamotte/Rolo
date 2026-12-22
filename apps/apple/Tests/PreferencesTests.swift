import XCTest
@testable import RoloCore

final class PreferencesTests: XCTestCase {
    var defaults: UserDefaults!

    override func setUp() {
        defaults = UserDefaults(suiteName: "PreferencesTests")
        defaults.removePersistentDomain(forName: "PreferencesTests")
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: "PreferencesTests")
    }

    func testEverythingIsOnUntilTurnedOff() {
        let preferences = Preferences(defaults: defaults)

        XCTAssertTrue(preferences.swipe)
        XCTAssertTrue(preferences.fn)
        XCTAssertTrue(preferences.haptics)
    }

    func testReadsEachSettingFromItsOwnKey() {
        defaults.set(false, forKey: Preferences.swipeKey)
        defaults.set(true, forKey: Preferences.fnKey)
        defaults.set(false, forKey: Preferences.hapticsKey)

        let preferences = Preferences(defaults: defaults)

        XCTAssertFalse(preferences.swipe)
        XCTAssertTrue(preferences.fn)
        XCTAssertFalse(preferences.haptics)
    }
}
