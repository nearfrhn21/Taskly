import SwiftUI
import UniformTypeIdentifiers

public struct MoodboardView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var moodboard: MoodboardManager

    @State private var isConfirmingClear: Bool = false
    @State private var hoveredItemId: UUID?

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let hasItems = !moodboard.items.isEmpty
        let isDragging = moodboard.isExternalDragActive || moodboard.isExternalDropHovered

        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                if moodboard.items.isEmpty {
                    emptyBoardState(palette: palette)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .center, spacing: 8) {
                            ForEach(moodboard.items) { item in
                                boardCard(for: item, palette: palette)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(
                Group {
                    if isDragging {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(NotchTheme.orange.opacity(moodboard.isExternalDropHovered ? 0.14 : 0.06))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(
                                            NotchTheme.orange.opacity(moodboard.isExternalDropHovered ? 0.9 : 0.45),
                                            style: StrokeStyle(lineWidth: 1.8, dash: [6, 4])
                                        )
                                )
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)

                            if moodboard.isExternalDropHovered {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.down.doc")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("Release to add to Board")
                                        .font(.system(size: 12.5, weight: .semibold))
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(Color.black.opacity(0.78)))
                                .overlay(Capsule().stroke(NotchTheme.orange.opacity(0.6), lineWidth: 1))
                            }
                        }
                        .allowsHitTesting(false)
                        .transition(.opacity)
                    }
                }
            )

            // Toast feedback pill at bottom-left
            if let toast = moodboard.statusToast {
                Text(toast)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.black.opacity(0.85)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.8))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .padding(.leading, 16)
                    .padding(.bottom, 6)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            // Bottom-Right Clear Button with Inline Confirmation (same placement as Copy on Notes)
            Group {
                if isConfirmingClear && hasItems {
                    HStack(spacing: 6) {
                        Text("Clear all?")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(palette.textSecondary)

                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                isConfirmingClear = false
                            }
                        }) {
                            Text("Cancel")
                                .font(.system(size: 11.5, weight: .regular))
                                .foregroundColor(palette.textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(palette.surfaceHighlight))
                        }
                        .buttonStyle(.plain)

                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                moodboard.clearAll()
                                isConfirmingClear = false
                            }
                        }) {
                            Text("Clear")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(NotchTheme.weekendRed))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(palette.isLight ? Color.white.opacity(0.95) : Color.black.opacity(0.88))
                            .overlay(Capsule().stroke(palette.divider, lineWidth: 0.8))
                    )
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
                } else {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            isConfirmingClear = true
                        }
                    }) {
                        HStack(spacing: 5) {
                            Image(systemName: "trash")
                                .font(.system(size: 11, weight: .medium))
                            Text("Clear")
                                .font(.system(size: 12, weight: .regular))
                        }
                        .foregroundColor(hasItems ? palette.textPrimary : palette.textTertiary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(palette.surfaceHighlight)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!hasItems)
                    .contentShape(Rectangle())
                    .help("Clear all items on board")
                    .transition(.opacity)
                }
            }
            .padding(.trailing, 16)
            .padding(.bottom, 6)
        }
        .onDisappear {
            isConfirmingClear = false
        }
    }

    @ViewBuilder
    private func emptyBoardState(palette: ThemePalette) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 14, weight: .regular))
                Text("Drop files or paste ⌘V (images, text, links, #hex)")
                    .font(.system(size: 13, weight: .regular))
            }
            .foregroundColor(palette.placeholderColor)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func boardCard(for item: MoodboardItem, palette: ThemePalette) -> some View {
        let cardHeight: CGFloat = 114
        let isHovered = (hoveredItemId == item.id)

        ZStack(alignment: .topTrailing) {
            Group {
                switch item.kind {
                case .image:
                    let width = max(74, min(160, cardHeight * CGFloat(item.aspectRatio)))
                    if let nsImg = moodboard.image(for: item) {
                        Image(nsImage: nsImg)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: width, height: cardHeight)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    } else {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(palette.surfaceHighlight)
                            .frame(width: 94, height: cardHeight)
                    }

                case .color:
                    let swatchColor = Color(hex: item.hexColor ?? "#FFFFFF") ?? .white
                    ZStack(alignment: .bottomLeading) {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(swatchColor)
                            .frame(width: 80, height: cardHeight)
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .stroke(palette.divider, lineWidth: 1)
                            )

                        if let hex = item.hexColor {
                            Text(hex)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.black.opacity(0.62)))
                                .padding(5)
                                .opacity(isHovered ? 1.0 : 0.0)
                        }
                    }

                case .link:
                    let isLoading = moodboard.loadingItemIDs.contains(item.id)

                    if let thumb = moodboard.image(for: item) {
                        // Thumbnail fetched successfully -> rich preview card with thumbnail + link label
                        let linkWidth: CGFloat = 144
                        let thumbHeight = cardHeight - 26

                        VStack(alignment: .leading, spacing: 0) {
                            Image(nsImage: thumb)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: linkWidth, height: thumbHeight)
                                .clipped()

                            HStack(spacing: 5) {
                                Image(systemName: "globe")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(palette.textSecondary)
                                Text(item.displayDomain)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(palette.textPrimary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 8)
                            .frame(width: linkWidth, height: 26, alignment: .leading)
                            .background(palette.isLight ? Color.black.opacity(0.06) : Color.black.opacity(0.65))
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .stroke(palette.divider, lineWidth: 1)
                        )
                        .transition(.opacity)
                    } else {
                        // No thumbnail available -> compact clean link pill with web icon only
                        HStack(spacing: 6) {
                            if isLoading {
                                ProgressView()
                                    .controlSize(.mini)
                                    .scaleEffect(0.75)
                            } else {
                                Image(systemName: "globe")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(NotchTheme.orange)
                            }

                            Text(item.displayDomain)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(palette.textPrimary)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .frame(maxWidth: 180)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(palette.isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.10))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .stroke(palette.divider, lineWidth: 1)
                        )
                    }

                case .text:
                    // Compact .txt file card (click to copy full unformatted plain text)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(NotchTheme.orange.opacity(0.16))
                                    .frame(width: 28, height: 28)
                                Image(systemName: "doc.text")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(NotchTheme.orange)
                            }

                            Text(".txt")
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundColor(palette.textSecondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(palette.surfaceHighlight))

                            Spacer(minLength: 0)
                        }

                        Spacer(minLength: 0)

                        Text(item.displayTextTitle)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(palette.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Text("Click to copy")
                            .font(.system(size: 9.5, weight: .regular))
                            .foregroundColor(palette.textTertiary)
                    }
                    .padding(10)
                    .frame(width: 118, height: cardHeight, alignment: .topLeading)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(palette.isLight ? Color.black.opacity(0.05) : Color.white.opacity(0.08))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(isHovered ? NotchTheme.orange.opacity(0.45) : palette.divider, lineWidth: 1)
                    )
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                moodboard.openItem(item)
            }

            if isHovered {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        moodboard.deleteItem(item)
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(Color.black.opacity(0.75))
                            .frame(width: 18, height: 18)
                        Image(systemName: "xmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(2)
            }
        }
        .onHover { hovering in
            hoveredItemId = hovering ? item.id : (hoveredItemId == item.id ? nil : hoveredItemId)
        }
        .contextMenu {
            if item.kind == .link {
                Button("Open in Browser") {
                    moodboard.openItem(item)
                }
            }
            if appState.allowCopyPasteItems {
                Button(item.kind == .text ? "Copy Plain Text" : "Copy") {
                    moodboard.copyItem(item)
                }
            }
            if item.kind == .text {
                Button("Reveal .txt in Finder") {
                    moodboard.revealInFinder(item)
                }
            }
            Divider()
            Button("Delete", role: .destructive) {
                moodboard.deleteItem(item)
            }
        }
    }
}
