import AppKit
import SwiftUI

/**
 * today's coding time in the menu bar, live from takaweb
 */
@main
struct TakaThereApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var stats = Stats()

    var body: some Scene {
        MenuBarExtra {
            StatsView()
                .environment(stats)
        } label: {
            MenuLabel(stats: stats)
        }
        .menuBarExtraStyle(.window)
    }
}

/**
 * keeps the app out of the dock, even when run without its bundle
 */
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
