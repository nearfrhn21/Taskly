import AppKit
import SwiftUI

public final class SettingsWindowController: NSObject, NSWindowDelegate {
    public static let shared = SettingsWindowController()

    private var window: SettingsModalPanel?

    private override init() {
        super.init()
    }

    public var isVisible: Bool {
        window?.isVisible ?? false
    }

    public func toggle() {
        if isVisible {
            close()
        } else {
            open()
        }
    }

    public func open() {
        // Minimize the notch panel cleanly so the Settings modal sits front-and-center
        NotchPanelController.shared.hide()

        if window == nil {
            createWindow()
        }

        guard let win = window else { return }
        centerOnTargetScreen(win)

        AppState.shared.isShowingSettings = true
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    public func close() {
        window?.close()
        AppState.shared.isShowingSettings = false
    }

    private func createWindow() {
        let width: CGFloat = 456   // 400 modal + 28*2 shadow margin
        let height: CGFloat = 532  // 476 modal + 28*2 shadow margin

        let panel = SettingsModalPanel(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 4)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.onEscapePressed = { [weak self] in
            self?.close()
        }

        let rootView = SettingsView(onClose: { [weak self] in
            self?.close()
        })
        .environmentObject(AppState.shared)
        .environmentObject(CalendarManager.shared)

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = NSRect(x: 0, y: 0, width: width, height: height)
        panel.contentView = hostingView

        self.window = panel
    }

    private func centerOnTargetScreen(_ win: NSWindow) {
        let screen = NotchGeometry.activeScreen()
        let sf = screen.visibleFrame
        let size = win.frame.size
        let x = sf.midX - (size.width / 2.0)
        let y = sf.midY - (size.height / 2.0) + 40
        win.setFrameOrigin(NSPoint(x: x, y: y))
    }

    public func windowWillClose(_ notification: Notification) {
        AppState.shared.isShowingSettings = false
    }
}

private final class SettingsModalPanel: NSPanel {
    var onEscapePressed: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        onEscapePressed?()
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .scrollWheel, ScrollWheelRouter.handleScrollEvent(event, in: self) {
            return
        }
        super.sendEvent(event)
    }
}
