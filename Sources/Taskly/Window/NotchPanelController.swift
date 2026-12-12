import AppKit
import SwiftUI
import Combine

public final class NotchPanelController: ObservableObject {
    public static let shared = NotchPanelController()

    private var panel: NotchPanel?
    private var panelDropContainer: PanelDropContainerView?
    private var triggerPanels: [NotchPanel] = []

    private var outsideClickMonitor: Any?
    private var mouseMoveMonitor: Any?
    private var mouseMoveLocalMonitor: Any?
    private var dragMonitor: Any?
    private var mouseUpMonitor: Any?
    private var mouseUpLocalMonitor: Any?

    private var lastCheckedDragChangeCount: Int = -1
    private var lastCheckedDragWasImage: Bool = false
    private var isExternalImageDragActive: Bool = false
    private var lastTrackedScreenFrame: CGRect = .zero
    private var windowMoveObserver: NSObjectProtocol?
    private var dockAnchorPoint: CGPoint?
    private var dockAnchorScreenFrame: CGRect = .zero
    private var lastOutsideHideTime: TimeInterval = 0
    private var lastOutsideHidePoint: NSPoint = .zero

    private var cancellables = Set<AnyCancellable>()

    private let panelWidth: CGFloat = 480
    private var currentHeight: CGFloat?
    public var isModalInteractionActive: Bool = false

    private init() {
        setupPanel()
        setupHoverTriggers()
        setupGlobalDragMonitor()
        setupScreenChangeObserver()
        setupPinObserver()
        setupLocationObserver()
    }

    deinit {
        removeExpandedMonitors()
        removeDragEndMonitors()
        if let dragMonitor {
            NSEvent.removeMonitor(dragMonitor)
        }
        if let windowMoveObserver {
            NotificationCenter.default.removeObserver(windowMoveObserver)
        }
    }

    private func setupPanel() {
        let screen = NotchGeometry.targetScreen()
        let location = AppState.shared.panelLocation
        let initialFrame = NotchGeometry.panelFrame(
            on: screen,
            location: location,
            floatingOrigin: AppState.shared.savedFloatingOrigin
        )

        let newPanel = NotchPanel(contentRect: initialFrame, levelOffset: 4)
        newPanel.isMovable = (location == .floating)
        newPanel.onEscapePressed = { [weak self] in
            guard let self = self else { return }
            if !AppState.shared.isPinned || AppState.shared.panelLocation == .floating {
                self.hide()
            }
        }

        let rootView = NotchContainerView()
            .environmentObject(AppState.shared)
            .environmentObject(TimerManager.shared)
            .environmentObject(CalendarManager.shared)
            .environmentObject(MoodboardManager.shared)

        let hostingView = NSHostingView(rootView: rootView)
        let containerView = PanelDropContainerView(
            frame: NSRect(origin: .zero, size: initialFrame.size),
            hostedView: hostingView
        )
        newPanel.contentView = containerView

        windowMoveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: newPanel,
            queue: .main
        ) { [weak newPanel] _ in
            guard let win = newPanel, AppState.shared.panelLocation == .floating else { return }
            AppState.shared.savedFloatingOrigin = win.frame.origin
        }

        self.panel = newPanel
        self.panelDropContainer = containerView
    }

    private func setupHoverTriggers() {
        for existing in triggerPanels {
            existing.orderOut(nil)
        }
        triggerPanels.removeAll()

        let location = AppState.shared.panelLocation
        // Only Notch mode uses top-edge hover triggers.
        // Dock mode lives directly inside the macOS Dock app icon; Floating mode stays open / toggles via hotkey.
        guard location == .notch else { return }

        let screens = NSScreen.screens.isEmpty ? [NotchGeometry.targetScreen()] : NSScreen.screens
        for screen in screens {
            let triggerFrame = NotchGeometry.hoverTriggerFrame(on: screen, location: .notch)
            guard triggerFrame.width > 0 && triggerFrame.height > 0 else { continue }

            let trigger = NotchPanel(contentRect: triggerFrame)
            trigger.ignoresMouseEvents = false

            let targetScreen = screen
            if NotchGeometry.hasNotch(on: screen) {
                let trackingView = HoverTrackingView(
                    onHover: { [weak self] in
                        self?.show(on: targetScreen)
                    },
                    onDragEnter: { [weak self] in
                        self?.showForDrag(on: targetScreen)
                    }
                )
                trigger.contentView = trackingView
            } else {
                // Non-notch display: render a subtle top-center handle pill inside the hover trigger
                let handleView = NonNotchHandleView()
                    .environmentObject(AppState.shared)
                let hosting = HoverHostingView(
                    rootView: handleView,
                    onHover: { [weak self] in
                        self?.show(on: targetScreen)
                    },
                    onDragEnter: { [weak self] in
                        self?.showForDrag(on: targetScreen)
                    }
                )
                hosting.frame = NSRect(origin: .zero, size: triggerFrame.size)
                trigger.contentView = hosting
            }

            if panel?.isVisible != true {
                trigger.orderFrontRegardless()
            }
            triggerPanels.append(trigger)
        }
    }

    private func setTriggerPanelsVisible(_ visible: Bool) {
        for trigger in triggerPanels {
            if visible {
                trigger.orderFrontRegardless()
            } else {
                trigger.orderOut(nil)
            }
        }
    }

    private func setupPinObserver() {
        AppState.shared.$isPinned
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isPinned in
                guard let self = self, let panel = self.panel, panel.isVisible else { return }
                if isPinned {
                    self.removeExpandedMonitors()
                } else {
                    self.installExpandedMonitors()
                }
            }
            .store(in: &cancellables)
    }

    private func setupLocationObserver() {
        AppState.shared.$panelLocation
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.applyLocationChange(showPreview: true)
            }
            .store(in: &cancellables)
    }

    public func applyActivationPolicy(for location: PanelLocation) {
        let desired: NSApplication.ActivationPolicy = (location == .dock) ? .regular : .accessory
        if NSApp.activationPolicy() != desired {
            NSApp.setActivationPolicy(desired)
        }
        if desired == .regular {
            Self.applyAppIconToDock()
        }
    }

    public static func applyAppIconToDock() {
        if let icnsURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: icnsURL) {
            NSApp.applicationIconImage = icon
            return
        }
        if let customPng = IconRegistry.shared.customImage(path: "AppIcon/AppIcon", isTemplate: false) {
            NSApp.applicationIconImage = customPng
        }
    }

    public func applyLocationChange(showPreview: Bool = true) {
        let location = AppState.shared.panelLocation
        applyActivationPolicy(for: location)

        panel?.isMovable = (location == .floating)
        setupHoverTriggers()

        if location == .floating || AppState.shared.isPinned {
            removeExpandedMonitors()
        }

        let screen = NotchGeometry.activeScreen()
        reposition(on: screen)

        if showPreview {
            if let panel = panel {
                setTriggerPanelsVisible(false)
                AppState.shared.isPanelOpen = true
                if location != .floating && !AppState.shared.isPinned {
                    installExpandedMonitors()
                }
                panel.alphaValue = 1.0
                if AppState.shared.isShowingSettings {
                    // Show live preview without stealing focus from the open Settings modal
                    panel.orderFrontRegardless()
                } else {
                    panel.makeKeyAndOrderFront(nil)
                    NSApp.activate(ignoringOtherApps: true)
                }
            }
        }
    }

    /// Called when the user clicks Taskly's app icon in the macOS Dock.
    public func handleDockIconClick() {
        let clickPoint = NSEvent.mouseLocation
        let clickScreen = NotchGeometry.screenForPoint(clickPoint)

        // Prevent bounce if an outside-click on the Dock icon just closed Taskly a split-second earlier
        let elapsedSinceOutsideHide = ProcessInfo.processInfo.systemUptime - lastOutsideHideTime
        let distToLastHide = hypot(clickPoint.x - lastOutsideHidePoint.x, clickPoint.y - lastOutsideHidePoint.y)
        if panel?.isVisible != true && elapsedSinceOutsideHide < 0.45 && distToLastHide < 48 {
            lastOutsideHideTime = 0
            return
        }

        if let panel = panel, panel.isVisible {
            hide()
            return
        }

        // Anchor Taskly directly above (or beside) the clicked Taskly Dock icon
        dockAnchorPoint = clickPoint
        dockAnchorScreenFrame = clickScreen.frame
        show(on: clickScreen)
    }

    private func installExpandedMonitors() {
        let location = AppState.shared.panelLocation
        guard !AppState.shared.isPinned && location != .floating else {
            removeExpandedMonitors()
            return
        }

        if outsideClickMonitor == nil {
            outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                guard let self = self, let panel = self.panel, panel.isVisible,
                      !self.isModalInteractionActive,
                      !AppState.shared.isShowingSettings,
                      !AppState.shared.isPinned,
                      AppState.shared.panelLocation != .floating else { return }
                let clickLocation = NSEvent.mouseLocation
                let visibleFrame = NotchGeometry.visiblePanelFrame(from: panel.frame, location: AppState.shared.panelLocation)
                if !visibleFrame.contains(clickLocation) {
                    self.lastOutsideHideTime = ProcessInfo.processInfo.systemUptime
                    self.lastOutsideHidePoint = clickLocation
                    DispatchQueue.main.async {
                        self.hide()
                    }
                }
            }
        }

        // Only Notch mode auto-collapses on hover-out.
        // Dock mode opens by clicking the Dock app icon and stays open until clicking outside, Esc, or clicking the Dock icon again.
        if location == .notch {
            if mouseMoveMonitor == nil {
                mouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
                    self?.handleExpandedMouseLocation(NSEvent.mouseLocation)
                }
            }

            if mouseMoveLocalMonitor == nil {
                mouseMoveLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
                    self?.handleExpandedMouseLocation(NSEvent.mouseLocation)
                    return event
                }
            }
        } else {
            if let monitor = mouseMoveMonitor {
                NSEvent.removeMonitor(monitor)
                mouseMoveMonitor = nil
            }
            if let monitor = mouseMoveLocalMonitor {
                NSEvent.removeMonitor(monitor)
                mouseMoveLocalMonitor = nil
            }
        }
    }

    private func removeExpandedMonitors() {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
        if let monitor = mouseMoveMonitor {
            NSEvent.removeMonitor(monitor)
            mouseMoveMonitor = nil
        }
        if let monitor = mouseMoveLocalMonitor {
            NSEvent.removeMonitor(monitor)
            mouseMoveLocalMonitor = nil
        }
    }

    private func setupGlobalDragMonitor() {
        dragMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged]) { [weak self] _ in
            self?.handleGlobalMouseDragged()
        }
    }

    private func installDragEndMonitors() {
        if mouseUpMonitor == nil {
            mouseUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] _ in
                self?.handleGlobalMouseUp()
            }
        }
        if mouseUpLocalMonitor == nil {
            mouseUpLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] event in
                self?.handleGlobalMouseUp()
                return event
            }
        }
    }

    private func removeDragEndMonitors() {
        if let monitor = mouseUpMonitor {
            NSEvent.removeMonitor(monitor)
            mouseUpMonitor = nil
        }
        if let monitor = mouseUpLocalMonitor {
            NSEvent.removeMonitor(monitor)
            mouseUpLocalMonitor = nil
        }
    }

    private func handleGlobalMouseDragged() {
        guard !isModalInteractionActive else { return }
        let dragPB = NSPasteboard(name: .drag)
        let currentCount = dragPB.changeCount

        // Only inspect pasteboard types when the drag pasteboard actually changes
        if currentCount != lastCheckedDragChangeCount {
            lastCheckedDragChangeCount = currentCount
            lastCheckedDragWasImage = MoodboardManager.shared.containsDraggableImage(dragPB)
        }

        if lastCheckedDragWasImage && !isExternalImageDragActive {
            DispatchQueue.main.async {
                self.showForDrag()
            }
        }
    }

    private func handleGlobalMouseUp() {
        guard isExternalImageDragActive else {
            removeDragEndMonitors()
            return
        }

        // Brief delay so AppKit's performDragOperation completes before checking collapse
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak self] in
            guard let self = self else { return }
            self.isExternalImageDragActive = false
            self.lastCheckedDragWasImage = false
            self.panelDropContainer?.isDropOverlayActive = false
            self.removeDragEndMonitors()
            MoodboardManager.shared.isExternalDragActive = false
            MoodboardManager.shared.isExternalDropHovered = false

            if let panel = self.panel, panel.isVisible, !AppState.shared.isPinned, AppState.shared.panelLocation != .floating {
                let visibleFrame = NotchGeometry.visiblePanelFrame(from: panel.frame, location: AppState.shared.panelLocation)
                if !visibleFrame.contains(NSEvent.mouseLocation) {
                    self.hide()
                }
            }
        }
    }

    private func handleExpandedMouseLocation(_ location: NSPoint) {
        clearStaleDragStateIfNeeded()
        guard let panel = panel, panel.isVisible,
              !AppState.shared.isPinned,
              !AppState.shared.isShowingSettings,
              AppState.shared.panelLocation == .notch,
              !isModalInteractionActive,
              !isExternalImageDragActive else { return }

        let keepOpenFrame = NotchGeometry.hoverKeepOpenFrame(from: panel.frame, location: .notch)
        if !keepOpenFrame.contains(location) {
            hide()
        }
    }

    private func setupScreenChangeObserver() {
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in
                self?.lastTrackedScreenFrame = .zero
                self?.dockAnchorPoint = nil
                self?.setupHoverTriggers()
                self?.reposition(on: NotchGeometry.activeScreen())
            }
            .store(in: &cancellables)
    }

    public func reposition(on explicitScreen: NSScreen? = nil) {
        let screen = explicitScreen ?? NotchGeometry.activeScreen()
        let location = AppState.shared.panelLocation
        lastTrackedScreenFrame = screen.frame

        AppState.shared.activeTopInset = NotchGeometry.contentTopInset(on: screen, location: location)
        AppState.shared.activeScreenHasNotch = NotchGeometry.hasNotch(on: screen)

        let activeDockAnchor: CGPoint? = (dockAnchorScreenFrame == screen.frame) ? dockAnchorPoint : nil
        let frame = NotchGeometry.panelFrame(
            on: screen,
            location: location,
            customHeight: currentHeight,
            floatingOrigin: AppState.shared.savedFloatingOrigin,
            dockAnchorPoint: activeDockAnchor
        )
        panel?.isMovable = (location == .floating)
        panel?.setFrame(frame, display: true)
        panel?.contentView?.frame = NSRect(origin: .zero, size: frame.size)
    }

    public func toggle() {
        if let panel = panel, panel.isVisible {
            hide()
        } else {
            show()
        }
    }

    /// Reveals the panel directly on the Board tab WITHOUT stealing focus from the app initiating the drag
    public func showForDrag(on explicitScreen: NSScreen? = nil) {
        guard let panel = panel else { return }
        let screen = explicitScreen ?? NotchGeometry.activeScreen()

        AppState.shared.currentTab = .board
        isExternalImageDragActive = true
        panelDropContainer?.isDropOverlayActive = true
        MoodboardManager.shared.isExternalDragActive = true
        installDragEndMonitors()
        installExpandedMonitors()

        reposition(on: screen)
        setTriggerPanelsVisible(false)

        if panel.isVisible {
            panel.orderFrontRegardless()
            return
        }

        AppState.shared.isPanelOpen = true

        panel.alphaValue = 0.0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1.0
        }
    }

    public func show(on explicitScreen: NSScreen? = nil) {
        guard let panel = panel, !panel.isVisible else { return }
        let screen = explicitScreen ?? NotchGeometry.activeScreen()
        reposition(on: screen)
        setTriggerPanelsVisible(false)

        AppState.shared.isPanelOpen = true
        installExpandedMonitors()

        panel.alphaValue = 0.0
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1.0
        }
    }

    public func hide() {
        guard let panel = panel, panel.isVisible else { return }
        removeExpandedMonitors()
        didFinishExternalDrop()
        panel.makeFirstResponder(nil)
        NSCursor.arrow.set()
        StorageManager.shared.saveNotesImmediately(AppState.shared.notes)

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.14
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0.0
        }, completionHandler: {
            panel.orderOut(nil)
            AppState.shared.isPanelOpen = false
            self.setTriggerPanelsVisible(true)
        })
    }

    public func didFinishExternalDrop() {
        isExternalImageDragActive = false
        lastCheckedDragWasImage = false
        panelDropContainer?.isDropOverlayActive = false
        removeDragEndMonitors()
        MoodboardManager.shared.isExternalDragActive = false
        MoodboardManager.shared.isExternalDropHovered = false
    }

    public func clearStaleDragStateIfNeeded() {
        guard (NSEvent.pressedMouseButtons & 1) == 0 else { return }
        if isExternalImageDragActive || MoodboardManager.shared.isExternalDragActive || MoodboardManager.shared.isExternalDropHovered {
            didFinishExternalDrop()
        }
    }
}

// MARK: - Native AppKit Full-Area Drop Container for Main Panel
private final class PanelDropContainerView: NSView {
    private let hostedView: NSView
    var isDropOverlayActive: Bool = false

    init(frame frameRect: NSRect, hostedView: NSView) {
        self.hostedView = hostedView
        super.init(frame: frameRect)
        autoresizingMask = [.width, .height]

        hostedView.frame = bounds
        hostedView.autoresizingMask = [.width, .height]
        addSubview(hostedView)

        registerForDraggedTypes(MoodboardManager.supportedDraggedTypes)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        hostedView.frame = bounds
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        if isDropOverlayActive {
            // Only intercept hit-testing while a drag is actively in progress (primary button held down).
            // Never block scrollWheel, hover, or normal clicks if macOS swallowed a global mouseUp.
            if (NSEvent.pressedMouseButtons & 1) != 0 {
                return bounds.contains(point) ? self : nil
            } else {
                isDropOverlayActive = false
                DispatchQueue.main.async {
                    NotchPanelController.shared.clearStaleDragStateIfNeeded()
                }
            }
        }
        return super.hitTest(point)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        isDropOverlayActive = true
        DispatchQueue.main.async {
            AppState.shared.currentTab = .board
            MoodboardManager.shared.isExternalDropHovered = true
        }
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        isDropOverlayActive = true
        if !MoodboardManager.shared.isExternalDropHovered || AppState.shared.currentTab != .board {
            DispatchQueue.main.async {
                AppState.shared.currentTab = .board
                MoodboardManager.shared.isExternalDropHovered = true
            }
        }
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        isDropOverlayActive = MoodboardManager.shared.isExternalDragActive
        DispatchQueue.main.async {
            MoodboardManager.shared.isExternalDropHovered = false
        }
    }

    override func draggingEnded(_ sender: NSDraggingInfo) {
        isDropOverlayActive = false
        DispatchQueue.main.async {
            MoodboardManager.shared.isExternalDropHovered = false
        }
    }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        return true
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let handled = MoodboardManager.shared.handleDraggingPasteboard(sender.draggingPasteboard)
        isDropOverlayActive = false
        DispatchQueue.main.async {
            NotchPanelController.shared.didFinishExternalDrop()
        }
        return handled
    }

    override func concludeDragOperation(_ sender: NSDraggingInfo?) {
        isDropOverlayActive = false
        DispatchQueue.main.async {
            NotchPanelController.shared.didFinishExternalDrop()
        }
    }
}

// MARK: - Hover & Drag Trigger Views
private final class HoverTrackingView: NSView {
    private let onHover: () -> Void
    private let onDragEnter: () -> Void
    private var trackingArea: NSTrackingArea?

    init(onHover: @escaping () -> Void, onDragEnter: @escaping () -> Void) {
        self.onHover = onHover
        self.onDragEnter = onDragEnter
        super.init(frame: .zero)
        registerForDraggedTypes(MoodboardManager.supportedDraggedTypes)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingArea {
            removeTrackingArea(existing)
        }
        let options: NSTrackingArea.Options = [.mouseEnteredAndExited, .activeAlways, .inVisibleRect]
        let area = NSTrackingArea(rect: bounds, options: options, owner: self, userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        onHover()
    }

    override func mouseDown(with event: NSEvent) {
        onHover()
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        onDragEnter()
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        return .copy
    }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        return true
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let handled = MoodboardManager.shared.handleDraggingPasteboard(sender.draggingPasteboard)
        DispatchQueue.main.async {
            NotchPanelController.shared.didFinishExternalDrop()
        }
        return handled
    }
}

private final class HoverHostingView<Content: View>: NSHostingView<Content> {
    private let onHover: () -> Void
    private let onDragEnter: () -> Void
    private var trackingArea: NSTrackingArea?

    init(rootView: Content, onHover: @escaping () -> Void, onDragEnter: @escaping () -> Void) {
        self.onHover = onHover
        self.onDragEnter = onDragEnter
        super.init(rootView: rootView)
        registerForDraggedTypes(MoodboardManager.supportedDraggedTypes)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    required init(rootView: Content) {
        fatalError("init(rootView:) has not been implemented")
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingArea {
            removeTrackingArea(existing)
        }
        let options: NSTrackingArea.Options = [.mouseEnteredAndExited, .activeAlways, .inVisibleRect]
        let area = NSTrackingArea(rect: bounds, options: options, owner: self, userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        onHover()
    }

    override func mouseDown(with event: NSEvent) {
        onHover()
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        onDragEnter()
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        return .copy
    }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        return true
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let handled = MoodboardManager.shared.handleDraggingPasteboard(sender.draggingPasteboard)
        DispatchQueue.main.async {
            NotchPanelController.shared.didFinishExternalDrop()
        }
        return handled
    }
}
