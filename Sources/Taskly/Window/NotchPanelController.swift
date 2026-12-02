import AppKit
import SwiftUI
import Combine

public final class NotchPanelController: ObservableObject {
    public static let shared = NotchPanelController()

    private var panel: NotchPanel?
    private var triggerPanel: NotchPanel?
    private var rightWingsPanel: NotchPanel?

    private var outsideClickMonitor: Any?
    private var mouseMoveMonitor: Any?
    private var mouseMoveLocalMonitor: Any?
    private var dragMonitor: Any?
    private var dragLocalMonitor: Any?
    private var mouseUpMonitor: Any?
    private var mouseUpLocalMonitor: Any?

    private var lastCheckedDragChangeCount: Int = -1
    private var lastCheckedDragWasImage: Bool = false
    private var isExternalImageDragActive: Bool = false
    private var lastTrackedScreenFrame: CGRect = .zero

    private var cancellables = Set<AnyCancellable>()

    private let panelWidth: CGFloat = 480
    private var currentHeight: CGFloat?
    public var isModalInteractionActive: Bool = false

    private init() {
        setupPanel()
        setupHoverTrigger()
        setupWings()
        setupOutsideClickMonitor()
        setupHoverOutsideMonitor()
        setupGlobalDragMonitor()
        setupScreenChangeObserver()
        setupWingsObservers()
    }

    private func setupPanel() {
        let screen = NotchGeometry.targetScreen()
        let initialFrame = NotchGeometry.panelFrame(on: screen)

        let newPanel = NotchPanel(contentRect: initialFrame)
        newPanel.onEscapePressed = { [weak self] in
            guard let self = self else { return }
            if !AppState.shared.isPinned {
                self.hide()
            }
        }

        let rootView = NotchContainerView()
            .environmentObject(AppState.shared)
            .environmentObject(TimerManager.shared)
            .environmentObject(CalendarManager.shared)
            .environmentObject(MoodboardManager.shared)

        let hostingView = DragAcceptingHostingView(rootView: rootView)
        hostingView.frame = NSRect(x: 0, y: 0, width: initialFrame.width, height: initialFrame.height)
        hostingView.autoresizingMask = [.width, .height]
        newPanel.contentView = hostingView

        self.panel = newPanel
    }

    private func setupHoverTrigger() {
        let screen = NotchGeometry.targetScreen()
        let triggerFrame = NotchGeometry.hoverTriggerFrame(on: screen)

        let trigger = NotchPanel(contentRect: triggerFrame)
        trigger.ignoresMouseEvents = false

        let trackingView = HoverTrackingView(
            onHover: { [weak self] in
                self?.show()
            },
            onDragEnter: { [weak self] in
                self?.showForDrag()
            }
        )
        trigger.contentView = trackingView
        trigger.orderFrontRegardless()

        self.triggerPanel = trigger
    }

    private func setupWings() {
        let screen = NotchGeometry.activeScreen()
        AppState.shared.activeScreenHasNotch = NotchGeometry.hasNotch(on: screen)
        let wingsFrame = NotchGeometry.rightWingsFrame(on: screen)

        let wingsP = NotchPanel(contentRect: wingsFrame)
        wingsP.ignoresMouseEvents = false

        let wingsView = RightNotchIndicatorsView()
            .environmentObject(AppState.shared)
            .environmentObject(TimerManager.shared)

        let hosting = HoverHostingView(
            rootView: wingsView,
            onHover: { [weak self] in
                self?.show()
            },
            onDragEnter: { [weak self] in
                self?.showForDrag()
            }
        )
        hosting.frame = NSRect(x: 0, y: 0, width: wingsFrame.width, height: wingsFrame.height)
        wingsP.contentView = hosting
        self.rightWingsPanel = wingsP

        updateWingsVisibility()
    }

    private func setupWingsObservers() {
        AppState.shared.$tasks
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateWingsVisibility()
            }
            .store(in: &cancellables)

        TimerManager.shared.$remainingSeconds
            .combineLatest(TimerManager.shared.$isRunning, TimerManager.shared.$isFinishedThresholdActive)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _, _, _ in
                self?.updateWingsVisibility()
            }
            .store(in: &cancellables)

        AppState.shared.$isPanelOpen
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateWingsVisibility()
            }
            .store(in: &cancellables)
    }

    public func updateWingsVisibility() {
        let isExpanded = AppState.shared.isPanelOpen

        if isExpanded {
            rightWingsPanel?.orderOut(nil)
            return
        }

        let activeTasks = AppState.shared.tasks.filter { !$0.isCompleted }.count
        let isTimerActive = TimerManager.shared.isTimerActive

        if activeTasks > 0 || isTimerActive {
            rightWingsPanel?.orderFrontRegardless()
        } else {
            rightWingsPanel?.orderOut(nil)
        }
    }

    private func setupOutsideClickMonitor() {
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self = self, let panel = self.panel, !self.isModalInteractionActive else { return }
            let clickLocation = NSEvent.mouseLocation
            let screen = NotchGeometry.screenForPoint(clickLocation)
            let triggerZone = NotchGeometry.notchTriggerZone(on: screen)

            if panel.isVisible {
                let visibleFrame = NotchGeometry.visiblePanelFrame(from: panel.frame)
                if !visibleFrame.contains(clickLocation) && !AppState.shared.isPinned {
                    DispatchQueue.main.async {
                        self.hide()
                    }
                }
            } else {
                if triggerZone.contains(clickLocation) {
                    DispatchQueue.main.async {
                        self.show()
                    }
                }
            }
        }
    }

    private func setupHoverOutsideMonitor() {
        mouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            self?.handleMouseLocation(NSEvent.mouseLocation)
        }

        mouseMoveLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            self?.handleMouseLocation(NSEvent.mouseLocation)
            return event
        }
    }

    private func setupGlobalDragMonitor() {
        dragMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged]) { [weak self] _ in
            self?.handleGlobalMouseDragged()
        }

        dragLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDragged]) { [weak self] event in
            self?.handleGlobalMouseDragged()
            return event
        }

        mouseUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] _ in
            self?.handleGlobalMouseUp()
        }

        mouseUpLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] event in
            self?.handleGlobalMouseUp()
            return event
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
                self.isExternalImageDragActive = true
                MoodboardManager.shared.isExternalDragActive = true
                self.showForDrag()
            }
        }
    }

    private func handleGlobalMouseUp() {
        guard isExternalImageDragActive else { return }

        // Brief delay so AppKit's performDragOperation completes before checking collapse
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak self] in
            guard let self = self else { return }
            self.isExternalImageDragActive = false
            self.lastCheckedDragWasImage = false
            MoodboardManager.shared.isExternalDragActive = false
            MoodboardManager.shared.isExternalDropHovered = false

            if let panel = self.panel, panel.isVisible, !AppState.shared.isPinned {
                let visibleFrame = NotchGeometry.visiblePanelFrame(from: panel.frame)
                if !visibleFrame.contains(NSEvent.mouseLocation) {
                    self.hide()
                }
            }
        }
    }

    private func handleMouseLocation(_ location: NSPoint) {
        guard let panel = panel, !AppState.shared.isPinned, !isModalInteractionActive, !isExternalImageDragActive else { return }

        let screen = NotchGeometry.screenForPoint(location)

        if panel.isVisible {
            let keepOpenFrame = NotchGeometry.hoverKeepOpenFrame(from: panel.frame)
            if !keepOpenFrame.contains(location) {
                hide()
            }
        } else {
            // Follow the active display as the cursor moves between monitors
            if screen.frame != lastTrackedScreenFrame {
                lastTrackedScreenFrame = screen.frame
                reposition(on: screen)
            }

            let triggerZone = NotchGeometry.notchTriggerZone(on: screen)
            if triggerZone.contains(location) {
                show(on: screen)
            }
        }
    }

    private func setupScreenChangeObserver() {
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in
                self?.lastTrackedScreenFrame = .zero
                self?.reposition(on: NotchGeometry.activeScreen())
            }
            .store(in: &cancellables)
    }

    public func reposition(on explicitScreen: NSScreen? = nil) {
        let screen = explicitScreen ?? NotchGeometry.activeScreen()
        lastTrackedScreenFrame = screen.frame

        AppState.shared.activeTopInset = NotchGeometry.contentTopInset(on: screen)
        AppState.shared.activeScreenHasNotch = NotchGeometry.hasNotch(on: screen)

        let frame = NotchGeometry.panelFrame(on: screen, customHeight: currentHeight)
        panel?.setFrame(frame, display: true)
        panel?.contentView?.frame = NSRect(origin: .zero, size: frame.size)

        let triggerFrame = NotchGeometry.hoverTriggerFrame(on: screen)
        triggerPanel?.setFrame(triggerFrame, display: true)

        let wingsFrame = NotchGeometry.rightWingsFrame(on: screen)
        rightWingsPanel?.setFrame(wingsFrame, display: true)

        updateWingsVisibility()
    }

    public func toggle() {
        if let panel = panel, panel.isVisible {
            hide()
        } else {
            show()
        }
    }

    /// Reveals the panel directly on the Board tab WITHOUT stealing focus from the app initiating the drag
    public func showForDrag() {
        guard let panel = panel else { return }
        let screen = NotchGeometry.activeScreen()

        AppState.shared.currentTab = .board
        isExternalImageDragActive = true
        MoodboardManager.shared.isExternalDragActive = true

        reposition(on: screen)

        if panel.isVisible {
            panel.orderFrontRegardless()
            return
        }

        AppState.shared.isPanelOpen = true
        updateWingsVisibility()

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

        AppState.shared.isPanelOpen = true
        updateWingsVisibility()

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

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.14
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0.0
        }, completionHandler: {
            panel.orderOut(nil)
            AppState.shared.isPanelOpen = false
            self.updateWingsVisibility()
        })
    }

    public func didFinishExternalDrop() {
        isExternalImageDragActive = false
        lastCheckedDragWasImage = false
        MoodboardManager.shared.isExternalDragActive = false
        MoodboardManager.shared.isExternalDropHovered = false
    }
}

// MARK: - Native AppKit Drag Destination Hosting View for Main Panel
private final class DragAcceptingHostingView<Content: View>: NSHostingView<Content> {
    required init(rootView: Content) {
        super.init(rootView: rootView)
        registerForDraggedTypes(MoodboardManager.supportedDraggedTypes)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        DispatchQueue.main.async {
            AppState.shared.currentTab = .board
            MoodboardManager.shared.isExternalDropHovered = true
        }
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        DispatchQueue.main.async {
            MoodboardManager.shared.isExternalDropHovered = false
        }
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

    override func concludeDragOperation(_ sender: NSDraggingInfo?) {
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

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        onDragEnter()
        return .copy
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

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        onDragEnter()
        return .copy
    }
}
