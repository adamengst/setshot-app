import XCTest
@testable import SetShot

final class KnowledgeBaseTests: XCTestCase {

    private func makeEntry(
        id: String = "test",
        domain: String,
        key: String = "",
        keyPrefix: String? = nil,
        noise: Bool = false
    ) -> KBEntry {
        KBEntry(
            id: id, domain: domain, key: key, source: "defaults",
            valueType: "string", description: "Test entry",
            uiLocation: nil, uiLocationOverrides: nil, settingsURL: nil,
            noise: noise, noiseReason: noise ? "test" : nil,
            minMacOS: "13.0", notes: nil, aiGenerated: false,
            contributedByIssue: nil, valueMap: nil, keyPrefix: keyPrefix, iconBundleID: nil, implicitDefault: nil, requiresHardware: nil
        )
    }

    func testExactKeyMatch() {
        let kb = KnowledgeBase(entries: [makeEntry(domain: "com.apple.dock", key: "show-recents")], version: 1, updatedAt: nil)
        XCTAssertNotNil(kb.entry(forDomain: "com.apple.dock", key: "show-recents"))
    }

    func testExactKeyNoMatchOnWrongKey() {
        let kb = KnowledgeBase(entries: [makeEntry(domain: "com.apple.dock", key: "show-recents")], version: 1, updatedAt: nil)
        XCTAssertNil(kb.entry(forDomain: "com.apple.dock", key: "other-key"))
    }

    func testExactKeyNoMatchOnWrongDomain() {
        let kb = KnowledgeBase(entries: [makeEntry(domain: "com.apple.dock", key: "show-recents")], version: 1, updatedAt: nil)
        XCTAssertNil(kb.entry(forDomain: "com.apple.finder", key: "show-recents"))
    }

    func testKeyPrefixMatch() {
        let entry = makeEntry(domain: "com.apple.FolderActionsDispatcher", keyPrefix: "folderActions.$objects[", noise: true)
        let kb = KnowledgeBase(entries: [entry], version: 1, updatedAt: nil)
        XCTAssertNotNil(kb.entry(forDomain: "com.apple.FolderActionsDispatcher", key: "folderActions.$objects[7]"))
        XCTAssertNotNil(kb.entry(forDomain: "com.apple.FolderActionsDispatcher", key: "folderActions.$objects[100]"))
    }

    // MARK: - Match precedence
    //
    // key_prefix "" is how the KB says "this whole domain is noise", so it overlaps
    // every described setting in that domain. Resolution must not depend on which
    // entry happens to appear first in settings-kb.json.

    func testExactKeyBeatsEarlierDomainWideRule() {
        let domainRule = makeEntry(id: "domain-noise", domain: "com.apple.dock", keyPrefix: "", noise: true)
        let setting = makeEntry(id: "dock.autohide", domain: "com.apple.dock", key: "autohide")
        let kb = KnowledgeBase(entries: [domainRule, setting], version: 1, updatedAt: nil)
        XCTAssertEqual(kb.entry(forDomain: "com.apple.dock", key: "autohide")?.id, "dock.autohide")
    }

    func testDomainWideRuleStillCoversUnlistedKeys() {
        let domainRule = makeEntry(id: "domain-noise", domain: "com.apple.dock", keyPrefix: "", noise: true)
        let setting = makeEntry(id: "dock.autohide", domain: "com.apple.dock", key: "autohide")
        let kb = KnowledgeBase(entries: [domainRule, setting], version: 1, updatedAt: nil)
        XCTAssertEqual(kb.entry(forDomain: "com.apple.dock", key: "some-other-key")?.id, "domain-noise")
    }

    func testLongestPrefixWins() {
        let broad = makeEntry(id: "broad", domain: "com.apple.finder", keyPrefix: "View", noise: true)
        let narrow = makeEntry(id: "narrow", domain: "com.apple.finder", keyPrefix: "ViewSettings.")
        let kb = KnowledgeBase(entries: [broad, narrow], version: 1, updatedAt: nil)
        XCTAssertEqual(kb.entry(forDomain: "com.apple.finder", key: "ViewSettings.icon")?.id, "narrow")
        XCTAssertEqual(kb.entry(forDomain: "com.apple.finder", key: "ViewOptions")?.id, "broad")
    }

    func testKeyPrefixNoMatchOnWrongPrefix() {
        let entry = makeEntry(domain: "com.apple.FolderActionsDispatcher", keyPrefix: "folderActions.$objects[", noise: true)
        let kb = KnowledgeBase(entries: [entry], version: 1, updatedAt: nil)
        XCTAssertNil(kb.entry(forDomain: "com.apple.FolderActionsDispatcher", key: "folderActions.$version"))
    }

    func testEmptyKeyPrefixMatchesAllKeysInDomain() {
        let entry = makeEntry(domain: "com.apple.audio.DeviceSettings", keyPrefix: "", noise: true)
        let kb = KnowledgeBase(entries: [entry], version: 1, updatedAt: nil)
        XCTAssertNotNil(kb.entry(forDomain: "com.apple.audio.DeviceSettings", key: "14-14-7D-E4-A5-D9:output.controls[1].value"))
        XCTAssertNotNil(kb.entry(forDomain: "com.apple.audio.DeviceSettings", key: "BuiltInMicrophoneDevice.controls[0].value"))
        XCTAssertNil(kb.entry(forDomain: "com.apple.dock", key: "anything"))
    }

    func testNoiseEntryClassifiedAsNoise() {
        let entry = makeEntry(domain: "com.apple.dock", key: "someTransientKey", noise: true)
        let kb = KnowledgeBase(entries: [entry], version: 1, updatedAt: nil)
        XCTAssertTrue(kb.entry(forDomain: "com.apple.dock", key: "someTransientKey")?.noise == true)
    }

    // MARK: - Locations that changed with the macOS version

    /// Siri's pane was Siri & Spotlight through macOS 15, Apple Intelligence & Siri
    /// in 26, and Siri in 27. Three names means two overrides, and the answer must
    /// not depend on which order they were written in.
    private func siriEntry(overrides: [UILocationOverride]) -> KBEntry {
        KBEntry(id: "t", domain: "d", key: "k", source: "s", valueType: "string",
                description: "Test", uiLocation: "System Settings → Siri → Ask Siri",
                uiLocationOverrides: overrides, settingsURL: nil, noise: false,
                noiseReason: nil, minMacOS: nil, notes: nil, aiGenerated: false,
                contributedByIssue: nil, valueMap: nil, keyPrefix: nil,
                iconBundleID: nil, implicitDefault: nil, requiresHardware: nil)
    }

    func testTheTightestOverrideWinsWhicheverOrderTheyAreIn() {
        let ascending = [
            UILocationOverride(beforeMacOSMajor: 26,
                                       uiLocation: "System Settings → Siri & Spotlight → Ask Siri"),
            UILocationOverride(beforeMacOSMajor: 27,
                                       uiLocation: "System Settings → Apple Intelligence & Siri → Ask Siri"),
        ]
        for overrides in [ascending, ascending.reversed()] {
            let e = siriEntry(overrides: Array(overrides))
            XCTAssertEqual(e.effectiveUILocation(macOS: v(15)),
                           "System Settings → Siri & Spotlight → Ask Siri")
            XCTAssertEqual(e.effectiveUILocation(macOS: v(26)),
                           "System Settings → Apple Intelligence & Siri → Ask Siri")
            XCTAssertEqual(e.effectiveUILocation(macOS: v(27)),
                           "System Settings → Siri → Ask Siri")
        }
    }

    private func v(_ major: Int, _ minor: Int = 0) -> OperatingSystemVersion {
        OperatingSystemVersion(majorVersion: major, minorVersion: minor, patchVersion: 0)
    }

    /// Accessibility became Device Control and Data Access in macOS 27.0 and split
    /// into System & App Protection Override and Accessibility in 27.3: a rename at a
    /// point release, which a major-version cutoff cannot express.
    func testAPointReleaseCutoffSeparatesNamesWithinOneMajorVersion() throws {
        let json = """
        [{"before_macos_major": 27, "ui_location": "Accessibility"},
         {"before_macos_major": 28, "before_macos": "27.3", "ui_location": "Device Control and Data Access"}]
        """
        let overrides = try JSONDecoder().decode([UILocationOverride].self, from: Data(json.utf8))
        let e = siriEntry(overrides: overrides)
        XCTAssertEqual(e.effectiveUILocation(macOS: v(26, 4)), "Accessibility")
        XCTAssertEqual(e.effectiveUILocation(macOS: v(27, 0)), "Device Control and Data Access")
        XCTAssertEqual(e.effectiveUILocation(macOS: v(27, 2)), "Device Control and Data Access")
        XCTAssertEqual(e.effectiveUILocation(macOS: v(27, 3)), "System Settings → Siri → Ask Siri")
        XCTAssertEqual(e.effectiveUILocation(macOS: v(28, 0)), "System Settings → Siri → Ask Siri")
    }

    /// Versions of the app from before `before_macos` decode the KB as one array and
    /// require `before_macos_major` on every override; every override must keep it.
    func testEveryBundledOverrideKeepsTheMajorVersionOlderAppsRequire() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "BundledKB", withExtension: nil))
            .appendingPathComponent("settings-kb.json")
        let raw = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [[String: Any]])
        for entry in raw {
            for o in (entry["ui_location_overrides"] as? [[String: Any]]) ?? [] {
                XCTAssertNotNil(o["before_macos_major"] as? Int, "\(entry["id"] ?? "?")")
            }
        }
    }

    /// macOS 27.3 can limit an app to controlling chosen apps. Each is a row of its own,
    /// and must not be taken for the all-apps grant, whose service name it begins with.
    func testAPerAppControlGrantNamesBothApps() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "BundledKB", withExtension: nil))
            .appendingPathComponent("settings-kb.json")
        let kb = KnowledgeBase(entries: try JSONDecoder().decode([KBEntry].self, from: Data(contentsOf: url)),
                               version: 0, updatedAt: nil)
        let key = "kTCCServiceAccessibilityPerTarget/com.apple.Automator/com.apple.Preview"
        let entry = try XCTUnwrap(kb.entry(forDomain: "TCC-system", key: key))
        XCTAssertEqual(rowDescription(entry: entry, key: key), "Permission for Automator to control Preview")
        XCTAssertEqual(entry.valueMap?["7"], "Ask First")
    }

    func testNoOverridesLeavesTheLocationAlone() {
        XCTAssertEqual(siriEntry(overrides: []).effectiveUILocation(macOS: v(15)),
                       "System Settings → Siri → Ask Siri")
    }
}
