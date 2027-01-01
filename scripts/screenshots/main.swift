import AppKit
import SwiftUI

/**
 * renders the app store screenshots from the real views, with made up stats
 * run through just screenshots, which compiles this next to the app's sources
 */

/**
 * one screenshot
 */
struct Shot {
    let name: String
    let title: String
    let subtitle: String
    let dark: Bool
    let span: Span?
    let settings: Bool
}

let shots = [
    Shot(name: "1-today", title: "Your coding time,\nright by the clock.", subtitle: "Live from your own TakaWeb.\nNo refreshing, ever.", dark: true, span: nil, settings: false),
    Shot(name: "2-week", title: "See where\nthe week went.", subtitle: "Top projects and languages\nfor today, this week or this month.", dark: false, span: .week, settings: false),
    Shot(name: "3-private", title: "Private\nby design.", subtitle: "A read token that can only follow\nyour stats, kept in your keychain.", dark: true, span: nil, settings: true),
]

let now = Date().timeIntervalSince1970 * 1000

/**
 * a breakdown item as json
 */
func item(_ name: String, _ seconds: Double, _ total: Double) -> String {
    "{\"name\":\"\(name)\",\"seconds\":\(seconds),\"share\":\(seconds / total)}"
}

/**
 * a period as json
 */
func period(_ total: Double, _ previous: Double, projects: [(String, Double)], languages: [(String, Double)]) -> String {
    let projects = projects.map { item($0.0, $0.1, total) }.joined(separator: ",")
    let languages = languages.map { item($0.0, $0.1, total) }.joined(separator: ",")

    return "{\"activity\":{\"total\":\(total),\"previous\":\(previous)},\"breakdown\":{\"project\":[\(projects)],\"language\":[\(languages)]}}"
}

let json = """
{"empty":false,
"latest":{"project":"aurora","language":"Swift","editor":"Zed","branch":"main","end":\(now - 20_000)},
"summary":{"today":13140,"yesterday":10920,"average":11700,"streak":23,"bestStreak":41,"allTime":2400000},
"ranges":{
"today":\(period(13140, 10920, projects: [("aurora", 7320), ("website", 3900), ("dotfiles", 1920)], languages: [("Swift", 7320), ("TypeScript", 4380), ("Markdown", 1440)])),
"week":\(period(68400, 61200, projects: [("aurora", 31200), ("website", 22800), ("api", 14400)], languages: [("TypeScript", 30000), ("Swift", 26400), ("Rust", 12000)])),
"month":\(period(270000, 250000, projects: [("website", 110000), ("aurora", 98000), ("api", 62000)], languages: [("TypeScript", 120000), ("Swift", 98000), ("Rust", 52000)]))}}
"""

/**
 * the wallpaper behind everything
 */
struct Wallpaper: View {
    let dark: Bool

    var body: some View {
        MeshGradient(
            width: 3, height: 3,
            points: [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.6, 0.45], [1, 0.5], [0, 1], [0.5, 1], [1, 1]],
            colors: dark
                ? [.init(red: 0.03, green: 0.09, blue: 0.13), .init(red: 0.04, green: 0.2, blue: 0.24), .init(red: 0.05, green: 0.08, blue: 0.16),
                   .init(red: 0.05, green: 0.27, blue: 0.3), .init(red: 0.09, green: 0.45, blue: 0.45), .init(red: 0.08, green: 0.17, blue: 0.3),
                   .init(red: 0.03, green: 0.1, blue: 0.14), .init(red: 0.06, green: 0.3, blue: 0.32), .init(red: 0.04, green: 0.08, blue: 0.15)]
                : [.init(red: 0.78, green: 0.93, blue: 0.93), .init(red: 0.62, green: 0.88, blue: 0.86), .init(red: 0.83, green: 0.9, blue: 0.97),
                   .init(red: 0.55, green: 0.84, blue: 0.82), .init(red: 0.42, green: 0.78, blue: 0.76), .init(red: 0.7, green: 0.82, blue: 0.95),
                   .init(red: 0.86, green: 0.95, blue: 0.94), .init(red: 0.6, green: 0.86, blue: 0.84), .init(red: 0.8, green: 0.88, blue: 0.97)]
        )
    }
}

/**
 * a macos menu bar, with takathere next to the usual items
 */
struct MenuBar: View {
    let stats: Stats
    let dark: Bool

    var body: some View {
        HStack(spacing: 18) {
            Image(systemName: "apple.logo").font(.system(size: 15))
            Text("Zed").fontWeight(.bold)
            Text("File")
            Text("Edit")
            Text("View")

            Spacer()

            MenuLabel(label: .current(stats, display: .both))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background((dark ? Color.white : .black).opacity(dark ? 0.22 : 0.1), in: .capsule)

            Image(systemName: "wifi")
            Image(systemName: "battery.75percent")
            Image(systemName: "switch.2")
            Text("Fri 1 Jan  17:47")
        }
        .font(.system(size: 13.5, weight: .medium))
        .foregroundStyle(dark ? .white : .black.opacity(0.85))
        .padding(.horizontal, 16)
        .frame(height: 32)
    }
}

/**
 * a whole screenshot
 */
struct Scene: View {
    let shot: Shot
    let stats: Stats
    let preferences: Preferences

    var body: some View {
        ZStack(alignment: .topLeading) {
            Wallpaper(dark: shot.dark)

            VStack(spacing: 0) {
                MenuBar(stats: stats, dark: shot.dark)

                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 20) {
                        Logo(size: 84)

                        Text(shot.title)
                            .font(.system(size: 62, weight: .bold, design: .rounded))
                            .foregroundStyle(shot.dark ? .white : Color(red: 0.03, green: 0.15, blue: 0.17))

                        Text(shot.subtitle)
                            .font(.system(size: 24, weight: .medium, design: .rounded))
                            .foregroundStyle(shot.dark ? .white.opacity(0.75) : Color(red: 0.08, green: 0.3, blue: 0.32))
                    }
                    .padding(.leading, 90)
                    .padding(.top, 150)

                    Spacer()

                    popover
                        .padding(.trailing, 212)
                        .padding(.top, 8)
                }
            }
        }
        .frame(width: 1280, height: 800)
        .environment(\.colorScheme, shot.dark ? .dark : .light)
    }

    /**
     * the menu bar window, as macos draws it
     */
    private var popover: some View {
        Group {
            if shot.settings {
                SettingsForm(canClose: true) {}
                    .padding(14)
                    .frame(width: 320)
            } else {
                StatsView()
            }
        }
        .environment(stats)
        .environment(preferences)
        .environment(\.accent, Theme.fallback.color(shot.dark ? .dark : .light))
        .tint(Theme.fallback.color(shot.dark ? .dark : .light))
        .background(.regularMaterial, in: .rect(cornerRadius: 26))
        .shadow(color: .black.opacity(0.25), radius: 30, y: 12)
    }
}

/**
 * a borderless window that can still become key, or controls draw as inactive
 */
final class KeyWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/**
 * capture a window at its full resolution, without its shadow
 */
@MainActor
func capture(_ window: NSWindow, to path: String) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    process.arguments = ["-x", "-o", "-l", String(window.windowNumber), path]
    try? process.run()
    process.waitUntilExit()
}

@MainActor
func run() {
    let output = CommandLine.arguments.dropFirst().first ?? "screenshots"
    try? FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)

    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)

    let snapshot = try! JSONDecoder().decode(Snapshot.self, from: Data(json.utf8))

    // borderless and above the menu bar, so the whole 1280 by 800 fits on a 1280 by 832 display
    let window = KeyWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 800), styleMask: .borderless, backing: .buffered, defer: false)
    window.level = .screenSaver
    window.hasShadow = false

    for shot in shots {
        UserDefaults.standard.set("https://taka.example.com", forKey: "url")

        let stats = Stats(preview: snapshot)
        // its own defaults, so screenshots never touch the app's preferences
        let preferences = Preferences(defaults: UserDefaults(suiteName: "dev.danfq.takathere.screenshots")!)
        preferences.span = shot.span
        window.appearance = NSAppearance(named: shot.dark ? .darkAqua : .aqua)
        window.contentView = NSHostingView(rootView: Scene(shot: shot, stats: stats, preferences: preferences))
        window.setFrameOrigin(.zero)
        app.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)

        // let glass settle before capturing
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))

        capture(window, to: "\(output)/\(shot.name).png")
        print("captured \(output)/\(shot.name).png")
    }

    window.orderOut(nil)
}

MainActor.assumeIsolated { run() }
