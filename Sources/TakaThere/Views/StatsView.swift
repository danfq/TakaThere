import SwiftUI

/**
 * ranges the breakdowns can show
 */
enum Span: String, CaseIterable, Identifiable {
    case today = "Today"
    case week = "Week"
    case month = "Month"

    var id: String { rawValue }

    /**
     * this span's period in a snapshot
     *
     * @param ranges snapshot ranges
     *
     * @returns period
     */
    func period(in ranges: Ranges) -> Period {
        switch self {
        case .today: ranges.today
        case .week: ranges.week
        case .month: ranges.month
        }
    }
}

/**
 * the popover under the menu bar item
 */
struct StatsView: View {
    @Environment(Stats.self) private var stats
    @State private var editing = false
    @State private var span: Span?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if editing || stats.state == .unconfigured {
                SettingsForm(canClose: stats.state != .unconfigured) { editing = false }
            } else {
                header
                notice

                if let snapshot = stats.snapshot, !snapshot.empty {
                    content(snapshot)
                }

                Divider()
                footer
            }
        }
        .padding(14)
        .frame(width: 320)
        .tint(.taka)
    }

    /**
     * logo, today's time and what is going on, on a glass card
     */
    private var header: some View {
        HStack(spacing: 12) {
            Logo(size: 38, live: stats.isLive)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())

                subtitle
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            Button {
                editing = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.title3)
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .help("Settings")
        }
        .padding(12)
        .glassEffect(.regular.tint(.taka.opacity(0.08)), in: .rect(cornerRadius: 18))
        .animation(.smooth, value: stats.snapshot?.summary.today)
    }

    private var title: String {
        guard let snapshot = stats.snapshot else {
            return stats.state == .connecting ? "Connecting…" : "TakaThere"
        }

        if snapshot.empty { return "No activity yet" }

        return "\(stats.duration(snapshot.summary.today)) today"
    }

    /**
     * what is being worked on right now, or when it last was
     */
    @ViewBuilder
    private var subtitle: some View {
        if let latest = stats.snapshot?.latest {
            if stats.isLive {
                HStack(spacing: 4) {
                    Text("Coding")
                    Text(latest.project).sensitive(stats.settings.hideNames)
                    Text("in \(latest.language)")
                }
            } else {
                Text("Last coded \(Date(timeIntervalSince1970: latest.end / 1000), format: .relative(presentation: .named))")
            }
        } else if stats.snapshot?.empty == true {
            Text("Go write some code!")
        } else {
            Text("Waiting for TakaWeb")
        }
    }

    /**
     * why the numbers may be stale or missing
     */
    @ViewBuilder
    private var notice: some View {
        switch stats.state {
        case .unauthorized:
            Hint(icon: "exclamationmark.triangle", text: "TakaWeb refused the token. Check it is a read token that was not revoked.")
        case .offline(let reason):
            Hint(icon: "wifi.exclamationmark", text: "\(reason). Retrying…")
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
        // days without coding yet start on the week
        let selected = span ?? (summary.today > 0 ? .today : .week)
        let period = selected.period(in: snapshot.ranges)

        Divider()

        VStack(spacing: 10) {
            Row(label: "Yesterday", value: stats.duration(summary.yesterday), detail: Format.change(summary.today, summary.yesterday).map { "today \($0)" })
            Row(label: "This week", value: stats.duration(week.total), detail: Format.change(week.total, week.previous))
            Row(label: "Streak", value: summary.streak == 1 ? "1 day" : "\(summary.streak) days", detail: "best \(summary.bestStreak)")
            Row(label: "Daily average", value: stats.duration(summary.average))
        }

        Divider()

        HStack {
            Text("Top").font(.body)
            Spacer()

            GlassEffectContainer(spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(Span.allCases) { option in
                        Button(option.rawValue) {
                            withAnimation(.smooth) { span = option }
                        }
                        .buttonStyle(.glass(option == selected ? .regular.tint(.taka.opacity(0.45)).interactive() : .regular.interactive()))
                        .controlSize(.small)
                    }
                }
            }
        }

        Ranking(title: "Projects", items: period.breakdown.project, sensitive: true)
        Ranking(title: "Languages", items: period.breakdown.language, sensitive: false)
    }

    /**
     * dashboard link and quit
     */
    private var footer: some View {
        HStack {
            if let dashboard = stats.dashboard {
                Link(destination: dashboard) {
                    Label("Open dashboard", systemImage: "arrow.up.right")
                }
                .buttonStyle(.glass)
            }

            Spacer()

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .frame(width: 18, height: 18)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .help("Quit TakaThere")
        }
    }
}

/**
 * a quiet line with an icon, for connection problems
 */
private struct Hint: View {
    let icon: String
    let text: String

    var body: some View {
        Label(text, systemImage: icon)
            .font(.callout)
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/**
 * a label on the left and its value on the right
 */
private struct Row: View {
    let label: String
    let value: String
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
            Spacer()

            if let detail {
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }

            Text(value)
                .monospacedDigit()
                .fontWeight(.medium)
                .contentTransition(.numericText())
        }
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
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.caption).foregroundStyle(.secondary)

                ForEach(items.prefix(3)) { item in
                    VStack(alignment: .leading, spacing: 4) {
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
                            ZStack(alignment: .leading) {
                                Capsule().fill(.quaternary)
                                Capsule()
                                    .fill(Color.taka.gradient)
                                    .frame(width: max(5, geometry.size.width * item.share))
                            }
                        }
                        .frame(height: 5)
                    }
                }
            }
            .animation(.smooth, value: items.map(\.name))
        }
    }
}

extension View {
    /**
     * blur private names, like takaweb's hide private details
     *
     * @param hidden whether to hide it
     */
    func sensitive(_ hidden: Bool) -> some View {
        blur(radius: hidden ? 5 : 0)
    }
}
