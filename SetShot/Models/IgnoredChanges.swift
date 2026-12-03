import Foundation

/// A group of recognized settings the user can choose not to see, each one switch in
/// Settings → Ignored Changes.
///
/// A group names its settings by domain and key rather than by KB entry, because
/// journal entries record only the domain and key. That lets one test hide a fresh
/// comparison's rows and the journal entries recorded before the switch was turned on.
///
/// To add a group, add a case and give it a title, an explanation and its settings.
enum IgnoredChangeGroup: String, CaseIterable, Identifiable {
    case soundDevices
    case screenshotMode
    case dnsFromNetwork
    case wallpaper

    var id: String { rawValue }

    var title: String {
        switch self {
        case .soundDevices: return "Ignore changes to sound input and output devices"
        case .screenshotMode: return "Ignore screenshot settings changes"
        case .dnsFromNetwork: return "Ignore DNS changes from switching networks"
        case .wallpaper: return "Ignore wallpaper changes"
        }
    }

    var explanation: String {
        switch self {
        case .soundDevices:
            return "macOS switches the microphone and speakers, including FaceTime's "
                + "microphone, whenever AirPods or other headphones connect or disconnect, "
                + "so these changes can appear repeatedly."
        case .screenshotMode:
            return "The Screenshot tool remembers whether you last took a screenshot or a "
                + "screen recording, and whether you captured the whole screen, a window, or a "
                + "selection, so using it can change these settings frequently."
        case .dnsFromNetwork:
            return "Each network you join assigns its own DNS servers and search domains, "
                + "so moving between networks changes them. DNS servers set manually for a "
                + "connection are still reported."
        case .wallpaper:
            return "Changing the wallpaper, or how it fills the screen, can appear "
                + "repeatedly if you change it often. The screen saver and the wallpaper's "
                + "other options are still reported."
        }
    }

    /// The settings this group hides, as domain and key.
    var settings: [(domain: String, key: String)] {
        switch self {
        case .soundDevices:
            return [
                // The devices in use, read from coreaudiod by the snapshot script.
                ("sound", "outputDevice"),
                ("sound", "inputDevice"),
                // The preferred devices macOS keeps on disk, which move with them.
                ("com.apple.audio.SystemSettings", "preferred devices.output[0].uid"),
                ("com.apple.audio.SystemSettings", "preferred devices.input[0].uid"),
                ("com.apple.audio.SystemSettings", "preferred devices.system output[0].uid"),
                // FaceTime follows the same switch to and from AirPods.
                ("com.apple.FaceTime", "PreferredAudioInputDeviceUID"),
            ]
        case .screenshotMode:
            return [
                // Screenshot or screen recording, and whole screen, window or selection.
                // Where captures are saved and the other Options stay reported: those
                // are choices made once, not a side effect of taking a screenshot.
                ("com.apple.screencapture", "video"),
                ("com.apple.screencapture", "style"),
            ]
        case .dnsFromNetwork:
            return [
                ("dns", "domain"),
            ]
        case .wallpaper:
            return []
        }
    }

    /// Settings this group hides by key prefix, for those recorded as numbered lists.
    var settingPrefixes: [(domain: String, prefix: String)] {
        switch self {
        case .dnsFromNetwork:
            // The resolvers in use, whatever supplied them. Manually set servers are
            // captured separately as dns-manual and are not covered.
            return [
                ("dns", "nameserver["),
                ("dns", "searchdomain["),
            ]
        default:
            return []
        }
    }

    /// Settings this group hides by regular expression on the key, for keys with an
    /// identifier in the middle that a prefix cannot skip.
    var settingPatterns: [(domain: String, pattern: String)] {
        switch self {
        case .wallpaper:
            // The picture and its placement, for every display, for new displays, and
            // per display and Space (whose Space identifier is empty for the
            // across-Spaces choice). Desktop is a wallpaper on its own; Linked is a
            // wallpaper also shown as the screen saver. Idle (the screen saver), Type,
            // and options outside Choices, such as aerial shuffle frequency, stay reported.
            return [
                ("wallpaper", #"^(AllSpacesAndDisplays|SystemDefault|Spaces\.[^.]*\.Displays\.[^.]+)\.(Desktop|Linked)\.Content\.Choices"#),
            ]
        default:
            return []
        }
    }

    var defaultsKey: String { "IgnoreChanges.\(rawValue)" }
}

/// One setting the user chose to ignore from the context menu of a comparison or Journal
/// row, listed in Settings → Ignored Changes until they stop ignoring it.
///
/// Like a group, it names the setting by domain and key, so it hides journal entries
/// recorded before it was added. It also keeps the description and location shown when
/// it was added, so the list stays readable if a later knowledge base rewords or drops
/// the entry.
struct IgnoredSetting: Codable, Hashable, Identifiable {
    let domain: String
    /// The key, or for a numbered list every key starting with it.
    let key: String
    let isPrefix: Bool
    let title: String
    let location: String?
    let ignoredAt: Date

    var id: String { "\(domain)|\(isPrefix ? "prefix" : "key")|\(key)" }

    func covers(domain: String, key: String) -> Bool {
        guard domain == self.domain else { return false }
        return isPrefix ? key.hasPrefix(self.key) : key == self.key
    }

    /// The setting a row stands for. Usually that is the row's own key. Prefix entries
    /// are mostly templates such as "Camera access for {subject}", where the key names
    /// the app, and ignoring the entry would hide that permission for every app. A
    /// numbered list is the exception: its rows are renumbered whenever an item is added
    /// or removed, so only its prefix keeps matching.
    init(entry: KBEntry?, domain: String, key: String, title: String, location: String?,
         ignoredAt: Date = Date()) {
        if let entry, entry.key != key, let prefix = entry.keyPrefix, prefix.hasSuffix("["),
           key.hasPrefix(prefix) {
            self.key = prefix
            isPrefix = true
        } else {
            self.key = key
            isPrefix = false
        }
        self.domain = domain
        self.title = title.hasSuffix(".") ? String(title.dropLast()) : title
        self.location = location
        self.ignoredAt = ignoredAt
    }
}

/// The user's list of individually ignored settings, kept in UserDefaults as JSON. Views
/// that show filtered rows watch the same key with @AppStorage, so adding or removing a
/// setting redraws them.
enum IgnoredSettings {
    static let defaultsKey = "IgnoredSettings"

    static func load(_ defaults: UserDefaults = .standard) -> [IgnoredSetting] {
        decode(defaults.data(forKey: defaultsKey))
    }

    static func decode(_ data: Data?) -> [IgnoredSetting] {
        guard let data, !data.isEmpty else { return [] }
        return (try? JSONDecoder().decode([IgnoredSetting].self, from: data)) ?? []
    }

    static func add(_ setting: IgnoredSetting, _ defaults: UserDefaults = .standard) {
        var list = load(defaults).filter { $0.id != setting.id }
        list.append(setting)
        save(list, defaults)
    }

    static func remove(id: String, _ defaults: UserDefaults = .standard) {
        save(load(defaults).filter { $0.id != id }, defaults)
    }

    private static func save(_ list: [IgnoredSetting], _ defaults: UserDefaults) {
        if list.isEmpty {
            defaults.removeObject(forKey: defaultsKey)
        } else if let data = try? JSONEncoder().encode(list) {
            defaults.set(data, forKey: defaultsKey)
        }
    }
}

/// The groups the user has turned on and the settings they have ignored one by one,
/// read from UserDefaults. Scheduled snapshots run in a separate process, so this is
/// read at the point of use rather than passed in.
struct IgnoredChanges {
    private let settings: Set<String>
    private let prefixes: [(domain: String, prefix: String)]
    private let patterns: [(domain: String, pattern: String)]

    init(groups: [IgnoredChangeGroup], individual: [IgnoredSetting] = []) {
        settings = Set(groups.flatMap { $0.settings.map { "\($0.domain)|\($0.key)" } }
            + individual.filter { !$0.isPrefix }.map { "\($0.domain)|\($0.key)" })
        prefixes = groups.flatMap(\.settingPrefixes)
            + individual.filter(\.isPrefix).map { (domain: $0.domain, prefix: $0.key) }
        patterns = groups.flatMap(\.settingPatterns)
    }

    static func current(_ defaults: UserDefaults = .standard) -> IgnoredChanges {
        IgnoredChanges(groups: IgnoredChangeGroup.allCases.filter { defaults.bool(forKey: $0.defaultsKey) },
                       individual: IgnoredSettings.load(defaults))
    }

    var isEmpty: Bool { settings.isEmpty && prefixes.isEmpty && patterns.isEmpty }

    func covers(domain: String, key: String) -> Bool {
        settings.contains("\(domain)|\(key)")
            || prefixes.contains { $0.domain == domain && key.hasPrefix($0.prefix) }
            || patterns.contains { $0.domain == domain && key.range(of: $0.pattern, options: .regularExpression) != nil }
    }
}
