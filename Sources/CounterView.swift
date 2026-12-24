import SwiftUI

/// The button noise: one of the sounds that comes with macOS.
enum ClickSound {
    private static let sound = NSSound(named: "Frog")

    static func play() {
        guard UserDefaults.standard.object(forKey: "sound") as? Bool ?? true else { return }
        // Cut off the last one, so quick presses each get their own.
        sound?.stop()
        sound?.play()
    }
}

/// Row and stitch counts, saved as soon as they change.
final class Counts: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var rows: Int { didSet { defaults.set(rows, forKey: "rows") } }
    @Published var stitches: Int { didSet { defaults.set(stitches, forKey: "stitches") } }

    static let stitchSteps = [1, 5, 10, 20]

    /// How many stitches one press of + or the right arrow adds. Taking away is always one at a time.
    @Published var stitchStep: Int { didSet { defaults.set(stitchStep, forKey: "stitchStep") } }

    /// One press forwards (1) or back (-1).
    func pressStitches(_ direction: Int) {
        addStitches(direction > 0 ? stitchStep : -1)
    }

    init() {
        stitchStep = max(1, defaults.integer(forKey: "stitchStep"))
        rows = defaults.integer(forKey: "rows")
        stitches = defaults.integer(forKey: "stitches")
    }

    func addRows(_ amount: Int) { change(\.rows, by: amount) }
    func addStitches(_ amount: Int) { change(\.stitches, by: amount) }

    /// Buttons and arrow keys both come through here, so both make the sound.
    private func change(_ count: ReferenceWritableKeyPath<Counts, Int>, by amount: Int) {
        let new = clamped(self[keyPath: count] + amount)
        guard new != self[keyPath: count] else { return }
        self[keyPath: count] = new
        ClickSound.play()
    }

    private func clamped(_ value: Int) -> Int { min(9999, max(0, value)) }

    func reset() {
        rows = 0
        stitches = 0
    }
}

/// Swaps between the pack's normal, hover and pressed pictures.
struct SpriteButtonStyle: ButtonStyle {
    /// Looks up the picture for "Normal", "Hover" or "Pressed".
    let picture: (String) -> CGImage?
    var scale: CGFloat = Art.scale

    func makeBody(configuration: Configuration) -> some View {
        SpriteButton(configuration: configuration, picture: picture, scale: scale)
    }

    private struct SpriteButton: View {
        let configuration: Configuration
        let picture: (String) -> CGImage?
        let scale: CGFloat
        @State private var hovering = false

        var body: some View {
            Pixels(picture(configuration.isPressed ? "Pressed" : hovering ? "Hover" : "Normal"), scale: scale)
                // The words sink with the button face, two art pixels.
                .overlay { configuration.label.offset(y: configuration.isPressed ? 2 * scale : 0) }
                .contentShape(Rectangle())
                .overlay { HoverSensor(hovering: $hovering) }
        }
    }
}

/// Reports the pointer being over a view, even while another app is in front.
struct HoverSensor: NSViewRepresentable {
    @Binding var hovering: Bool

    final class Sensor: NSView {
        var changed: (Bool) -> Void = { _ in }

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways],
                                           owner: self))
        }

        override func mouseEntered(with event: NSEvent) { changed(true) }
        override func mouseExited(with event: NSEvent) { changed(false) }
        // Clicks go through to the button underneath.
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }

    func makeNSView(context: Context) -> Sensor { Sensor() }

    func updateNSView(_ view: Sensor, context: Context) {
        view.changed = { hovering = $0 }
    }
}

extension SpriteButtonStyle {
    /// The pack's blank button stretched to a width in art pixels.
    static func blank(_ color: String, width: Int) -> SpriteButtonStyle {
        SpriteButtonStyle { state in
            Art.frame("Button_Blank_\(color)_\(state)", width: width, height: 17, left: 10, top: 0, right: 10, bottom: 0)
        }
    }

    /// A button with its word already drawn on it.
    static func word(_ word: String) -> SpriteButtonStyle {
        SpriteButtonStyle { Art.image("Button_\(word)_Pink_\($0)") }
    }

    static func icon(_ icon: String, scale: CGFloat = Art.scale) -> SpriteButtonStyle {
        SpriteButtonStyle(picture: { Art.image("IconButton_\(icon)_Pink_\($0)") }, scale: scale)
    }
}

/// One counter as a wide bar: - on the left, its name and number, + on the right.
struct CounterRow: View {
    let title: String
    let name: String
    let value: Int
    let add: (Int) -> Void
    /// How much + adds, shown on the button when it is more than one.
    var step = 1
    @State private var bursts = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("sparkles") private var sparkles = true

    var body: some View {
        HStack(spacing: 0) {
            button("-", color: "Pink", label: "Remove a \(name)") { add(-1) }
            Spacer(minLength: 0)
            VStack(spacing: 3) {
                PixelText(text: title, color: Palette.rose)
                PixelText(text: String(value), scale: 2, bold: false)
            }
            Spacer(minLength: 0)
            button(step > 1 ? "+\(step)" : "+", color: "Lavender",
                   label: step > 1 ? "Add \(step) \(name)es" : "Add a \(name)") { add(1) }
                .overlay {
                    if bursts > 0 && sparkles && !reduceMotion {
                        SparkleBurst().id(bursts)
                    }
                }
        }
        .padding(.horizontal, 9)
        .frame(width: 180, height: 51)
        .background {
            Pixels(Art.frame("Input_Field_Pink_Focused", width: 120, height: 34,
                             left: 6, top: 6, right: 6, bottom: 6))
        }
        // Watching the number means clicks and arrow keys both get sparkles.
        .onChange(of: value) { old, new in
            if new > old { bursts += 1 }
        }
    }

    private func button(_ symbol: String, color: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { PixelText(text: symbol, scale: symbol.count > 1 ? Art.scale : 2) }
            .buttonStyle(SpriteButtonStyle.blank(color, width: 22))
            .accessibilityLabel(label)
    }
}

struct CounterView: View {
    @ObservedObject var counts: Counts
    let close: () -> Void
    @State var showingSettings = false
    @State private var confirmingReset = false
    @AppStorage("sparkles") private var sparkles = true
    @AppStorage("breathing") private var breathing = true
    @AppStorage("sound") private var sound = true

    var body: some View {
        VStack(spacing: 7) {
            HStack(spacing: 6) {
                Mascot(rows: counts.rows)
                VStack(alignment: .leading, spacing: 3) {
                    Pixels(Art.rimmedWord("CROCHET"), scale: 2)
                    Pixels(Art.rimmedWord("COUNTER!"), scale: 2)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Crochet Counter!")
                .accessibilityAddTraits(.isHeader)
            }
            .padding(.trailing, 12)
            .frame(maxWidth: .infinity)
            .overlay {
                Twinkle(color: "Yellow", scale: 1).offset(x: -68, y: 2)
                Twinkle(scale: 1, phase: 3).offset(x: -76, y: 16)
                Twinkle(color: "Yellow", scale: 1, phase: 5).offset(x: 70, y: 14)
            }
            if showingSettings {
                settings
            } else {
                CounterRow(title: "ROWS", name: "row", value: counts.rows, add: counts.addRows)
                CounterRow(title: "STITCHES", name: "stitch", value: counts.stitches, add: counts.pressStitches,
                           step: counts.stitchStep)
            }
            if showingSettings {
                Button {
                    ClickSound.play()
                    showingSettings = false
                } label: { EmptyView() }
                    .buttonStyle(SpriteButtonStyle.word("Back"))
                    .accessibilityLabel("Back")
            } else {
                HStack(spacing: 4) {
                    resetButton
                    Button {
                        ClickSound.play()
                        confirmingReset = false
                        showingSettings = true
                    } label: { EmptyView() }
                        .buttonStyle(SpriteButtonStyle.word("Settings"))
                        .accessibilityLabel("Settings")
                }
            }
        }
        .padding(.top, 14)
        .frame(width: 210, height: 216, alignment: .top)
        .background { windowFrame }
        .overlay(alignment: .topTrailing) {
            Button {
                ClickSound.play()
                close()
            } label: { EmptyView() }
                .buttonStyle(SpriteButtonStyle.icon("Close", scale: 1))
                .accessibilityLabel("Hide counter")
                .padding(.top, 14)
                .padding(.trailing, 14)
        }
        .gesture(WindowDragGesture())
        .modifier(Breathe())
    }

    private var windowFrame: some View {
        let art = Art.stickerFrame(width: 140, height: 144)
        return ZStack(alignment: .topLeading) {
            Pixels(art.frame)
            ForEach(art.stickers.indices, id: \.self) { index in
                let sticker = art.stickers[index]
                // A step up from the frame's own scale, so the hearts and stars stand out.
                Pixels(sticker.image, scale: 2)
                    .position(x: sticker.center.x * Art.scale, y: sticker.center.y * Art.scale)
            }
        }
        .frame(width: 210, height: 216)
    }

    /// Takes the place of the two counters, at the same size.
    private var settings: some View {
        VStack(spacing: 3) {
            PixelText(text: "SETTINGS", color: Palette.rose)
            HStack(spacing: 10) {
                option("SPARKLES", isOn: $sparkles)
                option("BREATHING", isOn: $breathing)
            }
            option("SOUND", isOn: $sound)
            PixelText(text: "STITCHES PER +", color: Palette.rose)
            HStack(spacing: 4) {
                ForEach(Counts.stitchSteps, id: \.self) { step in
                    let chosen = counts.stitchStep == step
                    Button {
                        counts.stitchStep = step
                        ClickSound.play()
                    } label: { PixelText(text: String(step)) }
                        .buttonStyle(SpriteButtonStyle.blank(chosen ? "Lavender" : "Pink", width: 22))
                        .accessibilityLabel("\(step) stitches per press")
                        .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
        }
        .frame(width: 180, height: 109)
        .background {
            Pixels(Art.frame("Input_Field_Pink_Focused", width: 120, height: 73,
                             left: 6, top: 6, right: 6, bottom: 6))
        }
    }

    private func option(_ title: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
            // After the change, so switching sound on can be heard.
            ClickSound.play()
        } label: {
            HStack(spacing: 4) {
                Pixels(isOn.wrappedValue ? "Checkbox_Pink_Heart" : "Checkbox_Pink_Off")
                PixelText(text: title)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title.capitalized)
        .accessibilityValue(isOn.wrappedValue ? "On" : "Off")
    }

    private var resetButton: some View {
        Button(action: reset) {
            Pixels(Art.rimmedWord(confirmingReset ? "SURE?" : "RESET"))
                // The pack sets its words one art pixel above centre.
                .offset(y: -Art.scale)
        }
        // 61 art pixels is the width of the pack's Settings button.
        .buttonStyle(SpriteButtonStyle.blank(confirmingReset ? "Lavender" : "Pink", width: 61))
        .accessibilityLabel(confirmingReset ? "Confirm reset" : "Reset both counts")
    }

    /// Takes two clicks, so a stray one can't wipe a project.
    private func reset() {
        ClickSound.play()
        if confirmingReset {
            counts.reset()
            confirmingReset = false
        } else {
            confirmingReset = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { confirmingReset = false }
        }
    }
}
