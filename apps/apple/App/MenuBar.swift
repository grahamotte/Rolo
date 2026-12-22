import Cocoa

final class MenuBar: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let settings: SettingsWindow

    init(settings: SettingsWindow) {
        self.settings = settings
        super.init()
        item.button?.image = NSImage(systemSymbolName: "rectangle.stack", accessibilityDescription: "Rolo")
        let menu = NSMenu()
        let open = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        open.target = self
        menu.addItem(open)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Rolo", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
    }

    @objc private func openSettings() {
        settings.show()
    }
}
