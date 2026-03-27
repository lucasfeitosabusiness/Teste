import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    var notchWindowController: NotchWindowController?
    let settingsModel = SettingsModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        notchWindowController = NotchWindowController(settingsModel: settingsModel)
        notchWindowController?.showWindow(nil)

        // Hide from dock
        NSApp.setActivationPolicy(.accessory)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}
