import AppKit

/// The floating window. Once clicked, it takes arrow keys and Esc without pulling the whole app forward.
final class CounterPanel: NSPanel {
    var counts: Counts?

    // Borderless windows refuse keyboard input unless told otherwise.
    override var canBecomeKey: Bool { true }

    override func resignKey() {
        super.resignKey()
        counts?.editing = nil
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, handleTyping(event) { return }
        if event.type == .keyDown, handleArrow(event) { return }
        // 53 is the Esc key. The menu bar icon brings the counter back.
        if event.type == .keyDown, event.keyCode == 53 {
            orderOut(nil)
            return
        }
        super.sendEvent(event)
    }

    /// While a project is being named, keys spell the name. Return or Esc finishes.
    private func handleTyping(_ event: NSEvent) -> Bool {
        guard let counts, counts.editing != nil,
              event.modifierFlags.isDisjoint(with: [.command, .control]) else { return false }
        switch event.keyCode {
        case 36, 76, 53: counts.editing = nil  // Return, keypad Enter, Esc
        case 51: counts.deleteLetter()
        default:
            if event.specialKey == nil { counts.type(event.characters ?? "") }
        }
        return true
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
