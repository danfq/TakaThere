import SwiftUI

/**
 * liquid glass on macOS 26, and the closest classic look before it
 * every glass call goes through here, so views never check versions themselves
 */
extension EnvironmentValues {
    /**
     * the theme's accent for the current color scheme, set once at the popover root
     */
    @Entry var accent: Color = Theme.fallback.color(.dark)
}

/**
 * a card tinted with the accent, glass on macOS 26 and a material before it
 */
private struct Card: ViewModifier {
    @Environment(\.accent) private var accent

    let radius: CGFloat

    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content.glassEffect(.regular.tint(accent.opacity(0.1)), in: .rect(cornerRadius: radius))
        } else {
            content.background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(.regularMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(accent.opacity(0.1))
                            .strokeBorder(.separator, lineWidth: 0.5)
                    }
            }
        }
    }
}

extension View {
    /**
     * a tinted card behind grouped content
     *
     * @param radius corner radius
     */
    func card(radius: CGFloat = 18) -> some View {
        modifier(Card(radius: radius))
    }

    /**
     * a glass button, bordered before macOS 26
     *
     * @param prominent filled with the accent color, for the main action
     */
    @ViewBuilder
    func glassButton(prominent: Bool = false) -> some View {
        if #available(macOS 26, *) {
            if prominent {
                buttonStyle(.glassProminent)
            } else {
                // neutral labels, a tinted one turns black whenever the window loses focus
                buttonStyle(.glass).foregroundStyle(.primary)
            }
        } else if prominent {
            buttonStyle(.borderedProminent)
        } else {
            buttonStyle(.bordered)
        }
    }
}
