import SwiftUI

/// Subtle top-edge handle shown ONLY on non-notch displays (external monitors, iMac, older MacBooks)
/// to indicate that Taskly is tucked at the top center of the screen.
public struct NonNotchHandleView: View {
    @EnvironmentObject var appState: AppState
    @State private var isHovered: Bool = false

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let pillBg = palette.isLight ? Color.black.opacity(0.08) : Color.black.opacity(0.62)
        let handleColor = palette.isLight
            ? Color.black.opacity(isHovered ? 0.55 : 0.32)
            : Color.white.opacity(isHovered ? 0.72 : 0.42)
        let borderColor = palette.isLight
            ? Color.black.opacity(0.10)
            : Color.white.opacity(0.14)

        VStack(spacing: 0) {
            ZStack {
                Capsule()
                    .fill(pillBg)
                    .overlay(
                        Capsule()
                            .stroke(borderColor, lineWidth: 0.6)
                    )
                    .frame(width: 56, height: 10)

                Capsule()
                    .fill(handleColor)
                    .frame(width: 32, height: 3.5)
            }
            .padding(.top, 3)
            .shadow(color: Color.black.opacity(0.12), radius: 2, x: 0, y: 1)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.14)) {
                isHovered = hovering
            }
        }
    }
}
