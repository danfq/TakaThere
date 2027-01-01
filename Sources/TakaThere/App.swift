import AppKit

/**
 * today's coding time in the menu bar, live from takaweb
 * a plain appkit entry point, since swiftui's lifecycle insists on a window the menu bar item never needs
 */
@main
enum TakaThere {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()

        // the app only keeps a weak reference to its delegate
        withExtendedLifetime(delegate) {
            app.delegate = delegate
            app.run()
        }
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
