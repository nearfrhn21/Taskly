import AppKit

public struct NotchGeometry {
    /// Returns the screen currently containing the mouse cursor, falling back to main / notch screen.
    public static func activeScreen() -> NSScreen {
        return screenForPoint(NSEvent.mouseLocation)
    }

    public static func screenForPoint(_ point: NSPoint) -> NSScreen {
        if let matching = NSScreen.screens.first(where: { $0.frame.contains(point) }) {
            return matching
        }
        return targetScreen()
    }

    public static func targetScreen() -> NSScreen {
        if let notchScreen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) {
            return notchScreen
        }
        if let main = NSScreen.main {
            return main
        }
        return NSScreen.screens.first ?? NSScreen()
    }

    public static func hasNotch(on screen: NSScreen) -> Bool {
        return screen.safeAreaInsets.top > 0
    }

    public static func notchHeight(on screen: NSScreen) -> CGFloat {
        if screen.safeAreaInsets.top > 0 {
            return screen.safeAreaInsets.top
        }
        let menuBarHeight = screen.frame.maxY - screen.visibleFrame.maxY
        return menuBarHeight > 0 ? menuBarHeight : 24
    }

    /// Top content padding inside the card:
    /// - Notch: clears the display's notch or menu bar height + 6pt breathing room
    /// - Dock / Floating: compact 34pt inset clearing the top-right utility buttons (and floating drag bar)
    public static func contentTopInset(on screen: NSScreen, location: PanelLocation = .notch) -> CGFloat {
        switch location {
        case .notch:
            return notchHeight(on: screen) + 6
        case .dock, .floating:
            return 34
        }
    }

    public static func notchEdges(on screen: NSScreen) -> (left: CGFloat, right: CGFloat, top: CGFloat, height: CGFloat) {
        let screenFrame = screen.frame
        let height = notchHeight(on: screen)
        let top = screenFrame.maxY

        if let auxLeft = screen.auxiliaryTopLeftArea, let auxRight = screen.auxiliaryTopRightArea, screen.safeAreaInsets.top > 0 {
            return (left: auxLeft.maxX, right: auxRight.minX, top: top, height: height)
        } else {
            let midX = screenFrame.midX
            return (left: midX - 90, right: midX + 90, top: top, height: height)
        }
    }

    public static func notchTriggerZone(on screen: NSScreen) -> CGRect {
        let edges = notchEdges(on: screen)
        let paddingX: CGFloat = 36
        let paddingY: CGFloat = hasNotch(on: screen) ? 8 : 4
        let x = edges.left - paddingX
        let width = (edges.right - edges.left) + (paddingX * 2)
        let y = edges.top - edges.height - paddingY
        let height = edges.height + paddingY
        return CGRect(x: x, y: y, width: width, height: height)
    }

    public static func rightWingsFrame(on screen: NSScreen, width: CGFloat = 150, height: CGFloat = 24) -> CGRect {
        let edges = notchEdges(on: screen)
        let x = hasNotch(on: screen) ? (edges.right + 6) : (screen.frame.midX - (width / 2.0))
        let y = edges.top - edges.height + ((edges.height - height) / 2.0)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    // Transparent margin around visible card/pill so drop shadows render smoothly without clipping
    public static let shadowMarginX: CGFloat = 32
    public static let shadowMarginTop: CGFloat = 24
    public static let shadowMarginBottom: CGFloat = 32

    /// Consistent height across MacBook, horizontal/vertical monitors, and 4K/5K displays using clamped shortest edge
    public static func minHeight(on screen: NSScreen) -> CGFloat {
        let shortEdge = min(screen.frame.width, screen.frame.height)
        return min(260, max(236, floor(shortEdge * 0.24)))
    }

    /// Consistent width scaled gently with the shortest edge so the panel keeps balanced proportions on all monitors
    public static func panelWidth(on screen: NSScreen) -> CGFloat {
        let shortEdge = min(screen.frame.width, screen.frame.height)
        let ideal = floor(shortEdge * 0.45)
        let clamped = min(500, max(480, ideal))
        // Never exceed 90% of screen width on narrow portrait displays
        return min(clamped, floor(screen.frame.width * 0.90))
    }

    // Maximum height cap if expanded
    public static func maxAllowedHeight(on screen: NSScreen) -> CGFloat {
        let shortEdge = min(screen.frame.width, screen.frame.height)
        return min(440, max(340, floor(shortEdge * 0.40)))
    }

    public static func panelFrame(
        on screen: NSScreen,
        location: PanelLocation = .notch,
        panelWidth: CGFloat? = nil,
        customHeight: CGFloat? = nil,
        floatingOrigin: CGPoint? = nil,
        dockAnchorPoint: CGPoint? = nil
    ) -> CGRect {
        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame
        let width = panelWidth ?? Self.panelWidth(on: screen)
        let minH = minHeight(on: screen)
        let maxH = maxAllowedHeight(on: screen)
        let contentHeight = min(maxH, max(minH, customHeight ?? minH))
        let topMargin: CGFloat = (location == .notch) ? 0 : shadowMarginTop
        let totalWidth = width + (shadowMarginX * 2)
        let totalHeight = contentHeight + topMargin + shadowMarginBottom

        switch location {
        case .notch:
            let x = screenFrame.midX - (totalWidth / 2.0)
            let y = screenFrame.maxY - totalHeight
            return CGRect(x: x, y: y, width: totalWidth, height: totalHeight)

        case .dock:
            // Detect Dock side (Bottom, Left, or Right) and anchor directly next to the Taskly Dock icon
            let isLeftDock = (visibleFrame.minX - screenFrame.minX) > 20
            let isRightDock = (screenFrame.maxX - visibleFrame.maxX) > 20

            let minX = visibleFrame.minX + 10 - shadowMarginX
            let maxX = max(minX, visibleFrame.maxX - 10 - totalWidth + shadowMarginX)
            let minY = visibleFrame.minY + 8 - shadowMarginBottom
            let maxY = max(minY, visibleFrame.maxY - 10 - totalHeight + shadowMarginTop)

            if isLeftDock {
                let targetY = (dockAnchorPoint?.y ?? visibleFrame.midY) - (totalHeight / 2.0)
                return CGRect(x: minX, y: min(maxY, max(minY, targetY)), width: totalWidth, height: totalHeight)
            } else if isRightDock {
                let targetY = (dockAnchorPoint?.y ?? visibleFrame.midY) - (totalHeight / 2.0)
                return CGRect(x: maxX, y: min(maxY, max(minY, targetY)), width: totalWidth, height: totalHeight)
            } else {
                // Standard bottom Dock: center right above the Taskly Dock icon, clamped neatly inside the screen
                let anchorX = dockAnchorPoint?.x ?? screenFrame.midX
                let targetX = anchorX - (totalWidth / 2.0)
                return CGRect(x: min(maxX, max(minX, targetX)), y: minY, width: totalWidth, height: totalHeight)
            }

        case .floating:
            if let saved = floatingOrigin {
                let candidate = CGRect(x: saved.x, y: saved.y, width: totalWidth, height: totalHeight)
                let hostScreen = NSScreen.screens.first(where: {
                    $0.frame.contains(CGPoint(x: candidate.midX, y: candidate.midY))
                }) ?? screen
                return clampFloatingFrame(candidate, to: hostScreen)
            }
            let x = visibleFrame.midX - (totalWidth / 2.0)
            let y = visibleFrame.midY - (totalHeight / 2.0) + 32
            return clampFloatingFrame(CGRect(x: x, y: y, width: totalWidth, height: totalHeight), to: screen)
        }
    }

    public static func clampFloatingFrame(_ frame: CGRect, to screen: NSScreen) -> CGRect {
        let sf = screen.visibleFrame
        let minX = sf.minX - shadowMarginX + 8
        let maxX = max(minX, sf.maxX - frame.width + shadowMarginX - 8)
        let minY = sf.minY - shadowMarginBottom + 8
        let maxY = max(minY, sf.maxY - frame.height + shadowMarginTop - 8)
        return CGRect(
            x: min(maxX, max(minX, frame.origin.x)),
            y: min(maxY, max(minY, frame.origin.y)),
            width: frame.width,
            height: frame.height
        )
    }

    public static func visiblePanelFrame(from windowFrame: CGRect, location: PanelLocation = .notch) -> CGRect {
        let topMargin: CGFloat = (location == .notch) ? 0 : shadowMarginTop
        return CGRect(
            x: windowFrame.minX + shadowMarginX,
            y: windowFrame.minY + shadowMarginBottom,
            width: windowFrame.width - (shadowMarginX * 2),
            height: windowFrame.height - shadowMarginBottom - topMargin
        )
    }

    /// Forgiving hover-out boundary: adds a subtle transparent slip buffer around the visible card
    /// so slight mouse slips past the edges don't accidentally close Taskly.
    public static func hoverKeepOpenFrame(
        from windowFrame: CGRect,
        location: PanelLocation = .notch,
        slipMarginX: CGFloat = 16,
        slipMarginBottom: CGFloat = 16
    ) -> CGRect {
        let visible = visiblePanelFrame(from: windowFrame, location: location)
        switch location {
        case .notch:
            return CGRect(
                x: visible.minX - slipMarginX,
                y: visible.minY - slipMarginBottom,
                width: visible.width + (slipMarginX * 2),
                height: visible.height + slipMarginBottom
            )
        case .dock:
            let dockBottomSlip: CGFloat = 26
            let dockTopSlip: CGFloat = 16
            return CGRect(
                x: visible.minX - slipMarginX,
                y: visible.minY - dockBottomSlip,
                width: visible.width + (slipMarginX * 2),
                height: visible.height + dockBottomSlip + dockTopSlip
            )
        case .floating:
            return visible.insetBy(dx: -slipMarginX, dy: -slipMarginBottom)
        }
    }

    public static func hoverTriggerFrame(
        on screen: NSScreen,
        location: PanelLocation = .notch,
        triggerWidth: CGFloat = 260,
        triggerHeight: CGFloat = 34
    ) -> CGRect {
        let screenFrame = screen.frame
        switch location {
        case .notch:
            let h = notchHeight(on: screen)
            let x = screenFrame.midX - (triggerWidth / 2.0)
            let y = screenFrame.maxY - h
            return CGRect(x: x, y: y, width: triggerWidth, height: h)
        case .dock, .floating:
            // Dock mode is embedded directly in the macOS Dock app icon (no floating edge pill)
            return .zero
        }
    }
}
