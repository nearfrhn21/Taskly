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

            // Floating Copy Pill Button (matching mockup)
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
            .help(appState.allowCopyPasteItems ? "Copy notes to clipboard" : "Copy/Paste disabled in Settings")
        }
    }

    private func copyNotes() {
        guard appState.allowCopyPasteItems, !appState.noteText.isEmpty else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        // Include evaluated calculation results & totals in copied output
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

// MARK: - Native Notes Text Editor with Smart Lists, Live Calculator, Select All (⌘A), and Slim Scrollbar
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
        textView.isRichText = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.font = NSFont.systemFont(ofSize: 15, weight: .regular)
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
        if textView.string != text {
            textView.string = text
            textView.recomputeMath()
        }
        textView.textColor = palette.nsTextColor
        textView.insertionPointColor = palette.nsTextColor
        textView.placeholderColor = palette.nsPlaceholderColor
        textView.placeholderString = placeholder
        textView.allowCopyPaste = allowCopyPaste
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
            textView.recomputeMath()
            textView.needsDisplay = true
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

// MARK: - PlaceholderTextView with Smart Lists, Live Inline Calculations & Full Keyboard Shortcuts
private final class PlaceholderTextView: NSTextView {
    var placeholderString: String = "" {
        didSet { needsDisplay = true }
    }
    var placeholderColor: NSColor = NSColor(white: 1.0, alpha: 0.40) {
        didSet { needsDisplay = true }
    }
    var allowCopyPaste: Bool = true

    private var lineEvaluations: [NoteLineEvaluation] = []
    private let resultAccentColor = NSColor(red: 1.0, green: 0.54, blue: 0.17, alpha: 1.0) // #FF8A2B

    func recomputeMath() {
        lineEvaluations = NoteMathEngine.evaluateLines(in: string)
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

                    // Trigger 2: "1." (or "<N>.") + space -> numbered list item (clean normalized spacing)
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
                    // Empty bullet item -> exit list cleanly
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
                    // Empty numbered item -> exit list cleanly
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

    // MARK: - Keyboard Shortcuts (⌘A, ⌘C, ⌘V, ⌘X, ⌘Z)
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
            let font = self.font ?? NSFont.systemFont(ofSize: 15, weight: .regular)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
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
        let baseFont = self.font ?? NSFont.systemFont(ofSize: 15, weight: .regular)
        let resultFont = NSFont.monospacedDigitSystemFont(ofSize: baseFont.pointSize, weight: .medium)
        let totalFont = NSFont.monospacedDigitSystemFont(ofSize: baseFont.pointSize, weight: .semibold)
        let nsLength = (string as NSString).length

        for eval in lineEvaluations {
            guard eval.lineRange.length > 0, NSMaxRange(eval.lineRange) <= nsLength else { continue }
            // Anchor right after the last visible character on that line
            let lastCharRange = NSRange(location: NSMaxRange(eval.lineRange) - 1, length: 1)
            let glyphRange = layoutManager.glyphRange(forCharacterRange: lastCharRange, actualCharacterRange: nil)
            guard glyphRange.length > 0 else { continue }

            let charRect = layoutManager.boundingRect(forGlyphRange: glyphRange, in: textContainer)
            let drawPoint = NSPoint(
                x: origin.x + charRect.maxX + 1,
                y: origin.y + charRect.minY
            )

            let attrs: [NSAttributedString.Key: Any] = [
                .font: eval.isTotal ? totalFont : resultFont,
                .foregroundColor: resultAccentColor
            ]
            (eval.displayText as NSString).draw(at: drawPoint, withAttributes: attrs)
        }
    }
}
