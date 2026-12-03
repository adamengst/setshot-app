import XCTest
@testable import SetShot

final class IgnoredChangesTests: XCTestCase {

    private func row(domain: String, key: String) -> (entry: KBEntry, diff: DiffLine) {
        let entry = KBEntry(
            id: "\(domain).\(key)", domain: domain, key: key, source: "defaults",
            valueType: "string", description: "Test entry",
            uiLocation: nil, uiLocationOverrides: nil, settingsURL: nil,
            noise: false, noiseReason: nil,
            minMacOS: "13.0", notes: nil, aiGenerated: false,
            contributedByIssue: nil, valueMap: nil, keyPrefix: nil, iconBundleID: nil,
            implicitDefault: nil, requiresHardware: nil
        )
        let diff = DiffLine(domain: domain, key: key, source: "defaults",
                            beforeValue: "MacBook Pro Speakers", afterValue: "AirPods Pro",
                            macOSVersion: "26.0", rawLine: "")
        return (entry, diff)
    }

    private func result(_ rows: [(entry: KBEntry, diff: DiffLine)]) -> DiffResult {
        DiffResult(recognized: rows, unrecognized: [], noise: [],
                   unrecognizedOverflow: 0, limitedAccessWarning: nil)
    }

    func testSoundDevicesGroupDropsOutputAndInput() {
        let filtered = result([
            row(domain: "sound", key: "outputDevice"),
            row(domain: "sound", key: "inputDevice"),
            row(domain: "com.apple.FaceTime", key: "PreferredAudioInputDeviceUID"),
            row(domain: "com.apple.dock", key: "autohide"),
        ]).filteringIgnored(IgnoredChanges(groups: [.soundDevices]))

        XCTAssertEqual(filtered.recognized.map(\.diff.key), ["autohide"])
    }

    func testScreenshotGroupDropsModeAndStyleButNotSaveLocation() {
        let filtered = result([
            row(domain: "com.apple.screencapture", key: "video"),
            row(domain: "com.apple.screencapture", key: "style"),
            row(domain: "com.apple.screencapture", key: "location"),
        ]).filteringIgnored(IgnoredChanges(groups: [.screenshotMode]))

        XCTAssertEqual(filtered.recognized.map(\.diff.key), ["location"])
    }

    func testNoGroupsLeavesResultAlone() {
        let filtered = result([row(domain: "sound", key: "outputDevice")])
            .filteringIgnored(IgnoredChanges(groups: []))
        XCTAssertEqual(filtered.recognized.count, 1)
    }

    func testCurrentReadsOnlyGroupsSwitchedOn() throws {
        let suite = "IgnoredChangesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertTrue(IgnoredChanges.current(defaults).isEmpty)
        defaults.set(true, forKey: IgnoredChangeGroup.soundDevices.defaultsKey)
        XCTAssertTrue(IgnoredChanges.current(defaults).covers(domain: "sound", key: "inputDevice"))
    }

    /// A group names its settings by domain and key, so a key renamed in the KB would
    /// leave the switch hiding nothing without any other sign.
    func testEveryIgnoredSettingIsARecognizedKBEntry() throws {
        let kb = KnowledgeBase(entries: try TestSupport.requireKnowledgeBase(), version: 1, updatedAt: nil)
        for group in IgnoredChangeGroup.allCases {
            for setting in group.settings {
                let entry = kb.entry(forDomain: setting.domain, key: setting.key)
                XCTAssertEqual(entry?.key, setting.key, "\(group): \(setting.domain) \(setting.key) has no exact KB entry")
                XCTAssertEqual(entry?.noise, false, "\(group): \(setting.domain) \(setting.key) is noise already")
            }
            for p in group.settingPrefixes {
                let entry = kb.entries.first { $0.domain == p.domain && $0.keyPrefix == p.prefix }
                XCTAssertNotNil(entry, "\(group): no KB entry with key_prefix \(p.domain) \(p.prefix)")
                XCTAssertEqual(entry?.noise, false, "\(group): \(p.domain) \(p.prefix) is noise already")
            }
        }
    }

    func testDNSGroupHidesTheLiveListButNotManualServers() {
        let filtered = result([
            row(domain: "dns", key: "nameserver[0]"),
            row(domain: "dns", key: "nameserver[1]"),
            row(domain: "dns", key: "searchdomain[0]"),
            row(domain: "dns", key: "domain"),
            row(domain: "dns-manual", key: "servers.Wi-Fi"),
        ]).filteringIgnored(IgnoredChanges(groups: [.dnsFromNetwork]))

        XCTAssertEqual(filtered.recognized.map(\.diff.key), ["servers.Wi-Fi"])
    }

    func testWallpaperGroupHidesThePictureButNotScreenSaverOrScope() {
        let filtered = result([
            row(domain: "wallpaper", key: "AllSpacesAndDisplays.Desktop.Content.Choices[0].Files[0].relative"),
            row(domain: "wallpaper", key: "SystemDefault.Desktop.Content.Choices[0].Configuration.placement"),
            row(domain: "wallpaper", key: "AllSpacesAndDisplays.Linked.Content.Choices[0].Configuration.assetID"),
            row(domain: "wallpaper", key: "Spaces..Displays.37D8832A.Desktop.Content.Choices[0].Files[0].relative"),
            row(domain: "wallpaper", key: "Spaces.0F1E2D3C-4B5A-6978-8796-A5B4C3D2E1F0.Displays.37D8832A.Linked.Content.Choices[0].Configuration.assetID"),
            row(domain: "wallpaper", key: "SystemDefault.Idle.Content.Choices[0].Configuration.module.relative"),
            row(domain: "wallpaper", key: "AllSpacesAndDisplays.Type"),
            row(domain: "wallpaper", key: "AllSpacesAndDisplays.Linked.Content.EncodedOptionValues.values.aerialShuffleFrequency"),
        ]).filteringIgnored(IgnoredChanges(groups: [.wallpaper]))

        XCTAssertEqual(filtered.recognized.map(\.diff.key), [
            "SystemDefault.Idle.Content.Choices[0].Configuration.module.relative",
            "AllSpacesAndDisplays.Type",
            "AllSpacesAndDisplays.Linked.Content.EncodedOptionValues.values.aerialShuffleFrequency",
        ])
    }

    /// The pattern is checked against real key shapes, which must each still resolve to
    /// a recognized KB entry, or the switch would hide rows that never appear.
    func testWallpaperPatternKeysAreRecognizedKBEntries() throws {
        let kb = KnowledgeBase(entries: try TestSupport.requireKnowledgeBase(), version: 1, updatedAt: nil)
        let ignored = IgnoredChanges(groups: [.wallpaper])
        for key in [
            "AllSpacesAndDisplays.Desktop.Content.Choices[0].Files[0].relative",
            "SystemDefault.Linked.Content.Choices[0].Configuration.assetID",
            "Spaces..Displays.37D8832A.Desktop.Content.Choices[0].Configuration.placement",
        ] {
            XCTAssertTrue(ignored.covers(domain: "wallpaper", key: key), key)
            let entry = kb.entry(forDomain: "wallpaper", key: key)
            XCTAssertNotNil(entry, key)
            XCTAssertEqual(entry?.noise, false, key)
        }
    }

    // MARK: - Individual settings

    private func prefixEntry(domain: String, prefix: String) -> KBEntry {
        KBEntry(
            id: "\(domain).\(prefix)", domain: domain, key: "", source: "defaults",
            valueType: "string", description: "Test prefix entry",
            uiLocation: nil, uiLocationOverrides: nil, settingsURL: nil,
            noise: false, noiseReason: nil,
            minMacOS: "13.0", notes: nil, aiGenerated: false,
            contributedByIssue: nil, valueMap: nil, keyPrefix: prefix, iconBundleID: nil,
            implicitDefault: nil, requiresHardware: nil
        )
    }

    func testIndividualSettingHidesOnlyItsKey() {
        let setting = IgnoredSetting(entry: row(domain: "com.apple.dock", key: "autohide").entry,
                                     domain: "com.apple.dock", key: "autohide",
                                     title: "Automatically hide the Dock.", location: "Desktop & Dock")
        XCTAssertFalse(setting.isPrefix)
        XCTAssertEqual(setting.title, "Automatically hide the Dock")

        let filtered = result([
            row(domain: "com.apple.dock", key: "autohide"),
            row(domain: "com.apple.dock", key: "tilesize"),
        ]).filteringIgnored(IgnoredChanges(groups: [], individual: [setting]))
        XCTAssertEqual(filtered.recognized.map(\.diff.key), ["tilesize"])
    }

    /// Ignoring Camera access for one app must not hide it for every app, though one
    /// prefix entry describes them all.
    func testTemplatePrefixEntryIgnoresTheRowsOwnKey() {
        let entry = prefixEntry(domain: "TCC-user", prefix: "kTCCServiceCamera/")
        let setting = IgnoredSetting(entry: entry, domain: "TCC-user",
                                     key: "kTCCServiceCamera/us.zoom.xos",
                                     title: "Camera access for zoom.us", location: nil)
        XCTAssertFalse(setting.isPrefix)
        XCTAssertTrue(setting.covers(domain: "TCC-user", key: "kTCCServiceCamera/us.zoom.xos"))
        XCTAssertFalse(setting.covers(domain: "TCC-user", key: "kTCCServiceCamera/com.apple.Safari"))
    }

    /// A numbered list is renumbered as items come and go, so ignoring one row has to
    /// ignore the list.
    func testNumberedListIgnoresItsPrefix() {
        let entry = prefixEntry(domain: "dns", prefix: "nameserver[")
        let setting = IgnoredSetting(entry: entry, domain: "dns", key: "nameserver[1]",
                                     title: "The secondary DNS server", location: nil)
        XCTAssertTrue(setting.isPrefix)
        XCTAssertTrue(setting.covers(domain: "dns", key: "nameserver[3]"))
        XCTAssertFalse(setting.covers(domain: "dns", key: "searchdomain[0]"))
        XCTAssertFalse(setting.covers(domain: "dns-manual", key: "nameserver[0]"))
    }

    func testAddAndRemoveRoundTripThroughCurrent() throws {
        let suite = "IgnoredChangesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let setting = IgnoredSetting(entry: nil, domain: "com.apple.dock", key: "autohide",
                                     title: "Automatically hide the Dock", location: nil)
        IgnoredSettings.add(setting, defaults)
        IgnoredSettings.add(setting, defaults)
        XCTAssertEqual(IgnoredSettings.load(defaults).count, 1)
        XCTAssertTrue(IgnoredChanges.current(defaults).covers(domain: "com.apple.dock", key: "autohide"))

        IgnoredSettings.remove(id: setting.id, defaults)
        XCTAssertTrue(IgnoredSettings.load(defaults).isEmpty)
        XCTAssertNil(defaults.object(forKey: IgnoredSettings.defaultsKey))
        XCTAssertTrue(IgnoredChanges.current(defaults).isEmpty)
    }
}
