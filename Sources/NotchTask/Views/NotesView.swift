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
        pb.setString(appState.noteText, forType: .string)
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

// MARK: - Native Notes Text Editor with Select All (⌘A), Copy/Paste, and Slim Scrollbar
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

// MARK: - PlaceholderTextView with Full Keyboard Shortcuts (⌘A, ⌘C, ⌘V, ⌘X, ⌘Z)
private final class PlaceholderTextView: NSTextView {
    var placeholderString: String = "" {
        didSet { needsDisplay = true }
    }
    var placeholderColor: NSColor = NSColor(white: 1.0, alpha: 0.40) {
        didSet { needsDisplay = true }
    }
    var allowCopyPaste: Bool = true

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

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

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
        }
    }
}
