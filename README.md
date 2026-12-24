# Crochet Counter!

A cute pixel-art row and stitch counter that lives in the macOS menu bar and floats above your other windows.

## Features

### Counting
- Separate counters for **rows** and **stitches**, up to 9999
- **Stitch steps:** add 1, 5, 10 or 20 stitches per press
- `−` always takes away one, for fixing mistakes
- The macOS "Frog" sound on button presses and arrow keys (mute it in Settings or by right-clicking the menu bar icon)
- **Reset** asks "sure?" first, so one stray click can't wipe your project
- Counts and settings are saved when you quit

### Keyboard
Click the counter (or open it from the menu bar), then:

| Key | Action |
|---|---|
| `↑` / `↓` | Add / remove a row |
| `→` / `←` | Add stitches (by your step) / remove one |

### Window
- Floats on top of other windows, including full-screen apps
- Drag its background to move it; it remembers where you left it
- Click the menu bar icon to show or hide it; right-click to quit
- Menu bar only, with no Dock icon

### Cute details
- Kawaii pixel art with a holographic pastel frame
- A cat that blinks, and looks happy when you finish a row
- Twinkling sparkles, with a sparkle burst when you add
- A gentle two-step "breathing" bob for the window, and a little hop for the cat
- Hover and pressed states on the buttons

Sparkles, breathing and sound can be turned off in **Settings**. The bob and blinking also stop when macOS **Reduce Motion** is on.

## Build and run

Requires macOS 15 or later and Xcode.

Open `StitchCounter.xcodeproj` and press ⌘R, or build from the terminal:

```bash
./build.sh
open "build/Stitch Counter.app"
```

## Built with

Swift, SwiftUI and AppKit, with no third-party code libraries.

## Credits

See [CREDITS.md](CREDITS.md) for where the artwork and font come from.
