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

        HStack(spacing: 8) {
            // Main 5-Tab Pill: Task, Notes, Board, Timer, Calendar
            HStack(spacing: 3) {
                ForEach(NotchTab.allCases) { tab in
                    tabButton(for: tab, palette: palette)
                }
            }
            .padding(3)
            .frame(height: 36)
            .fixedSize()
            .background(
                ZStack {
                    if palette.isLiquidGlass {
                        LiquidGlassBackdrop()
                            .clipShape(Capsule())
                        Capsule()
                            .fill(.ultraThinMaterial)
                            .opacity(0.55)
                        Capsule()
                            .fill(palette.pillBackground)
                        Capsule()
                            .fill(NotchTheme.liquidGlassSheen)
                        Capsule()
                            .stroke(NotchTheme.liquidGlassBorder, lineWidth: 0.8)
                    } else {
                        Capsule()
                            .fill(palette.pillBackground)
                            .overlay(
                                Capsule()
                                    .stroke(palette.borderColor, lineWidth: 0.75)
                            )
                    }
                }
            )

            // Detached Circular Settings Button -> Opens standalone Settings modal window
            ZStack {
                if palette.isLiquidGlass {
                    LiquidGlassBackdrop()
                        .clipShape(Circle())
                    Circle()
                        .fill(.ultraThinMaterial)
                        .opacity(0.55)
                    Circle()
                        .fill(palette.pillBackground)
                    Circle()
                        .fill(NotchTheme.liquidGlassSheen)
                    Circle()
                        .stroke(appState.isShowingSettings ? NotchTheme.orange.opacity(0.9) : NotchTheme.liquidGlassBorder, lineWidth: 0.8)
                } else {
                    Circle()
                        .fill(palette.pillBackground)
                        .overlay(
                            Circle()
                                .stroke(appState.isShowingSettings ? NotchTheme.orange.opacity(0.8) : palette.borderColor, lineWidth: 0.75)
                        )
                }

                ZStack {
                    Image(systemName: "hexagon")
                        .font(.system(size: 14, weight: .medium))
                    Circle()
                        .stroke(lineWidth: 1.3)
                        .frame(width: 5, height: 5)
                }
                .foregroundColor(appState.isShowingSettings ? NotchTheme.orange : palette.textSecondary)
            }
            .frame(width: 36, height: 36)
            .contentShape(Circle())
            .onTapGesture {
                SettingsWindowController.shared.toggle()
            }
            .help("Open Settings Window (⌘,)")
        }
        .fixedSize()
    }

    @ViewBuilder
    private func tabButton(for tab: NotchTab, palette: ThemePalette) -> some View {
        let isSelected = (currentTab == tab)

        HStack(spacing: 5) {
            tabIcon(for: tab)
                .font(.system(size: 13.5, weight: .medium))

            if isSelected {
                Text(tab.title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(palette.textPrimary)
            }
        }
        .foregroundColor(isSelected ? palette.textPrimary : palette.textSecondary)
        .padding(.horizontal, isSelected ? 11 : 8)
        .frame(height: 28)
        .background(
            Group {
                if isSelected {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(palette.activePillHighlight)
                        .matchedGeometryEffect(id: "activeTabBackground", in: tabAnimation)
                }
            }
        )
        .frame(minWidth: isSelected ? nil : 32, minHeight: 32)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                currentTab = tab
            }
        }
    }

    @ViewBuilder
    private func tabIcon(for tab: NotchTab) -> some View {
        switch tab {
        case .task:
            Image(systemName: "list.bullet.rectangle")
        case .notes:
            Image(systemName: "square.and.pencil")
        case .board:
            Image(systemName: "doc.on.doc")
        case .timer:
            Image(systemName: "stopwatch")
        case .calendar:
            Image(systemName: "calendar")
        }
    }
}
