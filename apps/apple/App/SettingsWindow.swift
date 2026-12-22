import Cocoa
import SwiftUI

struct SettingsView: View {
    @AppStorage(Preferences.swipeKey) private var swipe = true
    @AppStorage(Preferences.fnKey) private var fn = true
    @AppStorage(Preferences.hapticsKey) private var haptics = true

    var body: some View {
        Form {
            Section {
                Toggle("Three-finger swipe up or down", isOn: $swipe)
                Toggle("Hold fn, fn+up/down to switch", isOn: $fn)
            } header: {
                Text("Open the list with")
            }
            Section {
                Toggle("Haptic click on each window while swiping", isOn: $haptics)
                    .disabled(!swipe)
            }
            Section {
                HStack {
                    Text("Rolo \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Quit Rolo") { NSApp.terminate(nil) }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize()
    }
}

final class SettingsWindow {
    private var window: NSWindow?

    func show() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            window.title = "Rolo Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
