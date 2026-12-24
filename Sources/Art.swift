import SwiftUI
import AppKit

// All artwork comes from the files in "Art Assets" (see CREDITS.md). This file only loads and places it.

enum Palette {
    static let ink = Color(red: 0.36, green: 0.10, blue: 0.27)
    static let rose = Color(red: 0.80, green: 0.27, blue: 0.51)
}

enum Art {
    /// Screen points per art pixel. 1.5 is three real pixels on a Retina screen, so edges stay crisp.
    static let scale: CGFloat = 1.5

    private static var cache: [String: CGImage] = [:]

    static func image(_ name: String) -> CGImage? {
        if let cached = cache[name] { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        cache[name] = image
        return image
    }

    /// A blank canvas measured in art pixels.
    private static func canvas(_ width: Int, _ height: Int) -> CGContext? {
        CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    /// Grows a frame to any size: corners stay put, edges and middle repeat.
    static func frame(_ name: String, width: Int, height: Int,
                      left: Int, top: Int, right: Int, bottom: Int) -> CGImage? {
        guard let source = image(name), let context = canvas(width, height) else { return nil }
        // Each span is (start in source, length in source, start in output, length in output).
        let columns = [(0, left, 0, left),
                       (left, source.width - left - right, left, width - left - right),
                       (source.width - right, right, width - right, right)]
        let rows = [(0, top, 0, top),
                    (top, source.height - top - bottom, top, height - top - bottom),
                    (source.height - bottom, bottom, height - bottom, bottom)]
        for (sx, sw, dx, dw) in columns where sw > 0 {
            for (sy, sh, dy, dh) in rows where sh > 0 {
                for x in stride(from: 0, to: dw, by: sw) {
                    for y in stride(from: 0, to: dh, by: sh) {
                        let w = min(sw, dw - x), h = min(sh, dh - y)
                        guard let tile = source.cropping(to: CGRect(x: sx, y: sy, width: w, height: h)) else { continue }
                        context.draw(tile, in: CGRect(x: dx + x, y: height - dy - y - h, width: w, height: h))
                    }
                }
            }
        }
        return context.makeImage()
    }

    private struct Font: Decodable {
        struct Glyph: Decodable { let x, y, w, h: Int }
        let spacing, space_width: Int
        let glyphs: [String: Glyph]
    }

    private static let font: Font? = Bundle.main.url(forResource: "KawaiiFont_5x7", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }
        .flatMap { try? JSONDecoder().decode(Font.self, from: $0) }

    /// A word set in the pack's pixel font, as a white image ready to be tinted.
    /// The font has one weight, so bold is each letter stamped twice, one pixel apart.
    static func word(_ text: String, bold: Bool) -> CGImage? {
        guard let font, let atlas = image("KawaiiFont_5x7_white") else { return nil }
        // The font's slashed zero reads as an 8 once bold, so zeros borrow the letter O.
        let glyphs = text.map { font.glyphs[bold && $0 == "0" ? "O" : String($0)] }
        // Bold adds one pixel to a letter. W needs two, or the gaps between its strokes fill in.
        let extra = text.map { !bold ? 0 : $0 == "W" ? 2 : 1 }
        let widths = zip(glyphs, extra).map { glyph, more in glyph.map { $0.w + more } ?? font.space_width }
        let width = widths.reduce(0, +) + font.spacing * (widths.count - 1)
        guard width > 0, let context = canvas(width, 7) else { return nil }
        var x = 0
        for (index, glyph) in glyphs.enumerated() {
            if let glyph, let letter = atlas.cropping(to: CGRect(x: glyph.x, y: glyph.y, width: glyph.w, height: glyph.h)) {
                func stamp(_ image: CGImage, at offset: Int) {
                    context.draw(image, in: CGRect(x: x + offset, y: 7 - glyph.h, width: image.width, height: glyph.h))
                }
                if extra[index] == 0 {
                    stamp(letter, at: 0)
                } else if extra[index] == 1 {
                    stamp(letter, at: 0)
                    stamp(letter, at: 1)
                } else if let left = letter.cropping(to: CGRect(x: 0, y: 0, width: 1, height: glyph.h)),
                          let right = letter.cropping(to: CGRect(x: glyph.w - 1, y: 0, width: 1, height: glyph.h)) {
                    // Thicken only the two outer strokes and leave the middle one clear.
                    stamp(letter, at: 1)
                    stamp(left, at: 0)
                    stamp(right, at: glyph.w + 1)
                }
            }
            x += widths[index] + font.spacing
        }
        return context.makeImage()
    }

    /// White letters with a one-pixel rim, the way the pack letters its own buttons.
    static func rimmedWord(_ text: String) -> CGImage? {
        guard let letters = word(text, bold: false),
              let context = canvas(letters.width + 2, letters.height + 2) else { return nil }
        let middle = CGRect(x: 1, y: 1, width: letters.width, height: letters.height)
        // The rim is the word's shape nudged one pixel each way and filled with the button's edge colour.
        for (x, y) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
            context.draw(letters, in: middle.offsetBy(dx: CGFloat(x), dy: CGFloat(y)))
        }
        context.setBlendMode(.sourceIn)
        context.setFillColor(CGColor(srgbRed: 0xA8 / 255, green: 0x4E / 255, blue: 0x72 / 255, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: context.width, height: context.height))
        context.setBlendMode(.normal)
        context.draw(letters, in: middle)
        return context.makeImage()
    }

    static var menuBarImage: NSImage {
        guard let face = image("Cat_Face") else { return NSImage() }
        return NSImage(cgImage: face, size: NSSize(width: 16, height: 16))
    }
}

/// Shows pixel art enlarged with hard edges.
struct Pixels: View {
    let image: CGImage?
    var scale: CGFloat = Art.scale

    init(_ image: CGImage?, scale: CGFloat = Art.scale) {
        self.image = image
        self.scale = scale
    }

    init(_ name: String, scale: CGFloat = Art.scale) {
        self.init(Art.image(name), scale: scale)
    }

    var body: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .frame(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
        }
    }
}

struct PixelText: View {
    let text: String
    var scale: CGFloat = 1
    var color: Color = Palette.ink
    var bold = true

    var body: some View {
        if let image = Art.word(text, bold: bold) {
            Image(decorative: image, scale: 1)
                .renderingMode(.template)
                .interpolation(.none)
                .resizable()
                .frame(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
                .foregroundStyle(color)
                .accessibilityLabel(text)
        }
    }
}

/// The pack's eight-frame twinkle.
struct Twinkle: View {
    var color = "Pink"
    var scale: CGFloat = Art.scale
    /// Sparkles with different phases don't blink together.
    var phase = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("sparkles") private var sparkles = true

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.09)) { timeline in
            let tick = Int(timeline.date.timeIntervalSinceReferenceDate / 0.09)
            Pixels("Sparkle_\(color)_Twinkle_0\(reduceMotion ? 2 : (tick + phase) % 8)", scale: scale)
        }
        .frame(width: 11 * scale, height: 11 * scale)
        .opacity(sparkles ? 1 : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Hearts and sparkles that fly out once and fade.
struct SparkleBurst: View {
    @State private var flown = false

    var body: some View {
        ZStack {
            piece("Mini_Heart_Pink", x: -4, y: -34)
            piece("Tiny_Sparkle_Pink", x: -28, y: -20)
            piece("Sparkle_Yellow_Twinkle_02", x: 22, y: -24)
            piece("Mini_Heart_Pink", x: 26, y: 6)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { withAnimation(.easeOut(duration: 0.55)) { flown = true } }
    }

    private func piece(_ name: String, x: CGFloat, y: CGFloat) -> some View {
        Pixels(name)
            .offset(x: flown ? x : 0, y: flown ? y : 0)
            .opacity(flown ? 0 : 1)
    }
}

/// The cat blinks now and then, and looks happy for a moment after each finished row.
struct Mascot: View {
    let rows: Int
    @State private var happy = false
    @State private var cheers = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.15)) { timeline in
            let blinking = !reduceMotion && Int(timeline.date.timeIntervalSinceReferenceDate / 0.15) % 24 == 0
            Pixels("Face_Cat_White_" + (happy ? "Happy" : blinking ? "Blink" : "Normal"))
        }
        .frame(width: 36, height: 36)
        .accessibilityHidden(true)
        .onChange(of: rows) { old, new in
            guard new > old else { return }
            happy = true
            cheers += 1
            let latest = cheers
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                if latest == cheers { happy = false }
            }
        }
    }
}

/// A slow two-step bob along the diagonal, like a sleeping sprite breathing.
struct Breathe: ViewModifier {
    /// How far it moves each way, in points (one art pixel), and how long it rests in each spot, in seconds.
    static let distance: CGFloat = Art.scale
    static let step = 0.8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("breathing") private var breathing = true

    func body(content: Content) -> some View {
        TimelineView(.periodic(from: .now, by: Self.step)) { timeline in
            let up = breathing && !reduceMotion && Int(timeline.date.timeIntervalSinceReferenceDate / Self.step) % 2 == 1
            content.offset(x: up ? Self.distance : 0, y: up ? -Self.distance : 0)
        }
        // Room to move without being cut off at the window's edge.
        .padding(Self.distance)
    }
}
