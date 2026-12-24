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
    @Binding var value: Int

    var body: some View {
        HStack {
            button("-", label: "Remove a \(name)", fill: .white) { value = max(0, value - 1) }
            Spacer()
            VStack(spacing: 6) {
                PixelText(text: title, pixel: 2, color: Palette.purple)
                PixelText(text: String(value), pixel: value > 999 ? 4 : 5)
            }
            Spacer()
            button("+", label: "Add a \(name)", fill: Palette.lilac) { value = min(9999, value + 1) }
        }
        .padding(10)
        .pixelFrame(fill: .white)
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
                Button(action: close) {
                    PixelText(text: "x", pixel: 2).frame(width: 22, height: 22)
                }
                .buttonStyle(PixelButtonStyle())
                .accessibilityLabel("Hide counter")
            }
            CounterRow(title: "ROWS", name: "row", value: $counts.rows)
            CounterRow(title: "STITCHES", name: "stitch", value: $counts.stitches)
            Button(action: reset) {
                PixelText(text: confirmingReset ? "SURE?" : "RESET", pixel: 2)
                    .frame(width: 80, height: 24)
            }
            .buttonStyle(PixelButtonStyle(fill: confirmingReset ? Palette.pink : .white))
            .accessibilityLabel(confirmingReset ? "Confirm reset" : "Reset both counts")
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
