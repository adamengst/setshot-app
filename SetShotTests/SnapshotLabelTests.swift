import XCTest
@testable import SetShot

/// Renaming a snapshot saved "Today at 11:14 AM" into its name, where it stayed
/// "Today" for good.
final class SnapshotLabelTests: XCTestCase {

    private func snapshot(_ date: Date, label: String? = nil) -> StoredSnapshot {
        StoredSnapshot(url: URL(fileURLWithPath: "/tmp/setshot_test.txt.gz"),
                       date: date, customLabel: label)
    }

    private let old = Date(timeIntervalSinceNow: -10 * 86_400)

    private func time(_ date: Date) -> String { date.formatted(.dateTime.hour().minute()) }

    func testRenameTextIsNeverRelative() {
        for date in [Date(), Date(timeIntervalSinceNow: -86_400)] {
            let text = snapshot(date).renameText
            XCTAssertFalse(text.contains("Today") || text.contains("Yesterday"), text)
        }
    }

    func testRenameTextKeepsAnExistingName() {
        XCTAssertEqual(snapshot(old, label: "Before update").renameText, "Before update")
    }

    func testSavedRelativeDayBecomesADate() {
        let date = snapshot(old).displayName
        for day in ["Today", "Yesterday"] {
            let s = snapshot(old, label: "\(day) at \(time(old)) (home)")
            XCTAssertEqual(s.displayName, "\(date) (home)")
            XCTAssertEqual(s.exportLabel, "\(date) (home)")
            XCTAssertEqual(s.renameText, "\(date) (home)")
        }
    }

    func testOtherNamesAreLeftAlone() {
        let otherTime = time(old.addingTimeInterval(3 * 3600))
        for name in ["Today at \(otherTime)", "Today", "Todays at \(time(old))"] {
            XCTAssertEqual(snapshot(old, label: name).displayName, name)
        }
    }
}
