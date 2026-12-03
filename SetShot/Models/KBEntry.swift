import Foundation

struct UILocationOverride: Codable {
    /// Read by every version of the app. Required: versions before `beforeMacOS`
    /// existed decode the KB as a single array, so an override without it would make
    /// them reject the whole KB.
    let beforeMacOSMajor: Int
    /// A cutoff finer than a major version, such as "27.3". When present it replaces
    /// `beforeMacOSMajor`, which then serves only older app versions: set it to the
    /// next major ("27.3" → 28), so they show this name throughout that major release,
    /// as they did before the point release renamed the pane.
    let beforeMacOS: String?
    let uiLocation: String

    init(beforeMacOSMajor: Int, beforeMacOS: String? = nil, uiLocation: String) {
        self.beforeMacOSMajor = beforeMacOSMajor
        self.beforeMacOS = beforeMacOS
        self.uiLocation = uiLocation
    }

    enum CodingKeys: String, CodingKey {
        case beforeMacOSMajor = "before_macos_major"
        case beforeMacOS = "before_macos"
        case uiLocation = "ui_location"
    }

    /// The first version this override no longer applies to.
    var cutoff: OperatingSystemVersion {
        guard let beforeMacOS else {
            return OperatingSystemVersion(majorVersion: beforeMacOSMajor, minorVersion: 0, patchVersion: 0)
        }
        let parts = beforeMacOS.split(separator: ".").map { Int($0) ?? 0 }
        return OperatingSystemVersion(majorVersion: parts.first ?? beforeMacOSMajor,
                                      minorVersion: parts.count > 1 ? parts[1] : 0,
                                      patchVersion: parts.count > 2 ? parts[2] : 0)
    }
}

extension OperatingSystemVersion {
    static func < (lhs: OperatingSystemVersion, rhs: OperatingSystemVersion) -> Bool {
        (lhs.majorVersion, lhs.minorVersion, lhs.patchVersion)
            < (rhs.majorVersion, rhs.minorVersion, rhs.patchVersion)
    }
}

struct KBEntry: Codable, Identifiable {
    let id: String
    let domain: String
    let key: String
    let source: String
    let valueType: String
    let description: String?
    let uiLocation: String?
    let uiLocationOverrides: [UILocationOverride]?
    let settingsURL: String?
    let noise: Bool
    let noiseReason: String?
    let minMacOS: String?
    let notes: String?
    let aiGenerated: Bool
    let contributedByIssue: Int?
    let valueMap: [String: String]?
    let keyPrefix: String?
    let iconBundleID: String?
    let implicitDefault: String?
    let requiresHardware: [String]?

    enum CodingKeys: String, CodingKey {
        case id, domain, key, source, noise, notes, description
        case valueType = "value_type"
        case uiLocation = "ui_location"
        case uiLocationOverrides = "ui_location_overrides"
        case settingsURL = "settings_url"
        case noiseReason = "noise_reason"
        case minMacOS = "min_macos"
        case aiGenerated = "ai_generated"
        case contributedByIssue = "contributed_by_issue"
        case valueMap = "value_map"
        case keyPrefix = "key_prefix"
        case iconBundleID = "icon_bundle_id"
        case implicitDefault = "implicit_default"
        case requiresHardware = "requires_hardware"
    }

    /// Where this setting lives on a given macOS, which is not always where it lives
    /// now: Siri's pane was Siri & Spotlight through macOS 15, Apple Intelligence &
    /// Siri in 26, and Siri in 27.
    ///
    /// Each override says which version it stops applying before, and the tightest
    /// one wins — the smallest `beforeMacOSMajor` this Mac still falls under. Taking
    /// whichever came first in the array instead made the answer depend on the order
    /// they happened to be written in, so a Mac on 15 could be told about the 26
    /// pane.
    ///
    /// Point releases rename panes too: Accessibility became Device Control and Data
    /// Access in 27.0 and split into System & App Protection Override and
    /// Accessibility in 27.3, so the comparison uses the full version.
    func effectiveUILocation(macOS: OperatingSystemVersion) -> String? {
        let applicable = (uiLocationOverrides ?? [])
            .filter { macOS < $0.cutoff }
            .min { $0.cutoff < $1.cutoff }
        return applicable?.uiLocation ?? uiLocation
    }
}
