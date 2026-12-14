import SwiftUI

struct SnapshotLibraryView: View {
    @EnvironmentObject var appModel: AppModel
    @Environment(\.openWindow) private var openWindow
    @State private var selectedIDs: Set<String> = []
    @State private var isTakingSnapshot = false
    @State private var isComparing = false
    /// The capture or comparison in flight, held so Esc can cancel it.
    @State private var runningTask: Task<Void, Never>?
    @State private var errorMessage: String?
    @AppStorage("OldestFirst") private var oldestFirst = false
    @AppStorage("CompareAfterSnapshot") private var compareAfterSnapshot = true
    private enum Tab { case snapshots, journal, settings, about }
    @State private var activeTab: Tab = UserDefaults.standard.bool(forKey: "HasSeenAbout") ? .snapshots : .about

    private let currentMacOSMajor = ProcessInfo.processInfo.operatingSystemVersion.majorVersion

    private var allSnapshots: [StoredSnapshot] {
        let base = appModel.baseSnapshots.filter { $0.baseMacOSMajor == currentMacOSMajor }
        return (appModel.snapshots + base)
            .sorted { oldestFirst ? $0.date < $1.date : $0.date > $1.date }
    }

    private var descriptionsBySnapshotID: [String: [String]] {
        var result: [String: [String]] = [:]
        for entry in appModel.journal {
            // Only the first three per snapshot are shown, and skipping the rest
            // early avoids composing descriptions nothing will display.
            if (result[entry.afterSnapshotId]?.count ?? 0) >= 3 { continue }
            // Composed from the current knowledge base rather than the text stored
            // when the comparison ran, so entries written before a description
            // improved read the way a fresh comparison would. The stored text is
            // the fallback for a setting the KB no longer describes.
            let composed = rowDescription(domain: entry.domain, key: entry.key, kb: appModel.kb)
            result[entry.afterSnapshotId, default: []].append(composed ?? entry.entryDescription)
        }
        return result
    }

    private var selectedSorted: [StoredSnapshot] {
        allSnapshots.filter { selectedIDs.contains($0.id) }
    }

    // Role follows on-screen position (topmost/bottommost), so it flips
    // with the display order: newest-first keeps topmost = After, but
    // "Show oldest first" reverses the list, so topmost becomes Before.
    private var effectiveAfter:  StoredSnapshot? { oldestFirst ? selectedSorted.last  : selectedSorted.first }
    private var effectiveBefore: StoredSnapshot? { oldestFirst ? selectedSorted.first : selectedSorted.last  }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            switch activeTab {
            case .snapshots:
                if allSnapshots.isEmpty { emptyState } else { snapshotList }
            case .journal:
                JournalView(openSettings: { activeTab = .settings })
            case .settings:
                SettingsView()
            case .about:
                AboutView(openSettings: { activeTab = .settings })
            }
            if activeTab == .snapshots {
                Divider()
                footer
            }
        }
        .task {
            async let snapshots: Void = appModel.loadSnapshots()
            async let kb: Void = appModel.loadKB()
            async let journal: Void = appModel.refreshJournal()
            _ = await (snapshots, kb, journal)
            checkPendingComparison()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task {
                async let snapshots: Void = appModel.loadSnapshots()
                async let journal: Void = appModel.refreshJournal()
                _ = await (snapshots, journal)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .setshotOpenComparison)) { notification in
            guard let info = notification.userInfo,
                  let beforeID = info["beforeID"] as? String,
                  let afterID = info["afterID"] as? String else { return }
            UserDefaults.standard.removeObject(forKey: "PendingComparisonBeforeID")
            UserDefaults.standard.removeObject(forKey: "PendingComparisonAfterID")
            openComparison(beforeID: beforeID, afterID: afterID)
        }
        .onChange(of: selectedIDs) { _ in
            announceSelection()
        }
        .onChange(of: activeTab) { newTab in
            if newTab != .about {
                UserDefaults.standard.set(true, forKey: "HasSeenAbout")
            }
        }
        // Command-comma used to be a hidden button here, so the shortcut worked but no
        // menu item showed it. The SetShot menu owns it now and posts this.
        .onReceive(NotificationCenter.default.publisher(for: .setshotOpenSettings)) { _ in
            activeTab = .settings
        }
        // The same command, when it had to open this window first.
        .onAppear {
            guard appModel.nextWindowShowsSettings else { return }
            appModel.nextWindowShowsSettings = false
            activeTab = .settings
        }
        .alert("Error", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Subviews

    private var header: some View {
        HStack {
            Spacer()
            Picker("", selection: $activeTab) {
                Text("Snapshots").tag(Tab.snapshots)
                Text("Journal").tag(Tab.journal)
                Text("Settings").tag(Tab.settings)
                Text("About").tag(Tab.about)
            }
            .pickerStyle(.segmented)
            // At its own size the control gives every segment the width of the widest
            // label. A fixed 320-point frame squeezed it narrower, and each change of
            // selection briefly put it back at its own width before the frame won,
            // so the bar widened and shrank on every switch.
            .labelsHidden()
            .fixedSize()
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Text("No snapshots yet.")
                .font(.headline)
            Text("Use Take Snapshot below before and after making changes to compare what shifted.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var snapshotList: some View {
        // Computed once here, not inside the ForEach: a computed property is
        // re-evaluated on every access, so reading it per row walked the whole
        // journal once per snapshot.
        let descriptions = descriptionsBySnapshotID
        return ScrollView {
            VStack(spacing: 0) {
                ForEach(allSnapshots) { snapshot in
                    SnapshotRow(
                        snapshot: snapshot,
                        isSelected: selectedIDs.contains(snapshot.id),
                        role: roleLabel(for: snapshot),
                        changeDescriptions: descriptions[snapshot.id] ?? []
                    ) { flags in
                        toggleSelection(snapshot, modifiers: flags)
                    } onSetBefore: {
                        toggleSelection(snapshot, modifiers: .command)
                    } onSetAfter: {
                        toggleSelection(snapshot, modifiers: .shift)
                    } onRename: { newName in
                        Task { await appModel.renameSnapshot(snapshot, to: newName) }
                    } onDelete: {
                        deleteSnapshot(snapshot)
                    }
                    Divider()
                }
            }
        }
    }

    private func roleLabel(for snapshot: StoredSnapshot) -> String? {
        guard selectedSorted.count >= 2 else { return nil }
        if snapshot.id == effectiveAfter?.id  { return "After" }
        if snapshot.id == effectiveBefore?.id { return "Before" }
        return nil
    }

    private var footer: some View {
        HStack {
            if isTakingSnapshot {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Capturing…").foregroundStyle(.secondary).font(.callout)
                }
            } else {
                Button("Take Snapshot") { takeSnapshot() }
                    .buttonStyle(.borderedProminent)
            }
            Spacer()
            if isBusy {
                // While either spinner is turning this is the only place to say that
                // the work can be stopped, so it replaces the selection summary and
                // gives the shortcut back afterwards.
                Text("Press Esc to cancel")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if selectedIDs.count < 2 {
                Text("Select snapshots to compare. Command-click explicitly selects Before; Shift-click selects After.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else if let before = effectiveBefore, let after = effectiveAfter, before.id != after.id {
                Text("\(before.displayName)  →  \(after.displayName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isComparing {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Comparing…").foregroundStyle(.secondary).font(.callout)
                }
            } else {
                // On macOS 15 with Increase Contrast, a disabled prominent button keeps
                // its blue background but takes the dark disabled label color, so the
                // Compare button read black on dark blue whenever fewer than two
                // snapshots were selected (setshot-app issue 8). It is prominent only
                // while it can be used, and otherwise a plain button macOS greys out.
                if selectedSorted.count < 2 {
                    Button("Compare") { compare() }
                        .buttonStyle(.bordered)
                        .disabled(true)
                } else {
                    Button("Compare") { compare() }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(cancelShortcuts)
    }

    /// Esc, Command-period and Control-C, as hidden buttons.
    ///
    /// `.onKeyPress` would be the obvious way to do this but needs macOS 14, and the
    /// deployment target is 13.0. A button carrying a `keyboardShortcut` works on 13
    /// and routes through the responder chain, so the shortcut applies wherever focus
    /// happens to be in the window. They are only present while work is in flight, so
    /// Esc keeps its usual meaning the rest of the time.
    @ViewBuilder
    private var cancelShortcuts: some View {
        if isBusy {
            ZStack {
                Button("Cancel", action: cancelRunningWork)
                    .keyboardShortcut(.cancelAction)
                Button("Cancel", action: cancelRunningWork)
                    .keyboardShortcut(".", modifiers: .command)
                Button("Cancel", action: cancelRunningWork)
                    .keyboardShortcut("c", modifiers: .control)
            }
            .opacity(0)
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
        }
    }

    // MARK: - Actions

    /// Tells VoiceOver what the selection now is. Before and After are otherwise shown
    /// only as small labels on the rows, which VoiceOver doesn't revisit on its own.
    private func announceSelection() {
        let text: String
        if let before = effectiveBefore, let after = effectiveAfter, before.id != after.id {
            text = "Before: \(before.displayName). After: \(after.displayName). Ready to compare."
        } else if selectedIDs.count == 1 {
            text = "1 snapshot selected. Select another to compare."
        } else {
            text = "No snapshots selected."
        }
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: text,
            .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
    }

    private func toggleSelection(_ snapshot: StoredSnapshot, modifiers: NSEvent.ModifierFlags = []) {
        if modifiers.contains(.shift) {
            // Shift-click: force this snapshot as After, keep current Before
            var next: Set<String> = [snapshot.id]
            if let before = effectiveBefore, before.id != snapshot.id { next.insert(before.id) }
            selectedIDs = next
        } else if modifiers.contains(.command) {
            // Command-click: force this snapshot as Before, keep current After
            var next: Set<String> = [snapshot.id]
            if let after = effectiveAfter, after.id != snapshot.id { next.insert(after.id) }
            selectedIDs = next
        } else if selectedIDs.contains(snapshot.id) {
            selectedIDs.remove(snapshot.id)
        } else if selectedIDs.count < 2 {
            selectedIDs.insert(snapshot.id)
        } else {
            // Two already selected: deselect both and start fresh with the clicked one.
            // The next click will become After (if above) or Before (if below) naturally.
            selectedIDs = [snapshot.id]
        }
    }

    private func takeSnapshot() {
        isTakingSnapshot = true
        runningTask = Task {
            do {
                let taken = try await appModel.takeSnapshot(openComparison: compareAfterSnapshot)
                if let id = taken.comparisonID { openWindow(value: id) }
            } catch is CancellationError {
                // Cancelling is a choice, not a failure: no alert.
            } catch {
                errorMessage = error.localizedDescription
            }
            isTakingSnapshot = false
            runningTask = nil
        }
    }

    private func deleteSnapshot(_ snapshot: StoredSnapshot) {
        selectedIDs.remove(snapshot.id)
        Task { await appModel.deleteSnapshot(snapshot) }
    }

    private func compare() {
        guard let before = effectiveBefore, let after = effectiveAfter, before.id != after.id else { return }
        runComparison(before: before, after: after)
    }

    private func checkPendingComparison() {
        guard let beforeID = UserDefaults.standard.string(forKey: "PendingComparisonBeforeID"),
              let afterID = UserDefaults.standard.string(forKey: "PendingComparisonAfterID") else { return }
        UserDefaults.standard.removeObject(forKey: "PendingComparisonBeforeID")
        UserDefaults.standard.removeObject(forKey: "PendingComparisonAfterID")
        openComparison(beforeID: beforeID, afterID: afterID)
    }

    private func openComparison(beforeID: String, afterID: String) {
        Task {
            await appModel.loadSnapshots()
            let all = appModel.snapshots + appModel.baseSnapshots
            guard let before = all.first(where: { $0.id == beforeID }),
                  let after = all.first(where: { $0.id == afterID }) else { return }
            runComparison(before: before, after: after)
        }
    }

    private func runComparison(before: StoredSnapshot, after: StoredSnapshot) {
        isComparing = true
        runningTask = Task {
            do {
                let id = try await appModel.compareForWindow(before: before, after: after)
                openWindow(value: id)
            } catch is CancellationError {
                // No results window for a comparison the user abandoned.
            } catch {
                errorMessage = error.localizedDescription
            }
            isComparing = false
            runningTask = nil
        }
    }

    private var isBusy: Bool { isTakingSnapshot || isComparing }

    private func cancelRunningWork() {
        runningTask?.cancel()
    }
}

private struct SnapshotRow: View {
    let snapshot: StoredSnapshot
    let isSelected: Bool
    let role: String?
    let changeDescriptions: [String]
    let onTap: (NSEvent.ModifierFlags) -> Void
    let onSetBefore: () -> Void
    let onSetAfter: () -> Void
    let onRename: (String) -> Void
    let onDelete: () -> Void

    @State private var isEditing = false
    @State private var editText = ""

    private var descriptionSummary: String {
        if !changeDescriptions.isEmpty { return changeDescriptions.joined(separator: " · ") }
        guard let r = snapshot.recognizedCount else { return "" }
        if r > 0 { return "" }
        let u = snapshot.unrecognizedCount ?? 0
        return u > 0 ? "\(u) unrecognized \(u == 1 ? "change" : "changes")" : "No recognized changes"
    }

    var body: some View {
        HStack {
            if isEditing {
                RenameTextField(
                    text: $editText,
                    onCommit: commitRename,
                    onCancel: { isEditing = false }
                )
                Spacer()
            } else {
                Text(snapshot.displayName)
                    .foregroundStyle(.primary)
                    .font(.body)
                Text(descriptionSummary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !isEditing {
                changeCountLabel
                Text(snapshot.formattedFileSize)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            if isSelected && !isEditing {
                if let role {
                    Text(role)
                        .font(.caption.bold())
                        .foregroundStyle(Color.accentColor)
                } else {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                        .font(.caption.bold())
                        // The selected trait below says the same thing.
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(isSelected ? Color.accentColor.opacity(0.12) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture(count: 1) { if !isEditing { onTap(NSApp.currentEvent?.modifierFlags ?? []) } }
        // A tap gesture alone gives VoiceOver nothing to press, so the row was never
        // selectable and Compare stayed disabled. One element per row, read as its
        // name, summary and role, that VO-Space selects like a click. Command-click and
        // Shift-click have no VoiceOver equivalent, so they become named actions
        // (VO-Command-Space) and context menu items. While renaming, the text field
        // has to stay reachable on its own.
        .accessibilityElement(children: isEditing ? .contain : .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { if !isEditing { onTap([]) } }
        .accessibilityAction(named: "Use as Before") { onSetBefore() }
        .accessibilityAction(named: "Use as After") { onSetAfter() }
        .contextMenu {
            Button("Use as Before") { onSetBefore() }
            Button("Use as After") { onSetAfter() }
            if !snapshot.isBaseSnapshot {
                Divider()
                Button("Rename") {
                    editText = snapshot.renameText
                    isEditing = true
                }
                Button("Show in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([snapshot.url])
                }
                Divider()
                Button("Delete", role: .destructive) { onDelete() }
            }
        }
    }

    @ViewBuilder
    private var changeCountLabel: some View {
        if snapshot.fromBaseline {
            Text("First snapshot")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.trailing, 4)
        } else if let r = snapshot.recognizedCount, r > 0 {
            Text("\(r) change\(r == 1 ? "" : "s")")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.trailing, 4)
        }
    }

    private func commitRename() {
        let trimmed = editText.trimmingCharacters(in: .whitespaces)
        isEditing = false
        // Clicking away commits too, and an untouched field is not a new name.
        guard trimmed != snapshot.renameText else { return }
        onRename(trimmed)
    }
}

private struct RenameTextField: NSViewRepresentable {
    @Binding var text: String
    var onCommit: () -> Void
    var onCancel: () -> Void

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(string: text)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: NSFont.systemFontSize)
        field.delegate = context.coordinator
        DispatchQueue.main.async {
            field.window?.makeFirstResponder(field)
            field.currentEditor()?.selectAll(nil)
            context.coordinator.startMonitoring(field: field)
        }
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.onCommit = onCommit
        context.coordinator.onCancel = onCancel
        if field.currentEditor() == nil {
            field.stringValue = text
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    class Coordinator: NSObject, NSTextFieldDelegate {
        @Binding var text: String
        var onCommit: () -> Void = {}
        var onCancel: () -> Void = {}
        private var committed = false
        private var monitor: Any?

        init(text: Binding<String>) { _text = text }

        func startMonitoring(field: NSTextField) {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak field] event in
                guard let field, let window = field.window else { return event }
                let locationInWindow = event.locationInWindow
                let fieldFrameInWindow = field.convert(field.bounds, to: nil)
                if !fieldFrameInWindow.contains(locationInWindow) {
                    window.makeFirstResponder(nil)
                }
                return event
            }
        }

        func stopMonitoring() {
            if let m = monitor { NSEvent.removeMonitor(m) }
            monitor = nil
        }

        func controlTextDidChange(_ obj: Notification) {
            text = (obj.object as? NSTextField)?.stringValue ?? text
        }

        func controlTextDidEndEditing(_ obj: Notification) {
            stopMonitoring()
            guard !committed else { return }
            committed = true
            text = (obj.object as? NSTextField)?.stringValue ?? text
            onCommit()
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
                committed = true
                stopMonitoring()
                control.window?.makeFirstResponder(nil)
                onCancel()
                return true
            }
            return false
        }
    }
}
