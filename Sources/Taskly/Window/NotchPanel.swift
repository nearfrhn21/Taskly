import AppKit
import SwiftUI

public final class NotchPanel: NSPanel {
    public var onEscapePressed: (() -> Void)?

    public init(contentRect: NSRect, levelOffset: Int = 3) {
        super.init(
            contentRect: contentRect,
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )

        // Sit above the macOS menu bar (level 24) & status bar (level 25),
        // while staying below context menus (.popUpMenu = 101) so the menu bar never slices across the panel on any display.
        self.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + levelOffset)
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.isMovable = false
        self.isMovableByWindowBackground = false
        self.hidesOnDeactivate = false
        self.titleVisibility = .hidden
        self.titlebarAppearsTransparent = true
    }

    public override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        return frameRect
    }

    public override var canBecomeKey: Bool {
        return true
    }

    public override var canBecomeMain: Bool {
        return true
    }

    public override func cancelOperation(_ sender: Any?) {
        onEscapePressed?()
    }

    public override func performKeyEquivalent(with event: NSEvent) -> Bool {
        // Intercept ⌘V directly when viewing the Board tab so pasting images, links, and hex colors always works
        if event.type == .keyDown {
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
            if flags == .command && chars == "v" && AppState.shared.currentTab == .board {
                MoodboardManager.shared.pasteFromClipboard()
                return true
            }
        }
        return super.performKeyEquivalent(with: event)
    }

    public override func sendEvent(_ event: NSEvent) {
        if event.type == .scrollWheel, ScrollWheelRouter.handleScrollEvent(event, in: self) {
            return
        }
        super.sendEvent(event)
    }
}

/// Ensures reliable trackpad + mouse-wheel scrolling inside borderless transparent NSPanels,
/// including translating vertical mouse-wheel scrolling on horizontal-only ScrollViews (e.g. Board).
enum ScrollWheelRouter {
    static func handleScrollEvent(_ event: NSEvent, in window: NSWindow) -> Bool {
        guard let contentView = window.contentView else { return false }
        let location = event.locationInWindow

        guard let scrollView = deepestScrollView(in: contentView, atWindowPoint: location) else {
            return false
        }

        // If hovering a horizontal-only scroll view (like Board or Calendar strip) and scrolling vertically with a mouse wheel,
        // translate vertical delta into smooth horizontal scrolling.
        if let docView = scrollView.documentView {
            let clipBounds = scrollView.contentView.bounds
            let docFrame = docView.frame
            let canScrollH = docFrame.width > clipBounds.width + 1
            let canScrollV = docFrame.height > clipBounds.height + 1

            if canScrollH && !canScrollV && abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX) && abs(event.scrollingDeltaX) < 0.5 {
                let delta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY : (event.scrollingDeltaY * 14.0)
                let maxX = max(0, docFrame.width - clipBounds.width)
                let targetX = min(maxX, max(0, clipBounds.origin.x - delta))
                scrollView.contentView.scroll(to: NSPoint(x: targetX, y: clipBounds.origin.y))
                scrollView.reflectScrolledClipView(scrollView.contentView)
                return true
            }
        }

        // If AppKit's normal hitTest missed the NSScrollView (e.g. transparent/non-hit-tested SwiftUI gaps),
        // route scrollWheel directly to the enclosing NSScrollView.
        let hitView = contentView.hitTest(location)
        if hitView == nil || !(hitView!.isDescendant(of: scrollView)) {
            scrollView.scrollWheel(with: event)
            return true
        }

        return false
    }

    private static func deepestScrollView(in view: NSView, atWindowPoint point: NSPoint) -> NSScrollView? {
        guard !view.isHidden, view.alphaValue > 0.01 else { return nil }
        let localPoint = view.convert(point, from: nil)
        guard view.bounds.contains(localPoint) else { return nil }

        for subview in view.subviews.reversed() {
            if let found = deepestScrollView(in: subview, atWindowPoint: point) {
                return found
            }
        }
        return view as? NSScrollView
    }
}
