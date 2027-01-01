import AppKit

/**
 * the menu bar glyph, the logo's T as a template image so it follows the menu bar's color
 */
@MainActor
enum Glyph {
    private static var cache: [Bool: NSImage] = [:]

    /**
     * the T, with the live dot while coding
     *
     * @param live whether to draw the dot
     *
     * @returns template image
     */
    static func menuBar(live: Bool) -> NSImage {
        if let image = cache[live] { return image }

        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: true) { rect in
            // the logo's grid without its padding, 96 units across
            let unit = rect.width / 96

            /**
             * a grid cell as a rect
             *
             * @param x column
             * @param y row
             *
             * @returns rect in the image
             */
            let cell = { (x: Double, y: Double) in
                NSRect(x: x * 34 * unit, y: y * 34 * unit, width: 28 * unit, height: 28 * unit)
            }

            NSColor.black.setFill()

            for (x, y) in [(0.0, 0.0), (1, 0), (2, 0), (1, 1), (1, 2)] {
                NSBezierPath(roundedRect: cell(x, y), xRadius: 7 * unit, yRadius: 7 * unit).fill()
            }

            if live { NSBezierPath(ovalIn: cell(2, 2).insetBy(dx: 2 * unit, dy: 2 * unit)).fill() }

            return true
        }

        image.isTemplate = true
        cache[live] = image

        return image
    }
}
