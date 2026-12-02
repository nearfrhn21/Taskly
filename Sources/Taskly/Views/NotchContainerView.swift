import SwiftUI

public struct NotchContainerView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var timerManager: TimerManager
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var moodboard: MoodboardManager

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)

        VStack(spacing: 6) {
            // Main Top Card (blends with display notch or sits flush at top of external display)
            VStack(spacing: 0) {
                Color.clear
                    .frame(height: appState.activeTopInset)

                // 5 Main Tabs (Settings pops up in its own standalone modal window)
                ZStack {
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
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.bottom, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                ZStack {
                    if palette.isLiquidGlass {
                        LiquidGlassBackdrop()
                        Rectangle().fill(.ultraThinMaterial).opacity(0.55)
                        palette.panelBackground
                        NotchTheme.liquidGlassSheen
                    } else {
                        palette.panelBackground
                    }
                }
            )
            .clipShape(RoundedCorner(radius: 22, corners: [.bottomLeft, .bottomRight]))
            .overlay(
                Group {
                    if palette.isLiquidGlass {
                        BottomOpenBorder(radius: 22)
                            .stroke(NotchTheme.liquidGlassBorder, lineWidth: 0.8)
                    } else {
                        BottomOpenBorder(radius: 22)
                            .stroke(palette.borderColor, lineWidth: 0.75)
                    }
                }
            )
            .shadow(color: Color.black.opacity(palette.isLight ? 0.21 : 0.40), radius: 16, x: 0, y: 7)
            .shadow(color: Color.black.opacity(palette.isLight ? 0.10 : 0.22), radius: 5, x: 0, y: 2)

            // Centered Floating Bottom Navigation Pill + Detached Settings Circle
            BottomNavPill(currentTab: $appState.currentTab)
                .shadow(color: Color.black.opacity(palette.isLight ? 0.20 : 0.36), radius: 12, x: 0, y: 5)
                .shadow(color: Color.black.opacity(palette.isLight ? 0.10 : 0.18), radius: 4, x: 0, y: 1.5)
                .padding(.bottom, 2)
        }
        .padding(.horizontal, NotchGeometry.shadowMarginX)
        .padding(.bottom, NotchGeometry.shadowMarginBottom)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // Global tab & settings shortcuts
        .background(
            Group {
                Button("") { appState.currentTab = .task }
                    .keyboardShortcut("1", modifiers: .command)
                Button("") { appState.currentTab = .notes }
                    .keyboardShortcut("2", modifiers: .command)
                Button("") { appState.currentTab = .board }
                    .keyboardShortcut("3", modifiers: .command)
                Button("") { appState.currentTab = .timer }
                    .keyboardShortcut("4", modifiers: .command)
                Button("") { appState.currentTab = .calendar }
                    .keyboardShortcut("5", modifiers: .command)
                Button("") { SettingsWindowController.shared.toggle() }
                    .keyboardShortcut(",", modifiers: .command)
                Button("") { NotchPanelController.shared.hide() }
                    .keyboardShortcut(.escape, modifiers: [])
            }
            .opacity(0)
            .allowsHitTesting(false)
        )
    }
}
