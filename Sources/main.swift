import SwiftUI
import AppKit

/// Lets the first click press a button even while another app is in front.
final class ClickThroughHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let counts = Counts()
    private var statusItem: NSStatusItem!
    private var panel: CounterPanel!

    func applicationDidFinishLaunching(_ notification: Notification) {
        makePanel()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let button = statusItem.button!
        button.image = Art.menuBarImage
        button.toolTip = "Stitch counter (right-click for menu)"
        button.setAccessibilityLabel("Stitch counter")
        button.target = self
        button.action = #selector(statusItemClicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])

        panel.orderFrontRegardless()
    }

    /// Opening the app again from Finder brings the counter back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showPanel()
        return false
    }

    private func makePanel() {
        let view = ClickThroughHostingView(rootView: CounterView(counts: counts) { [weak self] in
            self?.panel.orderOut(nil)
        })
        panel = CounterPanel(contentRect: NSRect(origin: .zero, size: view.fittingSize),
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.contentView = view
        panel.counts = counts
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        // Start near the top right; afterwards, wherever it was last dragged.
        if !panel.setFrameUsingName("counter"), let screen = NSScreen.main?.visibleFrame {
            panel.setFrameTopLeftPoint(NSPoint(x: screen.maxX - panel.frame.width - 24, y: screen.maxY - 24))
        }
        // A remembered position may carry an older window size, so keep the corner and resize.
        let corner = NSPoint(x: panel.frame.minX, y: panel.frame.maxY)
        panel.setContentSize(view.fittingSize)
        panel.setFrameTopLeftPoint(corner)
        panel.setFrameAutosaveName("counter")
        keepOnScreen()
    }

    /// Pulls the counter back if a bigger design or a smaller display has left part of it off the edge.
    private func keepOnScreen() {
        guard let area = (panel.screen ?? NSScreen.main)?.visibleFrame else { return }
        var origin = panel.frame.origin
        origin.x = max(area.minX, min(origin.x, area.maxX - panel.frame.width))
        origin.y = max(area.minY, min(origin.y, area.maxY - panel.frame.height))
        panel.setFrameOrigin(origin)
    }

    private func showPanel() {
        keepOnScreen()
        panel.makeKeyAndOrderFront(nil)
    }

    @objc private func statusItemClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else {
            togglePanel()
        }
    }

    @objc private func togglePanel() {
        if panel.isVisible {
            panel.orderOut(nil)
        } else {
            showPanel()
        }
    }

    @objc private func toggleSound() {
        let on = UserDefaults.standard.object(forKey: "sound") as? Bool ?? true
        UserDefaults.standard.set(!on, forKey: "sound")
    }

    private func showMenu() {
        let menu = NSMenu()
        let toggle = NSMenuItem(title: panel.isVisible ? "Hide counter" : "Show counter",
                                action: #selector(togglePanel), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)
        let sound = NSMenuItem(title: "Sound", action: #selector(toggleSound), keyEquivalent: "")
        sound.target = self
        sound.state = UserDefaults.standard.object(forKey: "sound") as? Bool ?? true ? .on : .off
        menu.addItem(sound)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        // Attach the menu only for this click, so a left click still toggles.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }
}

let app = NSApplication.shared

// `--snapshot <file.png>` draws the counter to an image and exits, for checking the design.
if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "--snapshot" {
    MainActor.assumeIsolated {
        // Drawn through a real view, so AppKit pieces such as the hover detectors come out right.
        let view = NSHostingView(rootView: CounterView(counts: Counts(), close: {}))
        view.frame.size = view.fittingSize
        view.layoutSubtreeIfNeeded()
        // Twice as many pixels as points, like a Retina screen.
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width) * 2,
                                      pixelsHigh: Int(view.bounds.height) * 2, bitsPerSample: 8,
                                      samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        bitmap.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let data = bitmap.representation(using: .png, properties: [:])!
        try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
    }
    exit(0)
}

let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)  // menu bar only, no Dock icon
app.run()
