import Foundation

/// Lines up Time Machine's disks before two snapshots are compared.
///
/// A snapshot numbers the disks in the order `tmutil destinationinfo` lists them, and
/// the comparison matches them by that number. With two or more disks, a change in the
/// order looked like every disk changing, and removing the first made the last look
/// removed. Each disk has an ID that stays with it, so the After snapshot's disks are
/// renumbered to match Before by ID.
///
/// Snapshots from 1.1 and earlier can also hold two disks under one number, because the
/// capture missed the divider of the disk backed up to last. Those are separated here
/// (submissions issue 510).
///
/// This works on the snapshot text at comparison time, so it covers snapshots already
/// taken, and the numbered keys in the Journal and knowledge base stay as they were.
enum TimeMachineDisks {

    private struct Disk {
        var fields: [(name: String, value: String)] = []
        var id: String? { self["ID"] }
        subscript(name: String) -> String? { fields.first { $0.name == name }?.value }
    }

    static func align(before: String, after: String) -> (before: String, after: String) {
        var (beforeRest, old) = split(before)
        var (afterRest, new) = split(after)
        guard !old.isEmpty || !new.isEmpty else { return (before, after) }

        let oldIDs = configuredIDs(in: before), newIDs = configuredIDs(in: after)
        fillGaps(in: &new, from: old, configured: newIDs)
        fillGaps(in: &old, from: new, configured: oldIDs)

        // Disks in both snapshots take their Before number. Any others take the lowest
        // number left, so one disk replaced by another reads as a change of disk.
        var numbered: [Int: Disk] = [:]
        var unmatched: [Disk] = []
        for disk in new {
            if let id = disk.id, let n = old.firstIndex(where: { $0.id == id }), numbered[n] == nil {
                numbered[n] = disk
            } else {
                unmatched.append(disk)
            }
        }
        var next = 0
        for disk in unmatched {
            while numbered[next] != nil { next += 1 }
            numbered[next] = disk
        }

        // Both go at the end, so the two sets sit in the same place in each text.
        beforeRest += lines(for: old.enumerated().map { ($0.offset, $0.element) })
        afterRest += lines(for: numbered.sorted { $0.key < $1.key }.map { ($0.key, $0.value) })
        return (beforeRest.joined(separator: "\n") + "\n", afterRest.joined(separator: "\n") + "\n")
    }

    /// Copies in what `tmutil` left out about a disk that is still set up: a missing
    /// field, or the whole disk when Time Machine's own preferences still list it.
    /// An unplugged disk is not a removed one. The mount point does come and go.
    private static func fillGaps(in disks: inout [Disk], from others: [Disk], configured: Set<String>) {
        for other in others {
            guard let id = other.id else { continue }
            let fields = other.fields.filter { $0.name != "MountPoint" }
            if let i = disks.firstIndex(where: { $0.id == id }) {
                disks[i].fields += fields.filter { disks[i][$0.name] == nil }
            } else if configured.contains(id) {
                disks.append(Disk(fields: fields))
            }
        }
    }

    private static let diskLine = try! NSRegularExpression(
        pattern: #"^timemachine :: destination\[(\d+)\]\.(\w+) = (.*)$"#)
    private static let configuredLine = try! NSRegularExpression(
        pattern: #"com\.apple\.TimeMachine\S* :: Destinations\[\d+\]\.DestinationID = (\S+)"#)

    private static func split(_ snapshot: String) -> (rest: [String], disks: [Disk]) {
        var rest: [String] = []
        var disks: [Disk] = []
        var lastNumber: Int?
        for line in snapshot.components(separatedBy: "\n") {
            let ns = line as NSString
            guard line.hasPrefix("timemachine :: destination["),
                  let m = diskLine.firstMatch(in: line, range: NSRange(location: 0, length: ns.length)),
                  let n = Int(ns.substring(with: m.range(at: 1)))
            else { rest.append(line); continue }
            let name = ns.substring(with: m.range(at: 2))
            // Written by 1.0.1 and earlier when no disk was set up: a message, not a disk.
            if name == "tmutil" { rest.append(line); continue }
            // A field seen already belongs to the next disk, whatever its number says.
            if n != lastNumber || disks.last?[name] != nil { disks.append(Disk()) }
            lastNumber = n
            disks[disks.count - 1].fields.append((name, ns.substring(with: m.range(at: 3))))
        }
        return (rest, disks)
    }

    private static func configuredIDs(in snapshot: String) -> Set<String> {
        let ns = snapshot as NSString
        return Set(configuredLine.matches(in: snapshot, range: NSRange(location: 0, length: ns.length))
            .map { ns.substring(with: $0.range(at: 1)) })
    }

    private static func lines(for disks: [(Int, Disk)]) -> [String] {
        disks.flatMap { n, disk in
            disk.fields.sorted { $0.name < $1.name }
                .map { "timemachine :: destination[\(n)].\($0.name) = \($0.value)" }
        }
    }
}
