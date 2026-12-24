import SwiftUI
import AppKit

enum Palette {
    static let ink = Color(red: 0.15, green: 0.13, blue: 0.36)
    static let purple = Color(red: 0.33, green: 0.29, blue: 0.72)
    static let yarn = Color(red: 0.50, green: 0.47, blue: 0.87)
    static let lilac = Color(red: 0.81, green: 0.80, blue: 0.96)
    static let cream = Color(red: 0.93, green: 0.93, blue: 1.0)
    static let pink = Color(red: 0.93, green: 0.58, blue: 0.69)
}

/// Sprites are rows of characters: each character is one pixel, "." is empty.
enum Sprites {
    static let yarnCat = [
        "...y........y.....",
        "...yy......yy.....",
        "...yyyyyyyyyy.....",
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

    static let colors: [Character: Color] = [
        "y": Palette.yarn, "l": Palette.lilac, "k": Palette.ink, "p": Palette.pink,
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
    func pixelFrame(fill: Color, border: Color = Palette.purple, width: CGFloat = 3) -> some View {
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
