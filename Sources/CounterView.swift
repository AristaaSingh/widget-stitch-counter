import SwiftUI

/// Row and stitch counts, saved as soon as they change.
final class Counts: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var rows: Int { didSet { defaults.set(rows, forKey: "rows") } }
    @Published var stitches: Int { didSet { defaults.set(stitches, forKey: "stitches") } }

    init() {
        rows = defaults.integer(forKey: "rows")
        stitches = defaults.integer(forKey: "stitches")
    }

    func addRows(_ amount: Int) { rows = clamped(rows + amount) }
    func addStitches(_ amount: Int) { stitches = clamped(stitches + amount) }

    private func clamped(_ value: Int) -> Int { min(9999, max(0, value)) }

    func reset() {
        rows = 0
        stitches = 0
    }
}

struct PixelButtonStyle: ButtonStyle {
    var fill: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .pixelFrame(fill: configuration.isPressed ? Palette.yarn : fill)
            .offset(y: configuration.isPressed ? 2 : 0)
            .contentShape(Rectangle())
    }
}

struct CounterRow: View {
    let title: String
    let name: String
    let value: Int
    let add: (Int) -> Void
    @State private var bursts = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            button("-", label: "Remove a \(name)", fill: .white) { add(-1) }
            Spacer(minLength: 0)
            VStack(spacing: 6) {
                HStack(spacing: 4) {
                    Sprite(rows: Sprites.heart, pixel: 1, tint: Palette.yarn)
                    PixelText(text: title, pixel: 2, color: Palette.rose)
                    Sprite(rows: Sprites.heart, pixel: 1, tint: Palette.yarn)
                }
                .fixedSize()
                PixelText(text: String(value), pixel: value > 999 ? 4 : 5)
            }
            Spacer(minLength: 0)
            button("+", label: "Add a \(name)", fill: Palette.blush) { add(1) }
            .overlay {
                if bursts > 0 && !reduceMotion {
                    SparkleBurst().id(bursts)
                }
            }
        }
        .padding(10)
        .pixelFrame(fill: .white)
        // Watching the number means clicks and arrow keys both get sparkles.
        .onChange(of: value) { old, new in
            if new > old { bursts += 1 }
        }
    }

    private func button(_ symbol: String, label: String, fill: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            PixelText(text: symbol, pixel: 3).frame(width: 40, height: 40)
        }
        .buttonStyle(PixelButtonStyle(fill: fill))
        .accessibilityLabel(label)
    }
}

struct CounterView: View {
    @ObservedObject var counts: Counts
    let close: () -> Void
    @State private var confirmingReset = false

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                Sprite(rows: Sprites.yarnCat, pixel: 4)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                    .overlay {
                        Twinkle(pixel: 3).offset(x: -54, y: -14)
                        Twinkle(color: Palette.lavender, phase: 1).offset(x: -66, y: 16)
                        Twinkle(color: Palette.yarn, phase: 2).offset(x: 48, y: -18)
                        Twinkle(pixel: 3, phase: 1).offset(x: 62, y: 12)
                    }
                Button(action: close) {
                    PixelText(text: "x", pixel: 2).frame(width: 22, height: 22)
                }
                .buttonStyle(PixelButtonStyle())
                .accessibilityLabel("Hide counter")
            }
            CounterRow(title: "ROWS", name: "row", value: counts.rows, add: counts.addRows)
            CounterRow(title: "STITCHES", name: "stitch", value: counts.stitches, add: counts.addStitches)
            HStack(spacing: 14) {
                Twinkle(color: Palette.lavender, phase: 2)
                Button(action: reset) {
                    PixelText(text: confirmingReset ? "SURE?" : "RESET", pixel: 2)
                        .frame(width: 80, height: 24)
                }
                .buttonStyle(PixelButtonStyle(fill: confirmingReset ? Palette.yarn : .white))
                .accessibilityLabel(confirmingReset ? "Confirm reset" : "Reset both counts")
                Twinkle()
            }
        }
        .padding(16)
        .frame(width: 220)
        .pixelFrame(fill: Palette.cream, width: 4)
        .gesture(WindowDragGesture())
    }

    /// Takes two clicks, so a stray one can't wipe a project.
    private func reset() {
        if confirmingReset {
            counts.reset()
            confirmingReset = false
        } else {
            confirmingReset = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { confirmingReset = false }
        }
    }
}
