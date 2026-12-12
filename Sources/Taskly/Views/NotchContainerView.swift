import SwiftUI
import AppKit

public struct NotchContainerView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var timerManager: TimerManager
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var moodboard: MoodboardManager

    @State private var isHoveringDragBar: Bool = false
    @State private var isHoveringMinimize: Bool = false

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let isNotchMode = (appState.panelLocation == .notch)
        let isFloatingMode = (appState.panelLocation == .floating)

        VStack(spacing: 12) {
            // Main Card:
            // - Notch mode: flat top edge blending into display notch / menu bar with 32pt bottom corners
            // - Dock & Floating modes: all-around 26pt squircle card
            ZStack(alignment: .top) {
                if !appState.hasCompletedOnboarding {
                    OnboardingView {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                            appState.completeOnboarding(opening: .task)
                        }
                    }
                    .transition(.opacity)
                } else {
                    switch appState.currentTab {
                    case .task:
                        TasksView()
                            .transition(.opacity)
                    case .notes:
                        NotesView()
                            .transition(.opacity)
                    case .board:
                        MoodboardView()
                            .transition(.opacity)
                    case .timer:
                        TimerView()
                            .transition(.opacity)
                    case .calendar:
                        CalendarView()
                            .transition(.opacity)
                    }
                }

                // Floating Mode Top Chrome: subtle top-left minimize button + center-top drag handle
                if isFloatingMode {
                    floatingTopBar(palette: palette)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                ZStack {
                    // Always keep an opaque, hit-testable base so scrollWheel and clicks never fall through transparent NSPanel
                    palette.panelBackground

                    switch palette.theme {
                    case .spiderVerse:
                        SpiderVersePanelBackdrop()
                    case .dark, .light:
                        EmptyView()
                    }
                }
            )
            .clipShape(
                isNotchMode
                    ? AnyShape(RoundedCorner(radius: 32, corners: [.bottomLeft, .bottomRight]))
                    : AnyShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            )
            .overlay(
                Group {
                    if isNotchMode {
                        BottomOpenBorder(radius: 32)
                            .stroke(palette.borderColor, lineWidth: 0.75)
                    } else {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(palette.borderColor, lineWidth: 0.75)
                    }
                }
            )
            .shadow(color: Color.black.opacity(palette.isLight ? 0.11 : 0.28), radius: 12, x: 0, y: 4)

            // Centered Floating Bottom Navigation Pill + Detached Settings Circle
            BottomNavPill(currentTab: $appState.currentTab)
                .shadow(color: Color.black.opacity(palette.isLight ? 0.08 : 0.22), radius: 8, x: 0, y: 3)
                .padding(.bottom, 2)
        }
        .padding(.top, isNotchMode ? 0 : NotchGeometry.shadowMarginTop)
        .padding(.horizontal, NotchGeometry.shadowMarginX)
        .padding(.bottom, NotchGeometry.shadowMarginBottom)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onChange(of: appState.isPanelOpen) { isOpen in
            if !isOpen {
                isHoveringDragBar = false
                isHoveringMinimize = false
            }
        }
        // Global tab & settings shortcuts
        .background(
            Group {
                Button("") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        appState.completeOnboarding(opening: .task)
                    }
                }
                .keyboardShortcut("1", modifiers: .command)
                Button("") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        appState.completeOnboarding(opening: .notes)
                    }
                }
                .keyboardShortcut("2", modifiers: .command)
                Button("") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        appState.completeOnboarding(opening: .board)
                    }
                }
                .keyboardShortcut("3", modifiers: .command)
                Button("") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        appState.completeOnboarding(opening: .timer)
                    }
                }
                .keyboardShortcut("4", modifiers: .command)
                Button("") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        appState.completeOnboarding(opening: .calendar)
                    }
                }
                .keyboardShortcut("5", modifiers: .command)
                Button("") { SettingsWindowController.shared.toggle() }
                    .keyboardShortcut(",", modifiers: .command)
                Button("") { NotchPanelController.shared.hide() }
                    .keyboardShortcut(.escape, modifiers: [])
                if !appState.hasCompletedOnboarding {
                    Button("") {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                            appState.completeOnboarding(opening: .task)
                        }
                    }
                    .keyboardShortcut(.return, modifiers: [])
                    Button("") {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                            appState.completeOnboarding(opening: .task)
                        }
                    }
                    .keyboardShortcut(.space, modifiers: [])
                }
            }
            .opacity(0)
            .allowsHitTesting(false)
        )
    }

    @ViewBuilder
    private func floatingTopBar(palette: ThemePalette) -> some View {
        ZStack(alignment: .center) {
            // Center drag handle strip — leaves top-left minimize & top-right action pills completely unobstructed
            ZStack {
                WindowDragArea()

                Capsule()
                    .fill(isHoveringDragBar ? palette.textSecondary : palette.iconMuted.opacity(0.45))
                    .frame(width: 38, height: 4)
                    .allowsHitTesting(false)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 28)
            .padding(.leading, 38)
            .padding(.trailing, 134)
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.12)) {
                    isHoveringDragBar = hovering
                }
                if hovering {
                    NSCursor.openHand.set()
                } else {
                    NSCursor.arrow.set()
                }
            }

            // Top-left subtle minimize button for Floating mode
            HStack {
                Button(action: {
                    NotchPanelController.shared.hide()
                }) {
                    Image(systemName: "minus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(isHoveringMinimize ? palette.textPrimary : palette.iconMuted)
                        .frame(width: 22, height: 22)
                        .background(
                            Circle()
                                .fill(palette.activePillHighlight.opacity(isHoveringMinimize ? 1.0 : 0.75))
                        )
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.12)) {
                        isHoveringMinimize = hovering
                    }
                }
                .tasklyTooltip("Minimize (Esc)", edge: .bottomLeading)

                Spacer()
            }
            .padding(.leading, 8)
            .padding(.top, 5)
        }
        .frame(height: 30, alignment: .top)
    }
}

/// Native AppKit drag handle that initiates smooth 120fps macOS window movement via `window.performDrag(with:)`.
private struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowDragNSView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

private final class WindowDragNSView: NSView {
    override func mouseDown(with event: NSEvent) {
        NSCursor.closedHand.push()
        window?.performDrag(with: event)
        NSCursor.pop()
    }
}
