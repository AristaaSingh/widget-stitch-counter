import SwiftUI
import AppKit

enum Palette {
    static let ink = Color(red: 0.36, green: 0.10, blue: 0.27)
    static let rose = Color(red: 0.80, green: 0.27, blue: 0.51)
    static let yarn = Color(red: 0.96, green: 0.55, blue: 0.72)
    static let blush = Color(red: 0.99, green: 0.81, blue: 0.88)
    static let cream = Color(red: 1.0, green: 0.94, blue: 0.97)
    static let cheek = Color(red: 0.91, green: 0.36, blue: 0.55)
    static let gold = Color(red: 0.96, green: 0.70, blue: 0.26)
    static let lavender = Color(red: 0.72, green: 0.60, blue: 0.92)
}

/// Sprites are rows of characters: each character is one pixel, "." is empty.
enum Sprites {
    static let yarnCat = [
        "...y.....bb...bb..",
        "...yy....bbblbbb..",
        "...yyyyyybbyyybb..",
        "..yylllyyyyyyy....",
        ".yylyyyyylllyyy...",
        ".ylyyyyyyyyyyly...",
        "yyyyyyyyyyyyyyyy..",
        "yyyykyyyyyykyyyy..",
        "yyppkyyyyyykppyy..",
        "yyyyyyykkyyyyyyy..",
        ".yyyyyyyyyyyyyy...",
        ".yyllyyyyyyllyy.y.",
        "..yyyllllllyyy.y.y",
        "....yyyyyyyyyyy...",
    ]

    /// Single-colour ball for the menu bar.
    static let menuYarn = [
        "....#####....",
        "..##..#..##..",
        ".#...#..#..#.",
        ".#..#..#...#.",
        "#..#..#..#..#",
        "#.#..#..#...#",
        "##..#..#..#.#",
        "#..#..#..#..#",
        "#.....#..#..#",
        ".#...#..#..#.",
        ".#......#..#.",
        "..##.....##..",
        "....#####.###",
    ]

    static let sparkle = [
        "..#..",
        "..#..",
        "##.##",
        "..#..",
        "..#..",
    ]

    static let twinkle = [
        ".#.",
        "#.#",
        ".#.",
    ]

    static let heart = [
        ".#.#.",
        "#####",
        "#####",
        ".###.",
        "..#..",
    ]

    static let colors: [Character: Color] = [
        "y": Palette.yarn, "l": Palette.blush, "k": Palette.ink, "p": Palette.cheek, "b": Palette.rose,
    ]

    static let font: [Character: [String]] = [
        "0": ["###", "#.#", "#.#", "#.#", "###"],
        "1": [".#.", "##.", ".#.", ".#.", "###"],
        "2": ["###", "..#", "###", "#..", "###"],
        "3": ["###", "..#", "###", "..#", "###"],
        "4": ["#.#", "#.#", "###", "..#", "..#"],
        "5": ["###", "#..", "###", "..#", "###"],
        "6": ["###", "#..", "###", "#.#", "###"],
        "7": ["###", "..#", "..#", ".#.", ".#."],
        "8": ["###", "#.#", "###", "#.#", "###"],
        "9": ["###", "#.#", "###", "..#", "###"],
        "A": [".#.", "#.#", "###", "#.#", "#.#"],
        "C": ["###", "#..", "#..", "#..", "###"],
        "E": ["###", "#..", "##.", "#..", "###"],
        "H": ["#.#", "#.#", "###", "#.#", "#.#"],
        "I": ["###", ".#.", ".#.", ".#.", "###"],
        "O": ["###", "#.#", "#.#", "#.#", "###"],
        "R": ["##.", "#.#", "##.", "#.#", "#.#"],
        "S": [".##", "#..", ".#.", "..#", "##."],
        "T": ["###", ".#.", ".#.", ".#.", ".#."],
        "U": ["#.#", "#.#", "#.#", "#.#", "###"],
        "W": ["#...#", "#...#", "#.#.#", "#.#.#", ".#.#."],
        "?": ["###", "..#", ".#.", "...", ".#."],
        "+": ["..#..", "..#..", "#####", "..#..", "..#.."],
        "-": [".....", ".....", "#####", ".....", "....."],
        "x": ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
        " ": ["..", "..", "..", "..", ".."],
    ]
}

struct Sprite: View {
    let rows: [String]
    let pixel: CGFloat
    /// Paints every filled pixel this colour; otherwise colours come from the palette.
    var tint: Color? = nil

    var body: some View {
        Canvas { context, _ in
            for (y, row) in rows.enumerated() {
                for (x, key) in row.enumerated() where key != "." {
                    let rect = CGRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel, height: pixel)
                    context.fill(Path(rect), with: .color(tint ?? Sprites.colors[key] ?? Palette.ink))
                }
            }
        }
        .frame(width: CGFloat(rows.map(\.count).max() ?? 0) * pixel, height: CGFloat(rows.count) * pixel)
    }
}

struct PixelText: View {
    let text: String
    let pixel: CGFloat
    var color: Color = Palette.ink

    var body: some View {
        HStack(spacing: pixel) {
            ForEach(Array(text.enumerated()), id: \.offset) { _, character in
                Sprite(rows: Sprites.font[character] ?? [], pixel: pixel, tint: color)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// A sparkle that swaps between big and small, like a two-frame game sprite.
struct Twinkle: View {
    var color: Color = Palette.gold
    var pixel: CGFloat = 2
    /// Sparkles with different phases don't blink together.
    var phase = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.6)) { timeline in
            let frame = reduceMotion ? 0 : (Int(timeline.date.timeIntervalSinceReferenceDate / 0.6) + phase) % 3
            Sprite(rows: frame == 2 ? Sprites.twinkle : Sprites.sparkle, pixel: pixel, tint: color)
                .frame(width: 5 * pixel, height: 5 * pixel)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Hearts and sparkles that fly out once and fade.
struct SparkleBurst: View {
    @State private var flown = false

    var body: some View {
        ZStack {
            piece(Sprites.heart, Palette.cheek, x: -4, y: -34)
            piece(Sprites.sparkle, Palette.gold, x: -28, y: -20)
            piece(Sprites.sparkle, Palette.lavender, x: 22, y: -24)
            piece(Sprites.twinkle, Palette.rose, x: 26, y: 6)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { withAnimation(.easeOut(duration: 0.55)) { flown = true } }
    }

    private func piece(_ rows: [String], _ color: Color, x: CGFloat, y: CGFloat) -> some View {
        Sprite(rows: rows, pixel: 2, tint: color)
            .offset(x: flown ? x : 0, y: flown ? y : 0)
            .opacity(flown ? 0 : 1)
    }
}

/// A rectangle with its corner pixels notched out.
struct PixelBox: Shape {
    var notch: CGFloat = 4

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addRect(r.insetBy(dx: notch, dy: 0))
        p.addRect(r.insetBy(dx: 0, dy: notch))
        return p
    }
}

extension View {
    func pixelFrame(fill: Color, border: Color = Palette.rose, width: CGFloat = 3) -> some View {
        background {
            ZStack {
                PixelBox().fill(border)
                PixelBox(notch: 3).fill(fill).padding(width)
            }
        }
    }
}

func menuBarImage() -> NSImage {
    let rows = Sprites.menuYarn
    let pixel: CGFloat = 1.25
    let size = NSSize(width: CGFloat(rows[0].count) * pixel, height: CGFloat(rows.count) * pixel)
    let image = NSImage(size: size, flipped: true) { _ in
        NSColor.black.setFill()
        for (y, row) in rows.enumerated() {
            for (x, key) in row.enumerated() where key != "." {
                NSRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel, height: pixel).fill()
            }
        }
        return true
    }
    image.isTemplate = true  // follows light and dark menu bars
    return image
}
