import AppKit

/// The floating window. Once clicked, it takes arrow keys without pulling the whole app forward.
final class CounterPanel: NSPanel {
    var counts: Counts?

    // Borderless windows refuse keyboard input unless told otherwise.
    override var canBecomeKey: Bool { true }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, handleArrow(event) { return }
        super.sendEvent(event)
    }

    private func handleArrow(_ event: NSEvent) -> Bool {
        guard let counts, event.modifierFlags.isDisjoint(with: [.command, .control, .option]) else { return false }
        switch event.specialKey {
        case .upArrow: counts.addRows(1)
        case .downArrow: counts.addRows(-1)
        case .rightArrow: counts.pressStitches(1)
        case .leftArrow: counts.pressStitches(-1)
        default: return false
        }
        return true
    }
}
