import Foundation

struct StoredSnapshot: Identifiable, Sendable {
    var id: String { url.lastPathComponent }
    let url: URL
    let date: Date
    let customLabel: String?
    var isBaseSnapshot: Bool = false
    var baseDisplayName: String? = nil
    var baseMacOSMajor: Int? = nil
    var recognizedCount: Int? = nil
    var unrecognizedCount: Int? = nil
    var isScheduled: Bool = false
    var fromBaseline: Bool = false

    var fileSize: Int64? {
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        return attrs?[.size] as? Int64
    }

    var formattedFileSize: String {
        guard let bytes = fileSize else { return "" }
        let f = ByteCountFormatter()
        f.allowedUnits = [.useKB, .useMB]
        f.countStyle = .file
        return f.string(fromByteCount: bytes)
    }

    /// The Mac's name, with the characters a filename cannot carry removed.
    /// Exports are meant to be compared between machines, so the file has to say
    /// which one it came from.
    static var exportComputerName: String {
        let name = Host.current().localizedName ?? "Mac"
        return name.replacingOccurrences(of: "/", with: "-")
                   .replacingOccurrences(of: ":", with: "-")
    }

    private static let filenameDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")   // never localised separators in a filename
        f.dateFormat = "yyyy-MM-dd HHmm"
        return f
    }()

    /// Today's date, for exports that are not about a particular snapshot.
    static var exportDateStamp: String {
        filenameDateFormatter.string(from: Date()).prefix(10).description
    }

    /// Like `displayName`, but never relative. "Today at 15:12" is useless in a file
    /// still sitting in a folder next week, or opened on another Mac.
    var exportLabel: String {
        if let label = baseDisplayName { return label }
        if let label { return label }
        return Self.filenameDateFormatter.string(from: date)
    }

    var displayName: String {
        if let label = baseDisplayName { return label }
        if let label { return label }
        let cal = Calendar.current
        if cal.isDateInToday(date) {
            return "Today at \(timeText)"
        } else if cal.isDateInYesterday(date) {
            return "Yesterday at \(timeText)"
        } else {
            return absoluteDateText
        }
    }

    /// What the Rename field starts with. A name is saved as typed, so this must not
    /// say "Today": it would still say so next week.
    var renameText: String { label ?? absoluteDateText }

    /// The custom label, with a saved "Today at 11:14 AM" turned back into a date.
    /// Through 1.1 the Rename field started with `displayName`, so adding a note to the
    /// end saved the relative day too. Only text matching this snapshot's own time is
    /// replaced, which leaves alone anything the user typed for another reason.
    private var label: String? {
        guard let customLabel else { return nil }
        for day in ["Today", "Yesterday"] {
            let saved = "\(day) at \(timeText)"
            if customLabel.hasPrefix(saved) {
                return absoluteDateText + customLabel.dropFirst(saved.count)
            }
        }
        return customLabel
    }

    private var timeText: String { date.formatted(.dateTime.hour().minute()) }

    private var absoluteDateText: String {
        date.formatted(.dateTime.month(.abbreviated).day().hour().minute())
    }
}
