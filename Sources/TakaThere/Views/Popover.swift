import SwiftUI

/**
 * the popover's root, it resolves the theme's accent for the current color scheme
 */
struct Popover: View {
    @Environment(Preferences.self) private var preferences
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let accent = preferences.theme.color(scheme)

        StatsView()
            .environment(\.accent, accent)
            .tint(accent)
    }
}
