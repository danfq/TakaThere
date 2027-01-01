import SwiftUI

/**
 * liquid glass on macOS 26, and the closest classic look before it
 * every glass call goes through here, so views never check versions themselves
 */
extension View {
    /**
     * a tinted card behind grouped content
     *
     * @param radius corner radius
     */
    @ViewBuilder
    func card(radius: CGFloat = 18) -> some View {
        if #available(macOS 26, *) {
            glassEffect(.regular.tint(.taka.opacity(0.08)), in: .rect(cornerRadius: radius))
        } else {
            background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(.regularMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(Color.taka.opacity(0.08))
                            .strokeBorder(.separator, lineWidth: 0.5)
                    }
            }
        }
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
