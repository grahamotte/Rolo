// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Rolo",
    platforms: [.macOS(.v15)],
    targets: [
        .target(
            name: "RoloCore",
            path: "App",
            exclude: ["Assets.xcassets", "DebugHooks.swift", "HUD.swift", "Keys.swift", "LoginAgent.swift", "MenuBar.swift", "Rolo-Bridging-Header.h", "RoloMain.swift", "SettingsWindow.swift", "Switcher.swift", "Trackpads.swift", "Windows.swift"],
            sources: ["DebugCommand.swift", "Gesture.swift", "Log.swift", "Preferences.swift", "Rolodex.swift", "Tuning.swift", "Win.swift"],
            swiftSettings: [.define("APP_DEV"), .swiftLanguageMode(.v5)],
        ),
        .testTarget(
            name: "RoloCoreTests",
            dependencies: ["RoloCore"],
            path: "Tests",
            exclude: ["Package.swift"],
            swiftSettings: [.swiftLanguageMode(.v5)],
        ),
    ]
)
