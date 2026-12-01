import SwiftUI
import AppKit

public struct NotesView: View {
    @EnvironmentObject var appState: AppState
    @State private var didCopyRecently: Bool = false

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)
        let canCopy = appState.allowCopyPasteItems && !appState.noteText.isEmpty

        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                NativeNotesTextEditor(
                    text: Binding(
                        get: { appState.noteText },
                        set: { appState.updateNoteText($0) }
                    ),
                    placeholder: "Just type here...",
                    theme: appState.theme,
                    allowCopyPaste: appState.allowCopyPasteItems
                )
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 6)
            }

            // Floating Copy Pill Button (copies as unformatted plain text)
            Button(action: {
                copyNotes()
            }) {
                HStack(spacing: 5) {
                    Image(systemName: didCopyRecently ? "checkmark" : "square.on.square")
                        .font(.system(size: 11, weight: .medium))
                    Text(didCopyRecently ? "Copied" : "Copy")
                        .font(.system(size: 12, weight: .regular))
                }
                .foregroundColor(canCopy ? palette.textPrimary : palette.textTertiary)
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(palette.surfaceHighlight)
                )
            }
            .buttonStyle(.plain)
            .disabled(!canCopy)
            .contentShape(Rectangle())
            .padding(.trailing, 16)
            .padding(.bottom, 6)
            .help(appState.allowCopyPasteItems ? "Copy notes as plain text" : "Copy/Paste disabled in Settings")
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
        textView.listMarkerColor = palette.isLight ? NSColor(white: 0.48, alpha: 1.0) : NSColor(white: 0.52, alpha: 1.0)
        textView.subtleSymbolColor = palette.isLight ? NSColor(white: 0.56, alpha: 1.0) : NSColor(white: 0.45, alpha: 1.0)
        textView.resultColor = palette.isLight
            ? NSColor(red: 0.17, green: 0.39, blue: 0.87, alpha: 1.0) // #2B63DE
            : NSColor(red: 0.31, green: 0.53, blue: 1.00, alpha: 1.0) // #4F87FF
        textView.textColor = palette.nsTextColor
        textView.insertionPointColor = palette.nsTextColor
        textView.textContainerInset = NSSize(width: 0, height: 4)
        textView.placeholderString = placeholder
        textView.placeholderColor = palette.nsPlaceholderColor
        textView.allowCopyPaste = allowCopyPaste
        textView.delegate = context.coordinator

        scrollView.documentView = textView
        context.coordinator.textView = textView

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            textView.window?.makeFirstResponder(textView)
        }

        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        let palette = ThemePalette.palette(for: theme)
        if let scroller = nsView.verticalScroller as? SlimScroller {
            scroller.knobColor = palette.nsScrollerColor
            scroller.needsDisplay = true
        }
        guard let textView = nsView.documentView as? PlaceholderTextView else { return }
        let themeChanged = textView.primaryTextColor != palette.nsTextColor
        textView.primaryTextColor = palette.nsTextColor
        textView.listMarkerColor = palette.isLight ? NSColor(white: 0.48, alpha: 1.0) : NSColor(white: 0.52, alpha: 1.0)
        textView.subtleSymbolColor = palette.isLight ? NSColor(white: 0.56, alpha: 1.0) : NSColor(white: 0.45, alpha: 1.0)
        textView.resultColor = palette.isLight
            ? NSColor(red: 0.17, green: 0.39, blue: 0.87, alpha: 1.0) // #2B63DE
            : NSColor(red: 0.31, green: 0.53, blue: 1.00, alpha: 1.0) // #4F87FF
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
        textView.needsDisplay = true
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: NativeNotesTextEditor
        weak var textView: PlaceholderTextView?

        init(_ parent: NativeNotesTextEditor) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = textView else { return }
            self.parent.text = textView.string
            textView.recomputeMathAndStyle()
            textView.needsDisplay = true
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            textView?.syncTypingAttributes()
        }
    }
}

// MARK: - Slim Custom Scroller
private final class SlimScroller: NSScroller {
    var knobColor: NSColor = NSColor(white: 1.0, alpha: 0.38)

    override class var isCompatibleWithOverlayScrollers: Bool { true }

    override func drawKnob() {
        let knobRect = rect(for: .knob)
        let slimRect = NSRect(
            x: bounds.maxX - 5,
            y: knobRect.minY,
            width: 3.5,
            height: max(30, knobRect.height)
        )
        let path = NSBezierPath(roundedRect: slimRect, xRadius: 1.75, yRadius: 1.75)
        knobColor.setFill()
        path.fill()
    }

    override func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {}
}

// MARK: - PlaceholderTextView with Smart Lists, Gray Markers, Indentation, Orange Math Symbols & Plain-Text Copy
private final class PlaceholderTextView: NSTextView {
    var baseFont: NSFont = NSFont.systemFont(ofSize: 15, weight: .regular)
    var primaryTextColor: NSColor = .white
    var listMarkerColor: NSColor = NSColor(white: 0.52, alpha: 1.0)
    var subtleSymbolColor: NSColor = NSColor(white: 0.45, alpha: 1.0)
    var resultColor: NSColor = NSColor(red: 0.31, green: 0.53, blue: 1.00, alpha: 1.0)
    var placeholderString: String = "" {
        didSet { needsDisplay = true }
    }
    var placeholderColor: NSColor = NSColor(white: 1.0, alpha: 0.40) {
        didSet { needsDisplay = true }
    }
    var allowCopyPaste: Bool = true

    private var lineEvaluations: [NoteLineEvaluation] = []
    private let operatorAccentColor = NSColor(red: 1.0, green: 0.54, blue: 0.17, alpha: 1.0) // #FF8A2B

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
        style.lineSpacing = 3
        style.firstLineHeadIndent = 0
        style.headIndent = 0
        return style
    }

    private func listParagraphStyle(isNumbered: Bool) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 3
        style.firstLineHeadIndent = 10
        style.headIndent = isNumbered ? 28 : 22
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

    /// Styles list markers in gray with indentation, and math symbols on calculating lines in orange.
    /// Does not modify characters, so undo history and cursor stay completely intact.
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

        // 2. Style bullet & numbered list markers (gray marker ONLY + subtle indentation)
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

        // 3. Highlight math symbols in warm orange on actively calculating lines
        for eval in lineEvaluations {
            guard eval.lineRange.length > 0, NSMaxRange(eval.lineRange) <= fullLength else { continue }
            let start = eval.lineRange.location
            let end = NSMaxRange(eval.lineRange)

            // Skip optional list prefix so e.g. "1." dot isn't touched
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

    // MARK: - Always Copy / Cut as Unformatted Plain Text (zero RTF, zero colors/indentation)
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

                    // Trigger 1: "-" + space -> "• " bullet list
                    if let dashMatch = prefix.range(of: #"^([ \t]*)-$"#, options: .regularExpression) {
                        let indent = String(prefix[dashMatch].dropLast())
                        let replacement = "\(indent)• "
                        if shouldChangeText(in: prefixRange, replacementString: replacement) {
                            replaceCharacters(in: prefixRange, with: replacement)
                            didChangeText()
                            return
                        }
                    }

                    // Trigger 2: "1." (or "<N>.") + space -> numbered list item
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

            // 1. Bullet list continuation ("• ")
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

            // 2. Numbered list continuation ("1. " -> "2. ", etc.)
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

    // MARK: - Keyboard Shortcuts (⌘A, ⌘C plain text, ⌘V plain text, ⌘X plain text, ⌘Z)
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

    // MARK: - Drawing Placeholder + Live Inline Calculation Results
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // 1. Placeholder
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

        // 2. Live inline calculation results & "total" sum drawn neatly in warm orange right after each matching line
        guard !lineEvaluations.isEmpty,
              let layoutManager = self.layoutManager,
              let textContainer = self.textContainer else { return }

        let origin = textContainerOrigin
        let resultFont = NSFont.monospacedDigitSystemFont(ofSize: baseFont.pointSize, weight: .medium)
        let totalFont = NSFont.monospacedDigitSystemFont(ofSize: baseFont.pointSize, weight: .semibold)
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

            // Draw results in crisp green (and subtle gray for the "=" prefix on "total = <sum>")
            let fontToUse = eval.isTotal ? totalFont : resultFont
            if eval.isTotal && eval.displayText.hasPrefix(" = ") {
                let eqPart = " = " as NSString
                let numPart = String(eval.displayText.dropFirst(3)) as NSString
                let eqAttrs: [NSAttributedString.Key: Any] = [
                    .font: fontToUse,
                    .foregroundColor: subtleSymbolColor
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
