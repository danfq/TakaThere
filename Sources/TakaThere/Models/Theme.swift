import SwiftUI

/**
 * an accent color, TakaThere's own or one of the takatime themes takaweb offers
 * each has a color for dark mode and one for light mode, from the theme's light match
 */
struct Theme: Identifiable, Sendable {
    let id: String
    let name: String
    let dark: UInt32
    let light: UInt32

    /**
     * the accent for a color scheme
     *
     * @param scheme light or dark
     *
     * @returns accent color
     */
    func color(_ scheme: ColorScheme) -> Color {
        Color(hex: scheme == .dark ? dark : light)
    }

    static let fallback = Theme(id: "takathere", name: "TakaThere", dark: 0x2DD4BF, light: 0x0D9488)

    /**
     * every theme, in takaweb's order after TakaThere's own
     */
    static let all: [Theme] = [
        fallback,
        Theme(id: "default", name: "Default", dark: 0x58A6FF, light: 0x0969DA),
        Theme(id: "dracula", name: "Dracula", dark: 0xBD93F9, light: 0x644AC9),
        Theme(id: "nord", name: "Nord", dark: 0x88C0D0, light: 0x5E81AC),
        Theme(id: "gruvbox", name: "Gruvbox", dark: 0xFABD2F, light: 0xB57614),
        Theme(id: "monokai", name: "Monokai", dark: 0xA6E22E, light: 0x218C5F),
        Theme(id: "cyberpunk", name: "Cyberpunk", dark: 0x00FF9F, light: 0x00875A),
        Theme(id: "tokyonight", name: "Tokyo Night", dark: 0x7AA2F7, light: 0x2E7DE9),
        Theme(id: "everforest", name: "Everforest", dark: 0xA7C080, light: 0x708C00),
        Theme(id: "iceberg", name: "Iceberg", dark: 0x84A0C6, light: 0x2D539E),
        Theme(id: "sunset", name: "Sunset", dark: 0xFF9E64, light: 0xE8590C),
        Theme(id: "deepocean", name: "Deep Ocean", dark: 0x38BDF8, light: 0x0284C7),
        Theme(id: "midnight", name: "Midnight Purple", dark: 0xC084FC, light: 0x9333EA),
        Theme(id: "catppuccin", name: "Catppuccin", dark: 0x89B4FA, light: 0x1E66F5),
        Theme(id: "solarized", name: "Solarized", dark: 0x268BD2, light: 0x268BD2),
        Theme(id: "onedark", name: "One Dark", dark: 0x61AFEF, light: 0x4078F2),
        Theme(id: "material", name: "Material", dark: 0x82AAFF, light: 0x6182B8),
        Theme(id: "synthwave", name: "Synthwave", dark: 0x36F9F6, light: 0x0891B2),
        Theme(id: "rosepine", name: "Rosé Pine", dark: 0xEB6F92, light: 0xB4637A),
    ]

    /**
     * find a theme, falling back to TakaThere's own
     *
     * @param id theme id
     *
     * @returns theme
     */
    static func named(_ id: String) -> Theme {
        all.first { $0.id == id } ?? fallback
    }
}

extension Color {
    /**
     * a color from a 0xRRGGBB value
     *
     * @param hex rgb value
     */
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/**
 * what the menu bar item shows
 */
enum MenuDisplay: String, CaseIterable, Identifiable, Sendable {
    case both
    case logo
    case time

    var id: String { rawValue }

    var label: String {
        switch self {
        case .both: "Logo and time"
        case .logo: "Logo only"
        case .time: "Time only"
        }
    }

    // fits a segmented control
    var short: String {
        switch self {
        case .both: "Logo & time"
        case .logo: "Logo"
        case .time: "Time"
        }
    }
}

/**
 * light, dark or following the system
 */
enum Appearance: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String { rawValue.capitalized }
}
