import Foundation
import Observation

/**
 * how the app looks, kept in user defaults
 */
@MainActor
@Observable
final class Preferences {
    private enum Key {
        static let display = "display"
        static let appearance = "appearance"
        static let theme = "theme"
        static let span = "span"
    }

    @ObservationIgnored private let defaults: UserDefaults

    var display: MenuDisplay {
        didSet { defaults.set(display.rawValue, forKey: Key.display) }
    }

    var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) }
    }

    var themeID: String {
        didSet { defaults.set(themeID, forKey: Key.theme) }
    }

    // the range last picked for top projects and languages, nil follows today's activity
    var span: Span? {
        didSet { defaults.set(span?.rawValue, forKey: Key.span) }
    }

    var theme: Theme { Theme.named(themeID) }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        display = defaults.string(forKey: Key.display).flatMap(MenuDisplay.init) ?? .both
        appearance = defaults.string(forKey: Key.appearance).flatMap(Appearance.init) ?? .system
        themeID = defaults.string(forKey: Key.theme) ?? Theme.fallback.id
        span = defaults.string(forKey: Key.span).flatMap(Span.init)
    }
}
