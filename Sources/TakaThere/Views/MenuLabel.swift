import SwiftUI

/**
 * what sits in the menu bar, the logo's T and today's time
 */
struct MenuLabel: View {
    let stats: Stats

    /**
     * a warning symbol when something is off, nil shows the T
     */
    private var problem: String? {
        switch stats.state {
        case .unconfigured: "questionmark.circle"
        case .unauthorized: "exclamationmark.triangle"
        case .offline: "wifi.exclamationmark"
        case .connecting, .live: nil
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            if let problem {
                Image(systemName: problem)
            } else {
                Image(nsImage: Glyph.menuBar(live: stats.isLive))
            }

            if let snapshot = stats.snapshot {
                Text(stats.duration(snapshot.summary.today))
                    .monospacedDigit()
            }
        }
    }
}
