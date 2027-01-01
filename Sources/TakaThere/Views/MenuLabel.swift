import AppKit
import SwiftUI

/**
 * what the menu bar item shows, worked out once for the status item and the screenshots
 */
struct MenuBarLabel {
    let image: NSImage?
    let title: String?

    /**
     * the label for the current stats and display choice
     *
     * @param stats live stats
     * @param display what to show
     *
     * @returns label
     */
    @MainActor
    static func current(_ stats: Stats, display: MenuDisplay) -> MenuBarLabel {
        let time = stats.snapshot.map { stats.duration($0.summary.today) }

        // a problem always shows its symbol, the time alone would hide it
        let problem: String? =
            switch stats.state {
            case .unconfigured: "questionmark.circle"
            case .unauthorized: "exclamationmark.triangle"
            case .offline: "wifi.exclamationmark"
            case .connecting, .live: nil
            }

        let image =
            problem.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) }
            ?? Glyph.menuBar(live: stats.isLive)

        switch display {
        case .both:
            return MenuBarLabel(image: image, title: time)
        case .logo:
            return MenuBarLabel(image: image, title: nil)
        case .time:
            // without a time yet, the logo keeps the item visible
            return time == nil || problem != nil ? MenuBarLabel(image: image, title: time) : MenuBarLabel(image: nil, title: time)
        }
    }
}

/**
 * the menu bar label drawn in swiftui, for the screenshots
 */
struct MenuLabel: View {
    let label: MenuBarLabel

    var body: some View {
        HStack(spacing: 4) {
            if let image = label.image { Image(nsImage: image) }
            if let title = label.title { Text(title).monospacedDigit() }
        }
    }
}
