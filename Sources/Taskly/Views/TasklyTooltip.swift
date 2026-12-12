import SwiftUI

public enum TasklyTooltipEdge {
    case top
    case topLeading
    case topTrailing
    case bottom
    case bottomLeading
    case bottomTrailing
}

private struct TasklyTooltipModifier: ViewModifier {
    @EnvironmentObject var appState: AppState

    let text: String?
    let edge: TasklyTooltipEdge
    let delay: TimeInterval

    @State private var isVisible: Bool = false
    @State private var showWorkItem: DispatchWorkItem?

    func body(content: Content) -> some View {
        let palette = ThemePalette.palette(for: appState.theme)

        content
            .onHover { hovering in
                showWorkItem?.cancel()
                showWorkItem = nil

                if hovering, let text = text, !text.isEmpty {
                    let work = DispatchWorkItem {
                        withAnimation(.easeOut(duration: 0.13)) {
                            isVisible = true
                        }
                    }
                    showWorkItem = work
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
                } else {
                    withAnimation(.easeIn(duration: 0.09)) {
                        isVisible = false
                    }
                }
            }
            .onDisappear {
                showWorkItem?.cancel()
                showWorkItem = nil
                isVisible = false
            }
            .onChange(of: appState.isPanelOpen) { isOpen in
                if !isOpen {
                    showWorkItem?.cancel()
                    showWorkItem = nil
                    isVisible = false
                }
            }
            .overlay(alignment: overlayAlignment) {
                if isVisible, let text = text, !text.isEmpty {
                    tooltipBubble(text: text, palette: palette)
                        .offset(y: verticalOffset)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                        .zIndex(999)
                }
            }
    }

    private var overlayAlignment: Alignment {
        switch edge {
        case .top: return .top
        case .topLeading: return .topLeading
        case .topTrailing: return .topTrailing
        case .bottom: return .bottom
        case .bottomLeading: return .bottomLeading
        case .bottomTrailing: return .bottomTrailing
        }
    }

    private var verticalOffset: CGFloat {
        switch edge {
        case .top, .topLeading, .topTrailing:
            return -28
        case .bottom, .bottomLeading, .bottomTrailing:
            return 28
        }
    }

    @ViewBuilder
    private func tooltipBubble(text: String, palette: ThemePalette) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(palette.textPrimary)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(palette.isLight ? Color.white.opacity(0.96) : Color(red: 28.0 / 255.0, green: 28.0 / 255.0, blue: 30.0 / 255.0).opacity(0.96))
                    .overlay(
                        Capsule()
                            .stroke(palette.cardBorder.opacity(0.6), lineWidth: 0.75)
                    )
            )
            .shadow(color: Color.black.opacity(palette.isLight ? 0.12 : 0.35), radius: 6, x: 0, y: 2)
    }
}

public extension View {
    func tasklyTooltip(_ text: String?, edge: TasklyTooltipEdge = .top, delay: TimeInterval = 0.25) -> some View {
        modifier(TasklyTooltipModifier(text: text, edge: edge, delay: delay))
    }
}
