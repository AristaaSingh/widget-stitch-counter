# Crochet Counter!

A light and cute row and stitch counter for your macbook! Accessable from the macOS menu bar and can float above your other windows.

## Features

### Counting
- Separate counters for **rows** and **stitches**, up to 9999
- **Stitch steps:** add 1, 5, 10 or 20 stitches per press
- `−` always takes away one, (for fixing mistakes)
- macOS 'Frog' sound on button presses and arrow keys (mute it in Settings or by right-clicking the menu bar icon)
- **Five project slots**, each with its own name and counts: pick one under **Settings → Projects**, and use the wand button to rename it (Return or `Esc` finishes)
- **Reset** asks "sure?" first, so one stray click can't wipe your project
- Counts and settings are saved when you quit

### Keyboard Shortcuts
Click the counter (or open it from the menu bar), then:

| Key | Action |
|---|---|
| `↑` / `↓` | Add / remove a row |
| `→` / `←` | Add stitches (by your step) / remove one |
| `Esc` | Hide the counter |

### Window
- Can floats on top of other windows, including full-screen apps
- Drag the window background to move it, next time it opens back up where you left it
- Click the menu bar icon to show or hide it, right-click to quit
- Menu bar only, with no Dock icon. If you quit the app then find it again using macOS Spotlight Search. (Search 'StitchCounter'!)


## Build and run

This is an Xcode build!
Requires macOS 15 or later and Xcode.

Open `StitchCounter.xcodeproj` and press ⌘R, or build from the terminal:

```bash
./build.sh
open "build/Stitch Counter.app"
```

### Keep it on your Mac

To install the app so it opens from Spotlight without Xcode, run this from the project folder:

```bash
./build.sh && cp -R "build/Stitch Counter.app" /Applications/
```

## Built with

Swift, SwiftUI and AppKit, with no third-party code libraries.


## Art
- The UI artwork and pixel font are from the **[Kawaii Pixel GUI Pack](https://riclmbr.itch.io/kawaii-pixel-gui-pack-elements-frames-642-cute-pastel-ui-elements)** by **[Riclmbr](https://riclmbr.itch.io)**, purchased on [itch.io](https://itch.io). It is released under CC0 1.0.

See [CREDITS.md](CREDITS.md) for the file-by-file list.

**Settings** has one switch for all the animations and another for sound. Movement also stops when macOS **Reduce Motion** is on.

