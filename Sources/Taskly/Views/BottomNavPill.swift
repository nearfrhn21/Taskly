import SwiftUI

public struct BottomNavPill: View {
    @Binding var currentTab: NotchTab
    @EnvironmentObject var appState: AppState
    @Namespace private var tabAnimation

    public init(currentTab: Binding<NotchTab>) {
        self._currentTab = currentTab
    }

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)

        HStack(spacing: 12) {
            // Main 5-Tab Pill: Task, Notes, Board, Timer, Calendar
            HStack(spacing: 4) {
                ForEach(NotchTab.allCases) { tab in
                    tabButton(for: tab, palette: palette)
                }
            }
            .padding(4)
            .frame(height: 36)
            .fixedSize()
            .background(
                Capsule()
                    .fill(palette.pillBackground)
                    .overlay(
                        Capsule()
                            .stroke(palette.borderColor, lineWidth: 0.75)
                    )
            )

            // Detached Circular Settings Button -> Opens standalone Settings modal window
            Button {
                if !appState.hasCompletedOnboarding {
                    appState.completeOnboarding(opening: .task)
                }
                SettingsWindowController.shared.toggle()
            } label: {
                ZStack {
                    Circle()
                        .fill(palette.pillBackground)
                        .overlay(
                            Circle()
                                .stroke(appState.isShowingSettings ? palette.accent.opacity(0.85) : palette.borderColor, lineWidth: 0.75)
                        )

                    TasklyIcon(
                        "Navigation/settings",
                        fallback: "hexagon",
                        size: 20,
                        isTemplate: true,
                        preserveIntrinsicSize: true
                    )
                    .foregroundColor(appState.isShowingSettings ? palette.accent : palette.iconMuted)
                }
                .frame(width: 36, height: 36)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .tasklyTooltip("Settings", edge: .topTrailing)
        }
        .fixedSize()
    }

    @ViewBuilder
    private func tabButton(for tab: NotchTab, palette: ThemePalette) -> some View {
        // During Onboarding (Figma 85:2293), all 5 tabs appear unselected as compact icon-only pills
        let isSelected = appState.hasCompletedOnboarding && (currentTab == tab)

        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                if !appState.hasCompletedOnboarding {
                    appState.completeOnboarding(opening: tab)
                } else {
                    currentTab = tab
                }
            }
        } label: {
            HStack(spacing: 6) {
                tabIcon(for: tab, isSelected: isSelected)
                    .foregroundColor(
                        isSelected
                            ? (palette.isSignatureTheme ? palette.accent : palette.textPrimary)
                            : palette.iconMuted
                    )

                if isSelected {
                    Text(tab.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(palette.textPrimary)
                        .fixedSize()
                }
            }
            .padding(.leading, isSelected ? 6 : 12)
            .padding(.trailing, isSelected ? 10 : 12)
            .padding(.vertical, 4)
            .frame(height: 28)
            .background(
                Group {
                    if isSelected {
                        Capsule()
                            .fill(palette.activePillHighlight)
                            .overlay(
                                Capsule()
                                    .stroke(palette.isSignatureTheme ? palette.accent.opacity(0.32) : Color.clear, lineWidth: 0.75)
                            )
                            .matchedGeometryEffect(id: "activeTabBackground", in: tabAnimation)
                    }
                }
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .tasklyTooltip(isSelected ? nil : tab.title, edge: .top)
    }

    @ViewBuilder
    private func tabIcon(for tab: NotchTab, isSelected: Bool) -> some View {
        switch tab {
        case .task:
            TasklyIcon(
                isSelected ? "Navigation/task-active" : "Navigation/task",
                fallback: "checkmark.circle",
                size: 20,
                isTemplate: true,
                preserveIntrinsicSize: true
            )
        case .notes:
            TasklyIcon(
                "Navigation/notes",
                fallback: "square.and.pencil",
                size: 20,
                isTemplate: true,
                preserveIntrinsicSize: true
            )
        case .board:
            TasklyIcon(
                "Navigation/board",
                fallback: "doc.on.doc",
                size: 20,
                isTemplate: true,
                preserveIntrinsicSize: true
            )
        case .timer:
            TasklyIcon(
                "Navigation/timer",
                fallback: "stopwatch",
                size: 20,
                isTemplate: true,
                preserveIntrinsicSize: true
            )
        case .calendar:
            TasklyIcon(
                "Navigation/calendar",
                fallback: "calendar",
                size: 20,
                isTemplate: true,
                preserveIntrinsicSize: true
            )
        }
    }
}
