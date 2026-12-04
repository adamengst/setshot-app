import SwiftUI
import AppKit

/// A command in a row's contextual menu. The row uses the list twice: SwiftUI shows it
/// for a click on the row's empty area, and RowTextView adds it to the system's text
/// menu for a click on the text.
struct RowCommand {
    let title: String
    var isDestructive = false
    let action: () -> Void
}

/// A command in the system's text menu. It carries its own action, rather than finding it
/// through the row, because the row can be redrawn while the menu is open.
private final class RowCommandItem: NSMenuItem {
    private let run: () -> Void

    init(title: String, run: @escaping () -> Void) {
        self.run = run
        super.init(title: title, action: #selector(choose), keyEquivalent: "")
        target = self
    }

    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    @objc private func choose() { run() }
}

private extension NSMenu {
    /// Puts the commands above the system's items, calling `beforeRunning` ahead of
    /// whichever is chosen.
    func insertRowCommands(_ commands: [RowCommand],
                           beforeRunning: @escaping () -> Void = {}) {
        var index = 0
        for command in commands {
            insertItem(RowCommandItem(title: command.title) {
                beforeRunning()
                command.action()
            }, at: index)
            insertItem(.separator(), at: index + 1)
            index += 2
        }
    }
}

/// The SwiftUI half: the contents of a `.contextMenu`.
struct RowCommandMenu: View {
    let commands: [RowCommand]

    var body: some View {
        ForEach(commands.indices, id: \.self) { index in
            if index > 0 { Divider() }
            Button(commands[index].title,
                   role: commands[index].isDestructive ? .destructive : nil,
                   action: commands[index].action)
        }
    }
}

/// Selectable text whose contextual menu starts with the row's own commands.
///
/// SwiftUI's selectable Text always shows the system text menu and ignores any
/// `.contextMenu` around it, so a click on the text offered none of the row's commands.
/// NSTextView lets its delegate add to that menu.
struct RowTextView: NSViewRepresentable {
    let text: NSAttributedString
    let commands: [RowCommand]

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSTextView {
        // TextKit 1, which is what sizeThatFits measures with.
        let textView = RowNSTextView(usingTextLayoutManager: false)
        textView.isEditable = false
        textView.isSelectable = true
        textView.drawsBackground = false
        textView.textContainerInset = .zero
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = false
        // VoiceOver would otherwise announce a text area, as if it could be edited.
        textView.setAccessibilityRole(.staticText)
        textView.delegate = context.coordinator
        return textView
    }

    func updateNSView(_ textView: NSTextView, context: Context) {
        context.coordinator.commands = commands
        // Replacing the text drops the selection, so only do it for new text.
        if textView.textStorage?.isEqual(to: text) == false {
            textView.textStorage?.setAttributedString(text)
        }
    }

    /// As wide as the text needs, up to the width offered, the way Text sizes itself.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSTextView,
                      context: Context) -> CGSize? {
        context.coordinator.measure(text, width: proposal.width ?? .infinity)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var commands: [RowCommand] = []

        // Measured apart from the text view, so that trying out a width never disturbs
        // the layout on screen.
        private let storage = NSTextStorage()
        private let layoutManager = NSLayoutManager()
        private let container = NSTextContainer()
        private var sizes: [CGFloat: CGSize] = [:]

        override init() {
            super.init()
            container.lineFragmentPadding = 0
            layoutManager.addTextContainer(container)
            storage.addLayoutManager(layoutManager)
        }

        func measure(_ text: NSAttributedString, width: CGFloat) -> CGSize {
            if !storage.isEqual(to: text) {
                storage.setAttributedString(text)
                sizes = [:]
            }
            // SwiftUI offers zero to find the minimum width and infinity for the maximum.
            let width = min(max(width, 1), 100_000)
            if let size = sizes[width] { return size }
            container.size = CGSize(width: width, height: .greatestFiniteMagnitude)
            layoutManager.ensureLayout(for: container)
            let used = layoutManager.usedRect(for: container)
            let size = CGSize(width: min(ceil(used.width), width), height: ceil(used.height))
            sizes[width] = size
            return size
        }

        func textView(_ view: NSTextView, menu: NSMenu, for event: NSEvent,
                      at charIndex: Int) -> NSMenu? {
            menu.insertRowCommands(commands)
            return menu
        }
    }
}

private final class RowNSTextView: NSTextView {
    // Tab should go between fields and buttons, not stop at every row's text.
    override var canBecomeKeyView: Bool { false }

    // Each row is its own text view, and without this every one clicked keeps its
    // selection.
    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned { setSelectedRange(NSRange(location: 0, length: 0)) }
        return resigned
    }
}

/// The Journal's note field: plain, growing with its text, and offering the row's
/// commands above the system's editing menu for the same reason as RowTextView.
struct RowNoteField: NSViewRepresentable {
    @Binding var text: String
    let placeholder: String
    let commands: [RowCommand]
    /// Called when editing ends, by Return or by leaving the field.
    let onCommit: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSTextField {
        let field = NoteNSTextField(string: text)
        Self.configure(field)
        field.placeholderString = placeholder
        field.textColor = .systemRed
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        (field as? NoteNSTextField)?.commands = commands
        if field.currentEditor() == nil, field.stringValue != text { field.stringValue = text }
    }

    /// Fills the width offered and is as tall as the text needs.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSTextField,
                      context: Context) -> CGSize? {
        let width = proposal.width ?? 200
        let measuring = context.coordinator.measuringField
        measuring.stringValue = text
        let bounds = NSRect(x: 0, y: 0, width: min(max(width, 20), 100_000), height: 100_000)
        return CGSize(width: width, height: ceil(measuring.cell?.cellSize(forBounds: bounds).height ?? 15))
    }

    /// What affects measuring, shared by the field shown and the one that measures.
    private static func configure(_ field: NSTextField) {
        field.font = .preferredFont(forTextStyle: .callout)
        field.isBordered = false
        field.usesSingleLineMode = false
        field.lineBreakMode = .byWordWrapping
        field.cell?.wraps = true
        field.cell?.isScrollable = false
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: RowNoteField
        /// The field on screen can't measure while it is being edited: its own text is
        /// out of date until editing ends.
        let measuringField = NSTextField(string: "")

        init(_ parent: RowNoteField) {
            self.parent = parent
            super.init()
            RowNoteField.configure(measuringField)
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            parent.text = field.stringValue
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            parent.text = field.stringValue
            parent.onCommit()
        }
    }
}

private final class NoteNSTextField: NSTextField {
    var commands: [RowCommand] = []

    // A field is the delegate of the text view that edits it, so it gets this
    // NSTextViewDelegate call.
    @objc(textView:menu:forEvent:atIndex:)
    func textView(_ view: NSTextView, menu: NSMenu, for event: NSEvent,
                  at charIndex: Int) -> NSMenu? {
        // Ending editing first saves a note still being typed, which would otherwise go
        // when the command removes the row.
        menu.insertRowCommands(commands) { [weak self] in
            self?.window?.makeFirstResponder(nil)
        }
        return menu
    }
}
