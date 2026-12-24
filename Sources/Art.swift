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
        image(name).flatMap { frame($0, width: width, height: height, left: left, top: top, right: right, bottom: bottom) }
    }

    static func frame(_ source: CGImage, width: Int, height: Int,
                      left: Int, top: Int, right: Int, bottom: Int) -> CGImage? {
        guard let context = canvas(width, height) else { return nil }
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

    /// A heart or star lifted off the window frame, with its centre in art pixels.
    struct Sticker {
        let image: CGImage
        let center: CGPoint
    }

    /// The sticker frame at a given size, with its hearts and stars separated so they can be drawn bigger.
    static func stickerFrame(width: Int, height: Int) -> (frame: CGImage?, stickers: [Sticker]) {
        guard let source = image("Frame_Sticker_Pink_Source_9Slice"),
              let context = canvas(source.width, source.height) else { return (nil, []) }
        let w = source.width, h = source.height, row = context.bytesPerRow
        context.draw(source, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return (nil, []) }
        let original = Array(UnsafeBufferPointer(start: data, count: row * h))

        // The colours that only the two stickers use.
        let heart = [0x7C2442, 0xFF96A2, 0xF25C70, 0xD63A5A]
        let star = [0x965E1E, 0xFACC42, 0xFFEA8A, 0xE49E28]
        func matches(_ x: Int, _ y: Int, _ colors: [Int]) -> Bool {
            let i = y * row + x * 4
            return original[i + 3] > 0 && colors.contains { color in
                (0..<3).allSatisfy { abs(Int(original[i + $0]) - (color >> (16 - 8 * $0) & 255)) <= 3 }
            }
        }

        var stickers: [Sticker] = []
        for colors in [heart, star] {
            // One of each sits in the top left corner, and another in the bottom right.
            for bottomRight in [false, true] {
                var points: [(x: Int, y: Int)] = []
                for y in 0..<h where (y >= h / 2) == bottomRight {
                    for x in 0..<w where (x >= w / 2) == bottomRight && matches(x, y, colors) {
                        points.append((x, y))
                    }
                }
                guard let minX = points.map(\.x).min(), let maxX = points.map(\.x).max(),
                      let minY = points.map(\.y).min(), let maxY = points.map(\.y).max(),
                      let cut = canvas(maxX - minX + 1, maxY - minY + 1),
                      let out = cut.data?.assumingMemoryBound(to: UInt8.self) else { continue }
                for point in points {
                    for channel in 0..<4 {
                        out[(point.y - minY) * cut.bytesPerRow + (point.x - minX) * 4 + channel] =
                            original[point.y * row + point.x * 4 + channel]
                        // Fill the hole from the matching spot in the plain corner opposite.
                        data[point.y * row + point.x * 4 + channel] =
                            original[point.y * row + (w - 1 - point.x) * 4 + channel]
                    }
                }
                let center = CGPoint(x: CGFloat(minX + maxX + 1) / 2 + CGFloat(bottomRight ? width - w : 0),
                                     y: CGFloat(minY + maxY + 1) / 2 + CGFloat(bottomRight ? height - h : 0))
                if let image = cut.makeImage() { stickers.append(Sticker(image: image, center: center)) }
            }
        }
        let plain = context.makeImage().flatMap {
            frame($0, width: width, height: height, left: 12, top: 12, right: 12, bottom: 12)
        }
        return (plain, stickers)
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
        guard let full = image("menu-bar-icon") else { return NSImage() }
        // Trim the empty margin so the drawing fills the menu bar.
        let art = full.cropping(to: visibleBounds(of: full)) ?? full
        let height: CGFloat = 18
        let size = NSSize(width: height * CGFloat(art.width) / CGFloat(art.height), height: height)
        return NSImage(cgImage: art, size: size)
    }

    /// The smallest rectangle holding every pixel that is more than faintly visible.
    private static func visibleBounds(of image: CGImage) -> CGRect {
        let width = image.width, height = image.height
        let everything = CGRect(x: 0, y: 0, width: width, height: height)
        guard let context = canvas(width, height) else { return everything }
        context.draw(image, in: everything)
        guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return everything }
        var box = CGRect.null
        for y in 0..<height {
            for x in 0..<width where data[y * context.bytesPerRow + x * 4 + 3] > 24 {
                box = box.union(CGRect(x: x, y: y, width: 1, height: 1))
            }
        }
        return box.isNull ? everything : box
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
