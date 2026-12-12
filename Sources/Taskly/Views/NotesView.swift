import SwiftUI
import AppKit

public struct NotesView: View {
    @EnvironmentObject var appState: AppState
    @State private var didCopyRecently: Bool = false
    @State private var isNotesListOpen: Bool = false
    @State private var hoveredNoteId: UUID? = nil
    @State private var hoveredDeleteNoteId: UUID? = nil
    @State private var isHoveringListBtn: Bool = false
    @State private var isHoveringNewNote: Bool = false

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let canCopy = appState.allowCopyPasteItems && !appState.noteText.isEmpty

        ZStack(alignment: .topTrailing) {
            // Main Editable Scratchpad Area (Figma Content 75:2247: left 16pt, top 33pt, right scrollbar 5pt)
            NativeNotesTextEditor(
                text: Binding(
                    get: { appState.noteText },
                    set: { appState.updateNoteText($0) }
                ),
                placeholder: "Just type here...",
                theme: appState.theme,
                allowCopyPaste: appState.allowCopyPasteItems
            )
            .padding(.top, appState.activeTopInset)
            .padding(.leading, 11) // 11pt + 5pt lineFragmentPadding = 16pt exact text alignment
            .padding(.trailing, 5)
            .padding(.bottom, 12)

            // Subtle backdrop scrim when Notes list is open so underlying text doesn't clash visually
            if isNotesListOpen {
                Color.black.opacity(palette.isLight ? 0.05 : 0.30)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.spring(response: 0.2, dampingFraction: 0.88)) {
                            isNotesListOpen = false
                        }
                    }
                    .transition(.opacity)
            }

            // Top-Right Utility Controls: Previous Notes List Icon + Copy Pill
            HStack(spacing: 4) {
                Button(action: {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.86)) {
                        isNotesListOpen.toggle()
                    }
                }) {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(
                            isNotesListOpen
                                ? palette.accent
                                : (isHoveringListBtn ? palette.textPrimary : palette.iconMuted)
                        )
                        .frame(width: 24, height: 24)
                        .background(
                            Circle()
                                .fill(palette.activePillHighlight)
                        )
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isHoveringListBtn = hovering
                }
                .tasklyTooltip("Notes (\(appState.notes.count))", edge: .bottomTrailing)

                Button(action: {
                    copyNotes()
                }) {
                    HStack(spacing: 4) {
                        if didCopyRecently {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .semibold))
                                .frame(width: 20, height: 20)
                        } else {
                            TasklyIcon(
                                "Controls/copy",
                                fallback: "square.on.square",
                                size: 20,
                                isTemplate: true,
                                preserveIntrinsicSize: true
                            )
                        }

                        Text(didCopyRecently ? "Copied" : "Copy")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundColor(canCopy ? palette.textPrimary : palette.placeholderColor)
                    .padding(.leading, 6)
                    .padding(.trailing, 8)
                    .padding(.vertical, 2)
                    .frame(height: 24)
                    .background(
                        Capsule()
                            .fill(palette.activePillHighlight)
                    )
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(!canCopy)
                .tasklyTooltip(appState.allowCopyPasteItems ? "Copy plain text" : "Copy disabled", edge: .bottomTrailing)
            }
            .padding(.top, 5)
            .padding(.trailing, 5)

            // Floating Previous Notes List Popover
            if isNotesListOpen {
                notesListPopover(palette: palette)
                    .padding(.top, 35)
                    .padding(.trailing, 10)
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topTrailing)))
            }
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
        isNotesListOpen = false
        hoveredNoteId = nil
        hoveredDeleteNoteId = nil
        isHoveringListBtn = false
        isHoveringNewNote = false
    }

    @ViewBuilder
    private func notesListPopover(palette: ThemePalette) -> some View {
        let popoverBg = palette.isLight
            ? Color.white.opacity(0.98)
            : Color(red: 20.0 / 255.0, green: 20.0 / 255.0, blue: 22.0 / 255.0)
        let popoverStroke = palette.isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.11)
        let sortedNotes = appState.notes.sorted { $0.updatedAt > $1.updatedAt }

        VStack(spacing: 5) {
            // Compact Header: Notes count + New Pill Button
            HStack(spacing: 6) {
                HStack(spacing: 5) {
                    Text("Notes")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(palette.textSecondary)

                    Text("\(sortedNotes.count)")
                        .font(.system(size: 10.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundColor(palette.textTertiary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            Capsule()
                                .fill(palette.activePillHighlight.opacity(0.7))
                        )
                }

                Spacer()

                Button(action: {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.88)) {
                        appState.createNewNote()
                        isNotesListOpen = false
                    }
                }) {
                    HStack(spacing: 3) {
                        Image(systemName: "plus")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("New")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundColor(palette.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(
                        Capsule()
                            .fill(palette.accent.opacity(isHoveringNewNote ? 0.22 : 0.13))
                    )
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.12)) {
                        isHoveringNewNote = hovering
                    }
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 2)

            Rectangle()
                .fill(palette.divider.opacity(0.75))
                .frame(height: 0.75)
                .padding(.horizontal, 4)

            // Content-hugging note list (only scrolls when > 4 notes; zero dead space for 1-4 notes)
            if sortedNotes.count > 4 {
                ScrollView(.vertical, showsIndicators: false) {
                    noteRowsStack(sortedNotes: sortedNotes, palette: palette)
                }
                .frame(height: 140)
            } else {
                noteRowsStack(sortedNotes: sortedNotes, palette: palette)
            }
        }
        .padding(6)
        .frame(width: 240)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(popoverBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(popoverStroke, lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(palette.isLight ? 0.12 : 0.48), radius: 16, x: 0, y: 6)
    }

    @ViewBuilder
    private func noteRowsStack(sortedNotes: [NoteItem], palette: ThemePalette) -> some View {
        VStack(spacing: 2) {
            ForEach(sortedNotes) { note in
                let isActive = (note.id == appState.activeNoteId)
                let isHovered = (hoveredNoteId == note.id)
                let isDeleteHovered = (hoveredDeleteNoteId == note.id)
                let canDelete = (appState.notes.count > 1) || !note.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

                HStack(spacing: 8) {
                    Capsule()
                        .fill(isActive ? palette.accent : Color.clear)
                        .frame(width: 2.5, height: 14)

                    Text(note.previewTitle)
                        .font(.system(size: 12.5, weight: isActive ? .medium : .regular))
                        .foregroundColor(isActive ? palette.textPrimary : palette.textPrimary.opacity(0.80))
                        .lineLimit(1)

                    Spacer(minLength: 6)

                    if isHovered && canDelete {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.14)) {
                                appState.deleteNote(note)
                            }
                        }) {
                            Image(systemName: "trash")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundColor(isDeleteHovered ? NotchTheme.weekendRed : palette.iconMuted)
                                .frame(width: 22, height: 22)
                                .background(
                                    Circle()
                                        .fill(isDeleteHovered ? NotchTheme.weekendRed.opacity(0.14) : Color.clear)
                                )
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .onHover { hovering in
                            withAnimation(.easeInOut(duration: 0.1)) {
                                hoveredDeleteNoteId = hovering ? note.id : (hoveredDeleteNoteId == note.id ? nil : hoveredDeleteNoteId)
                            }
                        }
                    } else {
                        Text(note.formattedTimestamp)
                            .font(.system(size: 10.5, weight: .regular))
                            .monospacedDigit()
                            .foregroundColor(palette.textTertiary)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 7)
                .frame(height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            isHovered
                                ? palette.activePillHighlight.opacity(0.90)
                                : (isActive ? palette.activePillHighlight.opacity(0.55) : Color.clear)
                        )
                )
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        hoveredNoteId = hovering ? note.id : (hoveredNoteId == note.id ? nil : hoveredNoteId)
                    }
                }
                .onTapGesture {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.88)) {
                        appState.selectNote(note)
                        isNotesListOpen = false
                    }
                }
            }
        }
    }

    private func copyNotes() {
        guard appState.allowCopyPasteItems, !appState.noteText.isEmpty else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        // Write strictly unformatted plain text (.string only, zero RTF/attributes)
        let output = NoteMathEngine.renderedPlainText(from: appState.noteText)
        pb.setString(output, forType: .string)
        SoundManager.shared.playNotesCopy()

        withAnimation(.easeInOut(duration: 0.15)) {
            didCopyRecently = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeInOut(duration: 0.15)) {
                didCopyRecently = false
            }
        }
    }
}

// MARK: - Native Notes Text Editor with Smart Lists, Live Calculator, Styling & Plain-Text Copy
private struct NativeNotesTextEditor: NSViewRepresentable {
    @Binding var text: String
    let placeholder: String
    let theme: AppTheme
    let allowCopyPaste: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let palette = ThemePalette.palette(for: theme)

        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = false
        scrollView.scrollerStyle = .overlay
        let scroller = SlimScroller()
        scroller.knobColor = palette.nsScrollerColor
        scroller.trackColor = palette.nsScrollerTrackColor
        scroller.isHidden = true
        scrollView.verticalScroller = scroller

        let contentSize = scrollView.contentSize
        let textStorage = NSTextStorage()
        let layoutManager = NSLayoutManager()
        textStorage.addLayoutManager(layoutManager)

        let textContainer = NSTextContainer(containerSize: NSSize(width: contentSize.width, height: CGFloat.greatestFiniteMagnitude))
        textContainer.widthTracksTextView = true
        textContainer.lineFragmentPadding = 5.0
        layoutManager.addTextContainer(textContainer)

        let textView = PlaceholderTextView(frame: NSRect(origin: .zero, size: contentSize), textContainer: textContainer)
        textView.minSize = NSSize(width: 0.0, height: contentSize.height)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.drawsBackground = false
        textView.backgroundColor = .clear
        textView.isEditable = true
        textView.isSelectable = true
        textView.allowsUndo = true
        textView.isRichText = true
        textView.importsGraphics = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.baseFont = NSFont.systemFont(ofSize: 15, weight: .regular)
        textView.font = textView.baseFont
        textView.primaryTextColor = palette.nsTextColor
        textView.listMarkerColor = palette.isLight ? NSColor(white: 0.40, alpha: 1.0) : NSColor(white: 1.0, alpha: 0.80)
        textView.subtleSymbolColor = palette.nsTextColor
        textView.operatorAccentColor = palette.nsMathHighlightColor
        textView.resultColor = palette.nsMathHighlightColor
        textView.textColor = palette.nsTextColor
        textView.insertionPointColor = palette.nsTextColor
        textView.textContainerInset = NSSize(width: 0, height: 0)
        textView.placeholderString = placeholder
        textView.placeholderColor = palette.nsPlaceholderColor
        textView.allowCopyPaste = allowCopyPaste
        textView.delegate = context.coordinator

        scrollView.documentView = textView
        context.coordinator.textView = textView
        context.coordinator.scrollView = scrollView

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            textView.window?.makeFirstResponder(textView)
            context.coordinator.updateScrollerVisibility()
        }

        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        let palette = ThemePalette.palette(for: theme)
        if let scroller = nsView.verticalScroller as? SlimScroller {
            scroller.knobColor = palette.nsScrollerColor
            scroller.trackColor = palette.nsScrollerTrackColor
            scroller.needsDisplay = true
        }
        guard let textView = nsView.documentView as? PlaceholderTextView else { return }
        let themeChanged = textView.primaryTextColor != palette.nsTextColor
        textView.primaryTextColor = palette.nsTextColor
        textView.listMarkerColor = palette.isLight ? NSColor(white: 0.40, alpha: 1.0) : NSColor(white: 1.0, alpha: 0.80)
        textView.subtleSymbolColor = palette.nsTextColor
        textView.operatorAccentColor = palette.nsMathHighlightColor
        textView.resultColor = palette.nsMathHighlightColor
        textView.insertionPointColor = palette.nsTextColor
        textView.placeholderColor = palette.nsPlaceholderColor
        textView.placeholderString = placeholder
        textView.allowCopyPaste = allowCopyPaste

        if textView.string != text {
            textView.string = text
            textView.recomputeMathAndStyle()
        } else if themeChanged {
            textView.recomputeMathAndStyle()
        }
        context.coordinator.updateScrollerVisibility()
        textView.needsDisplay = true
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: NativeNotesTextEditor
        weak var textView: PlaceholderTextView?
        weak var scrollView: NSScrollView?

        init(_ parent: NativeNotesTextEditor) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = textView else { return }
            self.parent.text = textView.string
            textView.recomputeMathAndStyle()
            updateScrollerVisibility()
            textView.needsDisplay = true
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            textView?.syncTypingAttributes()
        }

        func updateScrollerVisibility() {
            guard let textView = textView,
                  let scrollView = scrollView,
                  let layoutManager = textView.layoutManager,
                  let textContainer = textView.textContainer else { return }
            layoutManager.ensureLayout(for: textContainer)
            let usedHeight = layoutManager.usedRect(for: textContainer).height + (textView.textContainerInset.height * 2)
            let visibleHeight = scrollView.contentView.bounds.height
            let hasOverflow = visibleHeight > 0 && usedHeight > visibleHeight + 2
            scrollView.verticalScroller?.isHidden = !hasOverflow
            scrollView.verticalScroller?.needsDisplay = true
        }
    }
}

// MARK: - Custom Figma 6pt Capsule Scroller (Track #262626 + Thumb #6D6D6D)
private final class SlimScroller: NSScroller {
    var knobColor: NSColor = NSColor(red: 109.0 / 255.0, green: 109.0 / 255.0, blue: 109.0 / 255.0, alpha: 1.0)
    var trackColor: NSColor = NSColor(red: 38.0 / 255.0, green: 38.0 / 255.0, blue: 38.0 / 255.0, alpha: 1.0)

    override class var isCompatibleWithOverlayScrollers: Bool { true }

    override func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {
        guard knobProportion < 0.995, bounds.height > 20 else { return }
        let trackRect = NSRect(
            x: bounds.maxX - 6,
            y: bounds.minY + 8,
            width: 6,
            height: max(24, bounds.height - 16)
        )
        let path = NSBezierPath(roundedRect: trackRect, xRadius: 3, yRadius: 3)
        trackColor.setFill()
        path.fill()
    }

    override func drawKnob() {
        guard knobProportion < 0.995 else { return }
        let knobRect = rect(for: .knob)
        let trackTop = bounds.minY + 8
        let trackBottom = max(trackTop + 24, bounds.maxY - 8)
        let clampedY = max(trackTop, min(trackBottom - 26, knobRect.minY))
        let clampedH = min(trackBottom - clampedY, max(26, knobRect.height))
        let slimRect = NSRect(
            x: bounds.maxX - 6,
            y: clampedY,
            width: 6,
            height: clampedH
        )
        let path = NSBezierPath(roundedRect: slimRect, xRadius: 3, yRadius: 3)
        knobColor.setFill()
        path.fill()
    }
}

// MARK: - PlaceholderTextView with Smart Lists, Indentation, #2CFF76 Math Highlight & Plain-Text Copy
private final class PlaceholderTextView: NSTextView {
    var baseFont: NSFont = NSFont.systemFont(ofSize: 15, weight: .regular)
    var primaryTextColor: NSColor = .white
    var listMarkerColor: NSColor = NSColor(white: 1.0, alpha: 0.80)
    var subtleSymbolColor: NSColor = .white
    var operatorAccentColor: NSColor = NSColor(red: 44.0 / 255.0, green: 255.0 / 255.0, blue: 118.0 / 255.0, alpha: 1.0) // #2CFF76
    var resultColor: NSColor = NSColor(red: 44.0 / 255.0, green: 255.0 / 255.0, blue: 118.0 / 255.0, alpha: 1.0) // #2CFF76
    var placeholderString: String = "" {
        didSet { needsDisplay = true }
    }
    var placeholderColor: NSColor = NSColor(white: 1.0, alpha: 0.40) {
        didSet { needsDisplay = true }
    }
    var allowCopyPaste: Bool = true

    private var lineEvaluations: [NoteLineEvaluation] = []

    private static let bulletRegex = try? NSRegularExpression(pattern: #"^([ \t]*)(•) "#)
    private static let numberedRegex = try? NSRegularExpression(pattern: #"^([ \t]*)(\d+\.) "#)
    private static let mathOperatorSet: Set<unichar> = Set("+-*×/÷^%".utf16)
    private static let subtleMathSymbolSet: Set<unichar> = Set("()=".utf16)

    func recomputeMathAndStyle() {
        lineEvaluations = NoteMathEngine.evaluateLines(in: string)
        applyVisualStyling()
        syncTypingAttributes()
    }

    private func defaultParagraphStyle() -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 3.5
        style.firstLineHeadIndent = 0
        style.headIndent = 0
        return style
    }

    private func listParagraphStyle(isNumbered: Bool) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 3.5
        style.firstLineHeadIndent = 8
        style.headIndent = isNumbered ? 29 : 22
        return style
    }

    func syncTypingAttributes() {
        let nsText = string as NSString
        let sel = selectedRange()
        var pStyle = defaultParagraphStyle()
        if sel.location <= nsText.length {
            let lineRange = nsText.lineRange(for: NSRange(location: sel.location, length: 0))
            let lineStr = nsText.substring(with: lineRange)
            let lineNS = lineStr as NSString
            let full = NSRange(location: 0, length: lineNS.length)
            if Self.bulletRegex?.firstMatch(in: lineStr, range: full) != nil {
                pStyle = listParagraphStyle(isNumbered: false)
            } else if Self.numberedRegex?.firstMatch(in: lineStr, range: full) != nil {
                pStyle = listParagraphStyle(isNumbered: true)
            }
        }

        typingAttributes = [
            .font: baseFont,
            .foregroundColor: primaryTextColor,
            .paragraphStyle: pStyle
        ]
    }

    /// Styles list markers with subtle secondary tint + indentation, and math operators on calculating lines in #2CFF76.
    private func applyVisualStyling() {
        guard let storage = textStorage else { return }
        let fullLength = storage.length
        guard fullLength > 0 else { return }

        let savedSelection = selectedRange()
        let fullRange = NSRange(location: 0, length: fullLength)
        let nsText = storage.string as NSString

        storage.beginEditing()

        // 1. Reset base appearance
        storage.setAttributes([
            .font: baseFont,
            .foregroundColor: primaryTextColor,
            .paragraphStyle: defaultParagraphStyle()
        ], range: fullRange)

        // 2. Style bullet & numbered list markers
        let bulletStyle = listParagraphStyle(isNumbered: false)
        let numberedStyle = listParagraphStyle(isNumbered: true)

        var location = 0
        while location < fullLength {
            let lineRange = nsText.lineRange(for: NSRange(location: location, length: 0))
            let lineStr = nsText.substring(with: lineRange)
            let lineNS = lineStr as NSString
            let localRange = NSRange(location: 0, length: lineNS.length)

            if let match = Self.bulletRegex?.firstMatch(in: lineStr, range: localRange) {
                storage.addAttribute(.paragraphStyle, value: bulletStyle, range: lineRange)
                let markerLocal = match.range(at: 2)
                let markerGlobal = NSRange(location: lineRange.location + markerLocal.location, length: markerLocal.length)
                storage.addAttribute(.foregroundColor, value: listMarkerColor, range: markerGlobal)
            } else if let match = Self.numberedRegex?.firstMatch(in: lineStr, range: localRange) {
                storage.addAttribute(.paragraphStyle, value: numberedStyle, range: lineRange)
                let numLocal = match.range(at: 2)
                let numGlobal = NSRange(location: lineRange.location + numLocal.location, length: numLocal.length)
                storage.addAttribute(.foregroundColor, value: listMarkerColor, range: numGlobal)
            }

            location = NSMaxRange(lineRange)
            if lineRange.length == 0 { break }
        }

        // 3. Highlight math operators in Figma green (#2CFF76) on actively calculating lines
        for eval in lineEvaluations {
            guard eval.lineRange.length > 0, NSMaxRange(eval.lineRange) <= fullLength else { continue }
            let start = eval.lineRange.location
            let end = NSMaxRange(eval.lineRange)

            var scanStart = start
            let lineStr = nsText.substring(with: eval.lineRange)
            let localRange = NSRange(location: 0, length: (lineStr as NSString).length)
            if let m = Self.bulletRegex?.firstMatch(in: lineStr, range: localRange) {
                scanStart = start + m.range.length
            } else if let m = Self.numberedRegex?.firstMatch(in: lineStr, range: localRange) {
                scanStart = start + m.range.length
            }

            for idx in scanStart..<end {
                let ch = nsText.character(at: idx)
                if Self.mathOperatorSet.contains(ch) {
                    storage.addAttribute(.foregroundColor, value: operatorAccentColor, range: NSRange(location: idx, length: 1))
                } else if Self.subtleMathSymbolSet.contains(ch) {
                    storage.addAttribute(.foregroundColor, value: subtleSymbolColor, range: NSRange(location: idx, length: 1))
                }
            }
        }

        storage.endEditing()

        if savedSelection.location <= fullLength {
            setSelectedRange(savedSelection)
        }
    }

    // MARK: - Always Copy / Cut as Unformatted Plain Text
    override func copy(_ sender: Any?) {
        guard allowCopyPaste else { return }
        let sel = selectedRange()
        guard sel.length > 0 else { return }
        let nsText = string as NSString
        guard NSMaxRange(sel) <= nsText.length else { return }

        let selectedPlain = nsText.substring(with: sel)
        let plainWithMath = NoteMathEngine.renderedPlainText(from: selectedPlain)

        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(plainWithMath, forType: .string)
    }

    override func cut(_ sender: Any?) {
        guard allowCopyPaste else { return }
        let sel = selectedRange()
        guard sel.length > 0 else { return }
        copy(sender)
        if shouldChangeText(in: sel, replacementString: "") {
            replaceCharacters(in: sel, with: "")
            didChangeText()
        }
    }

    override func paste(_ sender: Any?) {
        guard allowCopyPaste else { return }
        pasteAsPlainText(sender)
    }

    // MARK: - Smart List Triggers ("- " -> "• ", "1. " -> numbered list)
    override func insertText(_ insertString: Any, replacementRange: NSRange) {
        let str: String? = (insertString as? String) ?? (insertString as? NSAttributedString)?.string

        if str == " " {
            let sel = selectedRange()
            if sel.length == 0 {
                let nsText = string as NSString
                let lineRange = nsText.lineRange(for: NSRange(location: sel.location, length: 0))
                let prefixLen = sel.location - lineRange.location
                if prefixLen > 0 {
                    let prefixRange = NSRange(location: lineRange.location, length: prefixLen)
                    let prefix = nsText.substring(with: prefixRange)

                    if let dashMatch = prefix.range(of: #"^([ \t]*)-$"#, options: .regularExpression) {
                        let indent = String(prefix[dashMatch].dropLast())
                        let replacement = "\(indent)• "
                        if shouldChangeText(in: prefixRange, replacementString: replacement) {
                            replaceCharacters(in: prefixRange, with: replacement)
                            didChangeText()
                            return
                        }
                    }

                    if let numMatch = prefix.range(of: #"^([ \t]*)(\d+)\.$"#, options: .regularExpression) {
                        let clean = String(prefix[numMatch])
                        let replacement = "\(clean) "
                        if shouldChangeText(in: prefixRange, replacementString: replacement) {
                            replaceCharacters(in: prefixRange, with: replacement)
                            didChangeText()
                            return
                        }
                    }
                }
            }
        }

        super.insertText(insertString, replacementRange: replacementRange)
    }

    // MARK: - Smart List Continuation / Exit on Return
    override func insertNewline(_ sender: Any?) {
        let sel = selectedRange()
        if sel.length == 0 {
            let nsText = string as NSString
            let lineRange = nsText.lineRange(for: NSRange(location: sel.location, length: 0))
            let lineBeforeCursor = nsText.substring(with: NSRange(location: lineRange.location, length: sel.location - lineRange.location))
            let fullLineRaw = nsText.substring(with: lineRange)
            let fullLineTrimmedNewline = fullLineRaw.trimmingCharacters(in: CharacterSet.newlines)

            if let bulletRegex = try? NSRegularExpression(pattern: #"^([ \t]*)• (.*)$"#),
               let match = bulletRegex.firstMatch(in: lineBeforeCursor, range: NSRange(location: 0, length: (lineBeforeCursor as NSString).length)) {
                let nsLine = lineBeforeCursor as NSString
                let indent = nsLine.substring(with: match.range(at: 1))
                let content = nsLine.substring(with: match.range(at: 2)).trimmingCharacters(in: .whitespaces)

                if content.isEmpty && fullLineTrimmedNewline.trimmingCharacters(in: .whitespaces) == "•" {
                    let clearRange = NSRange(location: lineRange.location, length: sel.location - lineRange.location)
                    if shouldChangeText(in: clearRange, replacementString: "") {
                        replaceCharacters(in: clearRange, with: "")
                        didChangeText()
                    }
                    return
                } else {
                    super.insertNewline(sender)
                    let nextPrefix = "\(indent)• "
                    let insertRange = selectedRange()
                    if shouldChangeText(in: insertRange, replacementString: nextPrefix) {
                        replaceCharacters(in: insertRange, with: nextPrefix)
                        didChangeText()
                    }
                    return
                }
            }

            if let numRegex = try? NSRegularExpression(pattern: #"^([ \t]*)(\d+)\. (.*)$"#),
               let match = numRegex.firstMatch(in: lineBeforeCursor, range: NSRange(location: 0, length: (lineBeforeCursor as NSString).length)) {
                let nsLine = lineBeforeCursor as NSString
                let indent = nsLine.substring(with: match.range(at: 1))
                let numStr = nsLine.substring(with: match.range(at: 2))
                let content = nsLine.substring(with: match.range(at: 3)).trimmingCharacters(in: .whitespaces)

                if content.isEmpty && fullLineTrimmedNewline.trimmingCharacters(in: .whitespaces) == "\(numStr)." {
                    let clearRange = NSRange(location: lineRange.location, length: sel.location - lineRange.location)
                    if shouldChangeText(in: clearRange, replacementString: "") {
                        replaceCharacters(in: clearRange, with: "")
                        didChangeText()
                    }
                    return
                } else if let currentNum = Int(numStr) {
                    super.insertNewline(sender)
                    let nextPrefix = "\(indent)\(currentNum + 1). "
                    let insertRange = selectedRange()
                    if shouldChangeText(in: insertRange, replacementString: nextPrefix) {
                        replaceCharacters(in: insertRange, with: nextPrefix)
                        didChangeText()
                    }
                    return
                }
            }
        }

        super.insertNewline(sender)
    }

    // MARK: - Clean Backspace on Bullet Prefix
    override func deleteBackward(_ sender: Any?) {
        let sel = selectedRange()
        if sel.length == 0 && sel.location >= 2 {
            let nsText = string as NSString
            let lineRange = nsText.lineRange(for: NSRange(location: sel.location, length: 0))
            let prefixLen = sel.location - lineRange.location
            if prefixLen == 2 {
                let range = NSRange(location: lineRange.location, length: 2)
                if nsText.substring(with: range) == "• " {
                    if shouldChangeText(in: range, replacementString: "") {
                        replaceCharacters(in: range, with: "")
                        didChangeText()
                        return
                    }
                }
            }
        }
        super.deleteBackward(sender)
    }

    // MARK: - Keyboard Shortcuts
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown else {
            return super.performKeyEquivalent(with: event)
        }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""

        if flags == .command {
            switch chars {
            case "a":
                self.selectAll(nil)
                return true
            case "c":
                if allowCopyPaste {
                    self.copy(nil)
                    SoundManager.shared.playNotesCopy()
                }
                return true
            case "v":
                if allowCopyPaste {
                    self.pasteAsPlainText(nil)
                }
                return true
            case "x":
                if allowCopyPaste {
                    self.cut(nil)
                }
                return true
            case "z":
                self.undoManager?.undo()
                return true
            default:
                break
            }
        } else if flags == [.command, .shift] && chars == "z" {
            self.undoManager?.redo()
            return true
        }

        return super.performKeyEquivalent(with: event)
    }

    // MARK: - Drawing Placeholder + Live Inline Calculation Results (#2CFF76)
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        if string.isEmpty && !placeholderString.isEmpty {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: baseFont,
                .foregroundColor: placeholderColor
            ]
            let origin = textContainerOrigin
            let padding = textContainer?.lineFragmentPadding ?? 5.0
            let rect = NSRect(
                x: origin.x + padding,
                y: origin.y,
                width: bounds.width - (origin.x + padding) - 10,
                height: bounds.height
            )
            (placeholderString as NSString).draw(in: rect, withAttributes: attrs)
            return
        }

        guard !lineEvaluations.isEmpty,
              let layoutManager = self.layoutManager,
              let textContainer = self.textContainer else { return }

        let origin = textContainerOrigin
        let resultFont = NSFont.monospacedDigitSystemFont(ofSize: baseFont.pointSize, weight: .regular)
        let totalFont = NSFont.monospacedDigitSystemFont(ofSize: baseFont.pointSize, weight: .medium)
        let nsLength = (string as NSString).length

        for eval in lineEvaluations {
            guard eval.lineRange.length > 0, NSMaxRange(eval.lineRange) <= nsLength else { continue }
            let lastCharRange = NSRange(location: NSMaxRange(eval.lineRange) - 1, length: 1)
            let glyphRange = layoutManager.glyphRange(forCharacterRange: lastCharRange, actualCharacterRange: nil)
            guard glyphRange.length > 0 else { continue }

            let charRect = layoutManager.boundingRect(forGlyphRange: glyphRange, in: textContainer)
            let drawPoint = NSPoint(
                x: origin.x + charRect.maxX + 1,
                y: origin.y + charRect.minY
            )

            let fontToUse = eval.isTotal ? totalFont : resultFont
            if eval.displayText.hasPrefix(" = ") {
                let eqPart = " = " as NSString
                let numPart = String(eval.displayText.dropFirst(3)) as NSString
                let eqAttrs: [NSAttributedString.Key: Any] = [
                    .font: fontToUse,
                    .foregroundColor: primaryTextColor
                ]
                let numAttrs: [NSAttributedString.Key: Any] = [
                    .font: fontToUse,
                    .foregroundColor: resultColor
                ]
                eqPart.draw(at: drawPoint, withAttributes: eqAttrs)
                let eqWidth = eqPart.size(withAttributes: eqAttrs).width
                numPart.draw(at: NSPoint(x: drawPoint.x + eqWidth, y: drawPoint.y), withAttributes: numAttrs)
            } else {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: fontToUse,
                    .foregroundColor: resultColor
                ]
                (eval.displayText as NSString).draw(at: drawPoint, withAttributes: attrs)
            }
        }
    }
}
