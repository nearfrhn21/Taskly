import SwiftUI

public struct RightNotchIndicatorsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var timerManager: TimerManager

    private var activeTasksCount: Int {
        appState.tasks.filter { !$0.isCompleted }.count
    }

    private var isTimerActive: Bool {
        timerManager.isTimerActive
    }

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let wingAccent = palette.accent
        let wingBorder = palette.isSignatureTheme ? palette.accent.opacity(0.30) : Color.white.opacity(0.14)
        let wingFill = palette.isSignatureTheme ? palette.pillBackground : Color.black

        HStack(spacing: 5) {
            // Center on non-notch monitors; keep right-of-notch alignment on MacBooks with a notch
            if !appState.activeScreenHasNotch {
                Spacer(minLength: 0)
            }

            // Task List Indicator
            if activeTasksCount > 0 {
                HStack(spacing: 5) {
                    TasklyIcon(
                        "Navigation/task-active",
                        fallback: "checkmark.circle",
                        size: 14,
                        isTemplate: true
                    )
                    .foregroundColor(wingAccent)

                    Text("\(activeTasksCount)")
                        .font(.system(size: 13, weight: .regular)) // Font weight 400
                        .foregroundColor(wingAccent)
                        .fixedSize()
                }
                .padding(.horizontal, 8)
                .frame(width: 54, height: 24)
                .background(
                    Capsule()
                        .fill(wingFill)
                        .overlay(
                            Capsule()
                                .stroke(wingBorder, lineWidth: 0.8)
                        )
                )
                .shadow(color: Color.black.opacity(0.14), radius: 2, x: 0, y: 1)
                .contentShape(Rectangle())
                .onTapGesture {
                    NotchPanelController.shared.show()
                }
            }

            // Timer Countdown Indicator (next to task indicator)
            if isTimerActive {
                HStack(spacing: 5) {
                    TasklyIcon(
                        "Navigation/timer",
                        fallback: "stopwatch",
                        size: 14,
                        isTemplate: true
                    )
                    .foregroundColor(wingAccent)

                    Text(timerManager.formattedTime)
                        .font(.system(size: 12, weight: .regular)) // Font weight 400
                        .monospacedDigit()
                        .foregroundColor(wingAccent)
                        .fixedSize()
                }
                .padding(.horizontal, 8)
                .frame(width: 82, height: 24)
                .background(
                    Capsule()
                        .fill(wingFill)
                        .overlay(
                            Capsule()
                                .stroke(wingBorder, lineWidth: 0.8)
                        )
                )
                .shadow(color: Color.black.opacity(0.14), radius: 2, x: 0, y: 1)
                .contentShape(Rectangle())
                .onTapGesture {
                    NotchPanelController.shared.show()
                }
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: appState.activeScreenHasNotch ? .leading : .center)
    }
}
