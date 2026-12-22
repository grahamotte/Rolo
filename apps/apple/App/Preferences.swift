import Foundation

struct Preferences {
    static let swipeKey = "swipe"
    static let fnKey = "fn"
    static let hapticsKey = "haptics"

    static let shared = Preferences(defaults: .standard)

    let defaults: UserDefaults

    var swipe: Bool { flag(Preferences.swipeKey) }
    var fn: Bool { flag(Preferences.fnKey) }
    var haptics: Bool { flag(Preferences.hapticsKey) }

    private func flag(_ key: String) -> Bool {
        defaults.object(forKey: key) as? Bool ?? true
    }
}
