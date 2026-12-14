import XCTest
@testable import SetShot

/// A Time Machine disk that was only unplugged was reported as removed
/// (submissions issue 510). These run the whole comparison, script included.
final class TimeMachineDisksTests: XCTestCase {

    private struct Disk {
        var name: String?
        let id: String
        var mount: String? = nil
    }

    private let a = Disk(name: "Attic", id: "AAAA-1", mount: "/Volumes/Attic")
    private let b = Disk(name: "Barn", id: "BBBB-2", mount: "/Volumes/Barn")
    private let c = Disk(name: "Cellar", id: "CCCC-3")

    /// `configured` is what Time Machine's preferences list, readable only with Full
    /// Disk Access.
    private func snapshot(_ disks: [Disk], configured: [Disk] = []) -> Snapshot {
        var lines = ["NSGlobalDomain :: Unrelated = 1"]
        for (n, d) in configured.enumerated() {
            lines.append("/Library/Preferences/com.apple.TimeMachine.plist :: Destinations[\(n)].DestinationID = \(d.id)")
        }
        lines.append("########## TIME MACHINE ##########")
        for (n, d) in disks.enumerated() {
            let p = "timemachine :: destination[\(n)]"
            if let name = d.name { lines.append("\(p).Name = \(name)") }
            lines.append("\(p).Kind = Local")
            if let mount = d.mount { lines.append("\(p).MountPoint = \(mount)") }
            lines.append("\(p).ID = \(d.id)")
        }
        lines.append("########## PRINTERS & FAXES ##########")
        return Snapshot(takenAt: Date(), rawOutput: lines.joined(separator: "\n") + "\n")
    }

    /// Changes as "key: before > after", with nothing for a missing side.
    private func changes(_ before: Snapshot, _ after: Snapshot) async throws -> [String] {
        let r = try await DiffEngine().diff(before: before, after: after, kb: .empty)
        return (r.recognized.map(\.diff) + r.unrecognized)
            .map { "\($0.key): \($0.beforeValue) > \($0.afterValue)" }.sorted()
    }

    func testDisksListedInAnotherOrderAreNotAChange() async throws {
        let found = try await changes(snapshot([a, b]), snapshot([b, a]))
        XCTAssertEqual(found, [])
    }

    func testUnpluggingIsNotAChange() async throws {
        let unplugged = Disk(name: b.name, id: b.id)
        let found = try await changes(snapshot([a, b]), snapshot([a, unplugged]))
        XCTAssertEqual(found, [])
    }

    func testAMissingNameIsNotARemoval() async throws {
        let nameless = Disk(name: nil, id: b.id)
        let off = try await changes(snapshot([a, b]), snapshot([a, nameless]))
        XCTAssertEqual(off, [])
        let on = try await changes(snapshot([a, nameless]), snapshot([a, b]))
        XCTAssertEqual(on, [])
    }

    func testADiskLeftOutButStillConfiguredIsNotARemoval() async throws {
        let off = try await changes(snapshot([a, b], configured: [a, b]), snapshot([a], configured: [a, b]))
        XCTAssertEqual(off, [])
        let on = try await changes(snapshot([a], configured: [a, b]), snapshot([a, b], configured: [a, b]))
        XCTAssertEqual(on, [])
    }

    func testRemovingTheFirstDiskReportsThatDisk() async throws {
        let found = try await changes(snapshot([a, b], configured: [a, b]), snapshot([b], configured: [b]))
        XCTAssertEqual(found, ["destination[0].Name: Attic > "])
    }

    func testAddingADiskReportsOnlyThatDisk() async throws {
        let found = try await changes(snapshot([a, b]), snapshot([c, a, b]))
        XCTAssertEqual(found, ["destination[2].Name:  > Cellar"])
    }

    func testReplacingOrRenamingADiskReadsAsAChange() async throws {
        let replaced = try await changes(snapshot([a, b]), snapshot([b, c]))
        XCTAssertEqual(replaced, ["destination[0].Name: Attic > Cellar"])
        let renamed = try await changes(snapshot([a, b]), snapshot([Disk(name: "Bunker", id: b.id), a]))
        XCTAssertEqual(renamed, ["destination[1].Name: Barn > Bunker"])
    }

    func testADiskReplacedByOneWithTheSameNameStillShows() async throws {
        let found = try await changes(snapshot([a, b]), snapshot([a, Disk(name: "Barn", id: "DDDD-4")]))
        XCTAssertEqual(found, ["destination[1].ID: BBBB-2 > DDDD-4"])
    }

    /// 1.1 and earlier wrote both disks as the first when the second was backed up to last.
    func testTwoDisksUnderOneNumberAreSeparated() async throws {
        let good = snapshot([a, b])
        let merged = Snapshot(takenAt: Date(), rawOutput: good.rawOutput
            .replacingOccurrences(of: "timemachine :: destination[1]", with: "timemachine :: destination[0]"))
        let off = try await changes(good, merged)
        XCTAssertEqual(off, [])
        let on = try await changes(merged, good)
        XCTAssertEqual(on, [])
    }

    /// The script's own awk program, given what tmutil prints when the second of two
    /// disks was backed up to last.
    func testCaptureReadsTheLastUsedDisksDivider() throws {
        let script = try String(contentsOf: TestSupport.scriptURL, encoding: .utf8)
        let start = try XCTUnwrap(script.range(of: "tmutil destinationinfo 2>/dev/null | awk '"))
        let end = try XCTUnwrap(script.range(of: "\n    '", range: start.upperBound..<script.endIndex))
        let program = String(script[start.upperBound..<end.lowerBound])
        for lastUsed in 0...1 {
            var text = ""
            for (n, d) in [a, b].enumerated() {
                text += (n == lastUsed ? "> " : "") + String(repeating: "=", count: 50) + "\n"
                text += "Name          : \(d.name!)\nKind          : Local\nID            : \(d.id)\n"
            }
            let input = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try text.write(to: input, atomically: true, encoding: .utf8)
            defer { try? FileManager.default.removeItem(at: input) }
            let output = try TestSupport.run("/usr/bin/awk", [program, input.path]).output
            XCTAssertTrue(output.contains("destination[0].Name = Attic\n"), output)
            XCTAssertTrue(output.contains("destination[1].Name = Barn\n"), output)
        }
    }

    func testTextWithoutDisksIsUntouched() {
        let text = "timemachine :: destination[0].tmutil = No destinations configured.\nX :: y = 1\n"
        let result = TimeMachineDisks.align(before: text, after: text)
        XCTAssertEqual(result.before, text)
        XCTAssertEqual(result.after, text)
    }
}
