import SwiftUI

/**
 * the popover under the menu bar item
 */
struct StatsView: View {
    @Environment(Stats.self) private var stats
    @State private var editing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if editing || stats.state == .unconfigured {
                SettingsForm { editing = false }
            } else {
                notice

                if let snapshot = stats.snapshot {
                    if snapshot.empty {
                        Text("No coding time yet. Go write some code!")
                            .foregroundStyle(.secondary)
                    } else {
                        content(snapshot)
                    }
                } else if stats.state == .connecting {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Connecting to TakaWeb…").foregroundStyle(.secondary)
                    }
                }
            }

            Divider()

            footer
        }
        .padding(14)
        .frame(width: 300)
    }

    /**
     * why the numbers may be stale or missing
     */
    @ViewBuilder
    private var notice: some View {
        switch stats.state {
        case .unauthorized:
            Label("TakaWeb refused the token. Check it is a read token that was not revoked.", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.callout)
        case .offline(let reason):
            Label("\(reason). Retrying…", systemImage: "wifi.exclamationmark")
                .foregroundStyle(.orange)
                .font(.callout)
        default:
            EmptyView()
        }
    }

    /**
     * every stat, once a snapshot arrived
     *
     * @param snapshot latest snapshot
     */
    @ViewBuilder
    private func content(_ snapshot: Snapshot) -> some View {
        let summary = snapshot.summary
        let week = snapshot.ranges.week.activity
        // fall back to the week on days without coding yet
        let period = summary.today > 0 ? snapshot.ranges.today : snapshot.ranges.week
        let scope = summary.today > 0 ? "today" : "this week"

        VStack(alignment: .leading, spacing: 2) {
            Text("Today").font(.caption).foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline) {
                Text(stats.duration(summary.today))
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .monospacedDigit()

                Spacer()

                if let change = Format.change(summary.today, summary.yesterday) {
                    Text("\(change) vs yesterday")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            activity(snapshot.latest)
        }

        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
            GridRow {
                Tile(title: "Yesterday", value: stats.duration(summary.yesterday))
                Tile(title: "This week", value: stats.duration(week.total), detail: Format.change(week.total, week.previous))
            }
            GridRow {
                Tile(title: "Streak", value: summary.streak == 1 ? "1 day" : "\(summary.streak) days", detail: "best \(summary.bestStreak)")
                Tile(title: "Daily average", value: stats.duration(summary.average))
            }
        }

        Ranking(title: "Projects \(scope)", items: period.breakdown.project, sensitive: true)
        Ranking(title: "Languages \(scope)", items: period.breakdown.language, sensitive: false)
    }

    /**
     * what is being worked on right now, or when it last was
     *
     * @param latest most recent log
     */
    @ViewBuilder
    private func activity(_ latest: Latest?) -> some View {
        if let latest {
            HStack(spacing: 6) {
                Circle()
                    .fill(stats.isLive ? .green : .secondary)
                    .frame(width: 7, height: 7)

                if stats.isLive {
                    Text("Coding now")
                    Text(latest.project).sensitive(stats.settings.hideNames)
                    Text(latest.language).foregroundStyle(.secondary)
                } else {
                    Text("Last coded")
                    Text(Date(timeIntervalSince1970: latest.end / 1000), format: .relative(presentation: .named))
                }
            }
            .font(.callout)
            .lineLimit(1)
        }
    }

    /**
     * dashboard link, settings and quit
     */
    private var footer: some View {
        HStack {
            if let dashboard = stats.dashboard, !editing {
                Link(destination: dashboard) {
                    Label("Open dashboard", systemImage: "arrow.up.right.square")
                }
            }

            Spacer()

            if stats.state != .unconfigured {
                Button {
                    editing.toggle()
                } label: {
                    Image(systemName: editing ? "xmark" : "gearshape")
                }
                .help(editing ? "Close settings" : "Settings")
            }

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .help("Quit TakaThere")
        }
        .buttonStyle(.borderless)
    }
}

/**
 * one headline number
 */
private struct Tile: View {
    let title: String
    let value: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.caption).foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).font(.headline).monospacedDigit()
                if let detail { Text(detail).font(.caption2).foregroundStyle(.secondary) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/**
 * the top few items of a breakdown, with their share
 */
private struct Ranking: View {
    @Environment(Stats.self) private var stats

    let title: String
    let items: [Item]
    let sensitive: Bool

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.caption).foregroundStyle(.secondary)

                ForEach(items.prefix(3)) { item in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(item.name)
                                .lineLimit(1)
                                .sensitive(sensitive && stats.settings.hideNames)
                            Spacer()
                            Text(stats.duration(item.seconds))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .font(.callout)

                        GeometryReader { geometry in
                            Capsule()
                                .fill(.tint)
                                .frame(width: max(4, geometry.size.width * item.share))
                        }
                        .frame(height: 3)
                    }
                }
            }
        }
    }
}

private extension View {
    /**
     * blur private names, like takaweb's hide private details
     *
     * @param hidden whether to hide it
     */
    func sensitive(_ hidden: Bool) -> some View {
        blur(radius: hidden ? 5 : 0)
    }
}
