import SwiftUI

public struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    public var onStart: () -> Void

    public init(onStart: @escaping () -> Void) {
        self.onStart = onStart
    }

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let subtitleColor = palette.isLight
            ? Color.black.opacity(0.60)
            : Color.white.opacity(0.60)

        VStack(spacing: 0) {
            // Welcome Headline & Privacy Subtitle (Figma 85:2415: top 5pt inside Content, px 40pt)
            VStack(spacing: 2) {
                switch palette.theme {
                case .batman:
                    BatEmblemShape()
                        .fill(palette.accent)
                        .frame(width: 34, height: 15)
                        .padding(.bottom, 4)
                case .jujutsuKaisen:
                    JJKCrestShape()
                        .stroke(palette.accent, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                        .frame(width: 22, height: 22)
                        .padding(.bottom, 4)
                case .spiderVerse:
                    ZStack {
                        SpiderEmblemShape()
                            .fill(NotchTheme.spiderCyan.opacity(0.6))
                            .offset(x: -1.2, y: 0)
                        SpiderEmblemShape()
                            .fill(palette.accent)
                    }
                    .frame(width: 20, height: 22)
                    .padding(.bottom, 4)
                case .barbie:
                    BarbieBowEmblemShape()
                        .fill(palette.accent)
                        .frame(width: 24, height: 18)
                        .padding(.bottom, 4)
                case .tulip:
                    TulipEmblemShape()
                        .fill(palette.accent)
                        .frame(width: 20, height: 22)
                        .padding(.bottom, 4)
                case .dark, .light:
                    EmptyView()
                }

                (
                    Text("Hi!")
                        .fontWeight(.semibold)
                    + Text(" Welcome to ")
                        .fontWeight(.regular)
                    + Text("Taskly")
                        .fontWeight(.semibold)
                    + Text(".")
                        .fontWeight(.regular)
                )
                .font(.system(size: 15))
                .foregroundColor(palette.textPrimary)
                .multilineTextAlignment(.center)

                VStack(spacing: 1) {
                    Text("Taskly is your project companion, it never stores your data.")
                    Text("It is secure and works locally within your own device.")
                }
                .font(.system(size: 13, weight: .regular))
                .foregroundColor(subtitleColor)
                .lineSpacing(3)
                .multilineTextAlignment(.center)
            }
            .padding(.top, 5)
            .padding(.horizontal, 28)

            Spacer(minLength: 16)

            // Bottom Start Prompt (Figma 85:2425: top ~100pt inside Content, rgba(255,255,255,0.8))
            (
                Text("Press")
                    .fontWeight(.medium)
                + Text(" anywhere to ")
                    .fontWeight(.regular)
                + Text("start")
                    .fontWeight(.medium)
            )
            .font(.system(size: 13))
            .foregroundColor(palette.completedTextColor)
            .padding(.bottom, 22)
        }
        .padding(.top, appState.activeTopInset)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            onStart()
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Welcome to Taskly. Press anywhere to start.")
    }
}
