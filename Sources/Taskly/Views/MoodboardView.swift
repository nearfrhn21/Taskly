import SwiftUI
import UniformTypeIdentifiers

private struct BoardScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct BoardContentWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

public struct MoodboardView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var moodboard: MoodboardManager

    @State private var isConfirmingClear: Bool = false
    @State private var isHoveringClear: Bool = false
    @State private var isHoveringCancel: Bool = false
    @State private var isHoveringConfirmClear: Bool = false
    @State private var hoveredItemId: UUID?
    @State private var scrollOffsetX: CGFloat = 0
    @State private var contentWidth: CGFloat = 0
    @State private var viewportWidth: CGFloat = 1

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let hasItems = !moodboard.items.isEmpty
        let isDragging = moodboard.isExternalDragActive || moodboard.isExternalDropHovered

        ZStack(alignment: .topTrailing) {
            // Main Horizontal Board Strip (Figma Content 78:499 + Bottom Horizontal Scroll Bar 78:450)
            VStack(spacing: 0) {
                if moodboard.items.isEmpty {
                    emptyBoardState(palette: palette)
                } else {
                    GeometryReader { viewportGeo in
                        let cardHeight = max(96, viewportGeo.size.height)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .center, spacing: 3) {
                                ForEach(moodboard.items) { item in
                                    boardCard(for: item, cardHeight: cardHeight, palette: palette)
                                }
                            }
                            .padding(.horizontal, 16)
                            .background(
                                GeometryReader { contentGeo in
                                    Color.clear
                                        .preference(
                                            key: BoardScrollOffsetKey.self,
                                            value: -contentGeo.frame(in: .named("boardScroll")).minX
                                        )
                                        .preference(
                                            key: BoardContentWidthKey.self,
                                            value: contentGeo.size.width
                                        )
                                }
                            )
                        }
                        .contentShape(Rectangle())
                        .coordinateSpace(name: "boardScroll")
                        .onAppear {
                            viewportWidth = max(1, viewportGeo.size.width)
                        }
                        .onChange(of: viewportGeo.size.width) { newWidth in
                            if abs(viewportWidth - newWidth) > 0.5 {
                                viewportWidth = max(1, newWidth)
                            }
                        }
                        .onPreferenceChange(BoardScrollOffsetKey.self) { val in
                            if abs(scrollOffsetX - val) > 0.5 {
                                scrollOffsetX = val
                            }
                        }
                        .onPreferenceChange(BoardContentWidthKey.self) { val in
                            if abs(contentWidth - val) > 0.5 {
                                contentWidth = val
                            }
                        }
                    }
                }

                // Bottom Horizontal Scrollbar (Figma 78:450: 6pt tall #262626 track + #6D6D6D thumb)
                if shouldShowHorizontalScrollbar {
                    horizontalScrollbar(palette: palette)
                        .padding(.horizontal, 53)
                        .padding(.top, 5)
                        .padding(.bottom, 5)
                        .allowsHitTesting(false)
                } else {
                    Spacer()
                        .frame(height: 16)
                }
            }
            .padding(.top, appState.activeTopInset)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(
                Group {
                    if isDragging {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.accent.opacity(moodboard.isExternalDropHovered ? 0.14 : 0.06))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(
                                            palette.accent.opacity(moodboard.isExternalDropHovered ? 0.9 : 0.45),
                                            style: StrokeStyle(lineWidth: 1.8, dash: [6, 4])
                                        )
                                )
                                .padding(.top, appState.activeTopInset)
                                .padding(.horizontal, 12)
                                .padding(.bottom, 10)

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
                                .overlay(Capsule().stroke(palette.accent.opacity(0.6), lineWidth: 1))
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
                    .padding(.bottom, 18)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            // Top-Right Clear Button (Figma 78:746: Enabled / Hovered open-lid / Confirmation [Cancel] [Clear])
            Group {
                if isConfirmingClear && hasItems {
                    HStack(spacing: 6) {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                isConfirmingClear = false
                                isHoveringCancel = false
                            }
                        }) {
                            Text("Cancel")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .frame(height: 24)
                                .background(
                                    ZStack {
                                        Capsule()
                                            .fill(palette.activePillHighlight)
                                        if isHoveringCancel {
                                            Capsule()
                                                .fill(NotchTheme.secondaryHoverOverlay)
                                        }
                                    }
                                )
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .onHover { hovering in
                            withAnimation(.easeInOut(duration: 0.12)) {
                                isHoveringCancel = hovering
                            }
                        }

                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                moodboard.clearAll()
                                isConfirmingClear = false
                                isHoveringConfirmClear = false
                            }
                        }) {
                            Text("Clear")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .frame(height: 24)
                                .background(
                                    ZStack {
                                        Capsule()
                                            .fill(NotchTheme.weekendRed)
                                        if isHoveringConfirmClear {
                                            Capsule()
                                                .fill(NotchTheme.primaryHoverOverlay)
                                        }
                                    }
                                )
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .onHover { hovering in
                            withAnimation(.easeInOut(duration: 0.12)) {
                                isHoveringConfirmClear = hovering
                            }
                        }
                    }
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
                } else {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            isConfirmingClear = true
                            isHoveringClear = false
                        }
                    }) {
                        HStack(spacing: 4) {
                            TasklyIcon(
                                (isHoveringClear && hasItems) ? "Controls/clear-hover" : "Controls/clear",
                                fallback: "trash",
                                size: 20,
                                isTemplate: true,
                                preserveIntrinsicSize: true
                            )
                            Text("Clear")
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundColor(hasItems ? palette.textPrimary : palette.placeholderColor)
                        .padding(.leading, 6)
                        .padding(.trailing, 8)
                        .padding(.vertical, 2)
                        .frame(height: 24)
                        .background(
                            ZStack {
                                Capsule()
                                    .fill(palette.activePillHighlight)
                                if isHoveringClear && hasItems {
                                    Capsule()
                                        .fill(NotchTheme.secondaryHoverOverlay)
                                }
                            }
                        )
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!hasItems)
                    .onHover { hovering in
                        withAnimation(.easeInOut(duration: 0.12)) {
                            isHoveringClear = hovering
                        }
                    }
                    .tasklyTooltip(hasItems ? "Clear board" : nil, edge: .bottomTrailing)
                    .transition(.opacity)
                }
            }
            .padding(.top, 5)
            .padding(.trailing, 5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDisappear {
            resetTransientActivity()
        }
        .onChange(of: appState.isPanelOpen) { isOpen in
            if !isOpen {
                resetTransientActivity()
            }
        }
    }

    private func resetTransientActivity() {
        isConfirmingClear = false
        isHoveringClear = false
        isHoveringCancel = false
        isHoveringConfirmClear = false
        hoveredItemId = nil
    }

    private var shouldShowHorizontalScrollbar: Bool {
        !moodboard.items.isEmpty && contentWidth > viewportWidth + 2
    }

    @ViewBuilder
    private func horizontalScrollbar(palette: ThemePalette) -> some View {
        GeometryReader { geo in
            let trackWidth = max(60, geo.size.width)
            let hasOverflow = contentWidth > viewportWidth + 2
            let visibleRatio = hasOverflow
                ? min(0.82, max(0.22, viewportWidth / max(1, contentWidth)))
                : 0.27
            let thumbWidth = max(36, trackWidth * visibleRatio)
            let maxScroll = max(1, contentWidth - viewportWidth)
            let progress = hasOverflow ? min(1, max(0, scrollOffsetX / maxScroll)) : 0
            let thumbOffsetX = progress * max(0, trackWidth - thumbWidth)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(palette.scrollbarTrack)
                    .frame(width: trackWidth, height: 6)

                Capsule()
                    .fill(palette.scrollbarThumb)
                    .frame(width: thumbWidth, height: 6)
                    .offset(x: thumbOffsetX)
            }
        }
        .frame(height: 6)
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
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func boardCard(for item: MoodboardItem, cardHeight: CGFloat, palette: ThemePalette) -> some View {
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
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    } else {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.surfaceHighlight)
                            .frame(width: 108, height: cardHeight)
                    }

                case .color:
                    // Figma 78:511 / 78:704: sleek 48pt-wide color swatch strip, radius 10pt
                    let swatchColor = Color(hex: item.hexColor ?? "#FFFFFF") ?? .white
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(swatchColor)
                            .frame(width: 48, height: cardHeight)

                        if let hex = item.hexColor, isHovered {
                            Text(hex)
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.black.opacity(0.70)))
                                .padding(.bottom, 5)
                                .transition(.opacity)
                        }
                    }

                case .link:
                    // Figma 78:658: 171pt bordered card (#565656), 4pt padding, 6pt thumbnail + bottom domain & link icon
                    let isLoading = moodboard.loadingItemIDs.contains(item.id)
                    let linkWidth: CGFloat = 171

                    VStack(spacing: 4) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(palette.isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.08))

                            if let thumb = moodboard.image(for: item) {
                                Image(nsImage: thumb)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .clipped()
                            } else if isLoading {
                                ProgressView()
                                    .controlSize(.small)
                                    .scaleEffect(0.8)
                            } else {
                                TasklyIcon(
                                    "Controls/link",
                                    fallback: "link",
                                    size: 20,
                                    isTemplate: true,
                                    preserveIntrinsicSize: true
                                )
                                .foregroundColor(palette.iconMuted)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                        HStack(spacing: 6) {
                            Text(item.displayDomain)
                                .font(.system(size: 12, weight: .regular))
                                .foregroundColor(palette.textPrimary)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            TasklyIcon(
                                "Controls/link",
                                fallback: "link",
                                size: 20,
                                isTemplate: true,
                                preserveIntrinsicSize: true
                            )
                            .foregroundColor(palette.iconMuted)
                        }
                        .frame(height: 20)
                    }
                    .padding(4)
                    .frame(width: linkWidth, height: cardHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(palette.cardBorder, lineWidth: 1)
                    )

                case .text:
                    // Figma 78:669: 91pt bordered card (#565656), 4pt padding, snippet text + centered TXT icon at bottom
                    let previewText = snippetPreview(for: item)

                    VStack(spacing: 4) {
                        Text(previewText)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundColor(palette.completedTextColor)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .clipped()

                        TasklyIcon(
                            "Controls/txt-file",
                            fallback: "doc.text",
                            size: 20,
                            isTemplate: true,
                            preserveIntrinsicSize: true
                        )
                        .foregroundColor(palette.iconMuted)
                    }
                    .padding(4)
                    .frame(width: 91, height: cardHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(isHovered ? palette.accent.opacity(0.65) : palette.cardBorder, lineWidth: 1)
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

    private func snippetPreview(for item: MoodboardItem) -> String {
        if let content = moodboard.readTextContent(for: item)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !content.isEmpty {
            return String(content.prefix(180))
        }
        return item.displayTextTitle
    }
}
