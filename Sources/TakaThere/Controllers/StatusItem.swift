import AppKit
import Observation
import SwiftUI

/**
 * the menu bar item and its popover
 * a popover follows its content's size, where a MenuBarExtra window keeps its first one
 */
@MainActor
final class StatusItem: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let stats: Stats
    private let preferences: Preferences

    init(stats: Stats, preferences: Preferences) {
        self.stats = stats
        self.preferences = preferences
        super.init()

        let host = NSHostingController(rootView: Popover().environment(stats).environment(preferences))
        // the popover resizes, and animates, whenever the view's size changes
        host.sizingOptions = .preferredContentSize

        popover.contentViewController = host
        popover.behavior = .transient
        popover.animates = true

        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.imagePosition = .imageLeading

        observe()
    }

    /**
     * open or close the popover under the item
     */
    @objc private func toggle() {
        guard let button = item.button else { return }

        if popover.isShown {
            popover.performClose(nil)
            return
        }

        // text fields only take typing once the app is active
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    /**
     * redraw whenever what the label or appearance reads changes
     */
    private func observe() {
        withObservationTracking {
            render()
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    /**
     * draw the label and apply the appearance
     */
    private func render() {
        let label = MenuBarLabel.current(stats, display: preferences.display)

        if let button = item.button {
            button.image = label.image
            button.attributedTitle = NSAttributedString(
                string: label.title.map { label.image == nil ? $0 : " \($0)" } ?? "",
                attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)]
            )
        }

        popover.appearance =
            switch preferences.appearance {
            case .system: nil
            case .light: NSAppearance(named: .aqua)
            case .dark: NSAppearance(named: .darkAqua)
            }
    }
}
