import SwiftUI

public struct NotchContainerView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var timerManager: TimerManager
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var moodboard: MoodboardManager

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)

        VStack(spacing: 12) {
            // Main Top Card (blends with display notch or sits flush at top of external display)
            // Shows Onboarding on first launch; once dismissed, each tab handles its own `activeTopInset`
            // so top-right action pills (Copy, Clear, Reset, Target/Sync) sit cleanly beside the notch.
            ZStack {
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
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                ZStack {
                    // Always keep an opaque, hit-testable base so scrollWheel and clicks never fall through transparent NSPanel
                    palette.panelBackground

                    switch palette.theme {
                    case .batman:
                        BatmanPanelBackdrop()
                    case .jujutsuKaisen:
                        JJKPanelBackdrop()
                    case .spiderVerse:
                        SpiderVersePanelBackdrop()
                    case .barbie:
                        BarbiePanelBackdrop()
                    case .tulip:
                        TulipPanelBackdrop()
                    case .dark, .light:
                        EmptyView()
                    }
                }
            )
            .clipShape(RoundedCorner(radius: 32, corners: [.bottomLeft, .bottomRight]))
            .overlay(
                BottomOpenBorder(radius: 32)
                    .stroke(palette.borderColor, lineWidth: 0.75)
            )
            .shadow(color: Color.black.opacity(palette.isLight ? 0.09 : 0.22), radius: 10, x: 0, y: 4)

            // Centered Floating Bottom Navigation Pill + Detached Settings Circle
            BottomNavPill(currentTab: $appState.currentTab)
                .shadow(color: Color.black.opacity(palette.isLight ? 0.08 : 0.20), radius: 8, x: 0, y: 3)
                .padding(.bottom, 2)
        }
        .padding(.horizontal, NotchGeometry.shadowMarginX)
        .padding(.bottom, NotchGeometry.shadowMarginBottom)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
}
