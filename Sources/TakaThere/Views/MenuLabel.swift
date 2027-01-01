import SwiftUI

/**
 * what sits in the menu bar, an icon and today's time
 */
struct MenuLabel: View {
    let stats: Stats

    private var icon: String {
        switch stats.state {
        case .unconfigured: "clock.badge.questionmark"
        case .unauthorized: "exclamationmark.triangle"
        case .offline: "clock.badge.exclamationmark"
        case .connecting, .live: stats.isLive ? "bolt.fill" : "clock"
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)

            if let snapshot = stats.snapshot {
                Text(stats.duration(snapshot.summary.today))
                    .monospacedDigit()
            }
        }
    }
}
