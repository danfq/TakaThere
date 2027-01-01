import AppKit
import SwiftUI

/**
 * today's coding time in the menu bar, live from takaweb
 */
@main
struct TakaThereApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    // the menu bar item lives in the delegate, a scene is only here because swiftui needs one
    var body: some Scene {
        SwiftUI.Settings { EmptyView() }
    }
}

/**
 * sets up the menu bar item and keeps the app out of the dock
 */
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var item: StatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        item = StatusItem(stats: Stats(), preferences: Preferences())
    }
}
