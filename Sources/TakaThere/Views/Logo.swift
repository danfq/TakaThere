import SwiftUI

extension Color {
    /**
     * the teal from the app icon
     */
    static let taka = Color(red: 0.18, green: 0.83, blue: 0.75)
}

/**
 * takaweb's heatmap T, drawn to match assets/icon.svg
 */
struct Logo: View {
    var size: CGFloat = 36
    var live = true

    /**
     * lit cells of the T and how bright each is, on a 3 by 3 grid
     */
    private static let lit: [(x: Int, y: Int, opacity: Double)] = [
        (0, 0, 0.65), (1, 0, 1), (2, 0, 0.8), (1, 1, 0.9), (1, 2, 0.7),
    ]

    private static let quiet = [(0, 1), (2, 1), (0, 2)]

    var body: some View {
        Canvas { context, canvas in
            // the svg draws on 128 units
            let unit = canvas.width / 128

            /**
             * a grid cell as a rect
             *
             * @param x column
             * @param y row
             *
             * @returns rect in the canvas
             */
            let cell = { (x: Int, y: Int) in
                CGRect(x: (16 + Double(x) * 34) * unit, y: (16 + Double(y) * 34) * unit, width: 28 * unit, height: 28 * unit)
            }

            context.fill(
                Path(roundedRect: CGRect(origin: .zero, size: canvas), cornerRadius: 30 * unit, style: .continuous),
                with: .linearGradient(
                    Gradient(colors: [Color(red: 0.11, green: 0.14, blue: 0.19), Color(red: 0.05, green: 0.07, blue: 0.09)]),
                    startPoint: .zero, endPoint: CGPoint(x: 0, y: canvas.height)
                )
            )

            for (x, y, opacity) in Self.lit {
                context.fill(Path(roundedRect: cell(x, y), cornerRadius: 7 * unit), with: .color(.taka.opacity(opacity)))
            }

            for (x, y) in Self.quiet {
                context.fill(Path(roundedRect: cell(x, y), cornerRadius: 7 * unit), with: .color(Color(white: 0.2)))
            }

            context.fill(
                Path(ellipseIn: cell(2, 2).insetBy(dx: 3 * unit, dy: 3 * unit)),
                with: .color(live ? Color(red: 0.25, green: 0.73, blue: 0.31) : Color(white: 0.2))
            )
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
