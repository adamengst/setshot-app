import AppKit
import MusicKit
import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var updaterState: UpdaterState
    @AppStorage("SUEnableAutomaticChecks") private var autoCheckForUpdates = true
    @AppStorage("OldestFirst") private var oldestFirst = false
    @AppStorage("CompareAfterSnapshot") private var compareAfterSnapshot = true
    @AppStorage("AutoDeleteEmptyScheduledSnapshots") private var autoDeleteEmpty = true
    @State private var isEnabled = SchedulerManager.isInstalled && !Translocation.isActive
    @State private var fdaGranted: Bool? = nil
    @State private var musicStatus: MusicAuthorization.Status? = nil
    @State private var scheduleUnit: ScheduleUnit = Self.loadedUnit()
    @State private var intervalCount: Int = Self.loadedIntervalCount()
    @State private var scheduleTime: Date = Self.loadedTime()
    @State private var scheduleWeekday: Int = Self.loadedWeekday()
    @State private var scheduleDay: Int = Self.loadedDay()
    @State private var errorMessage: String?
    /// Set while a failed change puts the switch back, so that onChange doesn't treat
    /// the put-back as the user's choice. It did, and turning the schedule off
    /// succeeded and cleared the error before anyone could read it.
    @State private var isRevertingSwitch = false

    private enum ScheduleUnit: String {
        case minutes, hours, day, week, month
        var isInterval: Bool { self == .minutes || self == .hours }
    }

    private static let intFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .none
        f.minimum = 1
        f.allowsFloats = false
        return f
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                schedulerSection
                dataSourcesSection
                ignoredChangesSection
                comparisonsSection
                displayOrderSection
                updatesSection
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(40)
        }
        .frame(maxWidth: .infinity)
        .task { await loadPermissionState() }
    }

    // MARK: - Sections

    private var ignoredChangesSection: some View {
        SettingsSection("Ignored Changes") {
            Text("Some settings change so often that their notifications get annoying. Ignored changes are left out of comparisons, the Journal, and notifications. Journal entries already recorded for them are hidden and reappear if you stop ignoring them.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(IgnoredChangeGroup.allCases) { group in
                IgnoredChangeToggle(group: group)
            }
            IgnoredSettingsList()
                .padding(.top, 6)
        }
    }

    private var comparisonsSection: some View {
        SettingsSection("Comparisons") {
            Toggle("Automatically compare each new snapshot with the preceding one", isOn: $compareAfterSnapshot)
            Text("Take Snapshot then opens the comparison as soon as the snapshot is saved. The first snapshot is compared with the baseline for your version of macOS.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var displayOrderSection: some View {
        SettingsSection("Display Order") {
            Toggle("Show oldest first", isOn: $oldestFirst)
            Text("Applies to both the Snapshots list and the Journal.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var updatesSection: some View {
        SettingsSection("Software Updates") {
            Toggle("Check for updates automatically", isOn: $autoCheckForUpdates)
                .onChange(of: autoCheckForUpdates) { newValue in
                    updaterState.controller.updater.automaticallyChecksForUpdates = newValue
                }
            Text("SetShot checks for new versions each time it launches. To check manually, choose SetShot \u{2192} Check for Updates.")
                .font(.caption)
                .foregroundStyle(.secondary)    
        }
    }

    private var dataSourcesSection: some View {
        SettingsSection("Optional Data Sources") {
            Text("SetShot can read two additional data sources when you have granted the necessary permissions. Neither is required, and both can be revoked at any time.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 8) {
                statusHeading("Music & Media Settings", enabled: musicStatus.map { $0 == .authorized })
                Text(musicDescription)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                // macOS only prompts once. After that, MusicAuthorization.request()
                // returns the existing answer without showing anything, so the only way
                // back is System Settings.
                if musicStatus == .notDetermined {
                    Button("Request Media & Apple Music Access") {
                        requestMusicAccess()
                    }
                } else if musicStatus != nil {
                    Button("Open Media & Apple Music Settings") {
                        NSWorkspace.shared.open(Self.mediaSettingsURL)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                statusHeading("App Privacy Permissions", enabled: fdaGranted)
                Text(fdaDescription)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Full Disk Access Settings") {
                    NSWorkspace.shared.open(Self.fullDiskAccessSettingsURL)
                }
            }
        }
    }

    /// A heading led by a green check or red X. The "(Enabled)"/"(Disabled)" text stays so
    /// the state does not rest on color alone. Nothing is shown until the state is known.
    @ViewBuilder
    private func statusHeading(_ title: String, enabled: Bool?) -> some View {
        HStack(spacing: 6) {
            if let enabled {
                Image(systemName: enabled ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(enabled ? Color.green : Color.red)
                    .accessibilityHidden(true)
            }
            Text("\(title)\(enabled.map { $0 ? " (Enabled)" : " (Disabled)" } ?? "")")
                .font(.system(size: 14))
                .fontWeight(.medium)
        }
    }

    /// Full Disk Access cannot be requested programmatically — macOS only lets it be
    /// granted by hand — so the most SetShot can do is open the pane. This is the form
    /// System Settings' own intents extension uses on macOS 27. On 27.3 (26C5047e) the
    /// Full Disk Access pane was rebuilt and no longer answers to Privacy_AllFiles,
    /// in this form or the older com.apple.preference.security one: both stop at
    /// Privacy & Security, scrolled to the Full Disk Access row. No other anchor
    /// exists for it. Try again on later releases.
    static let fullDiskAccessSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles")!

    /// macOS 27 moved the per-user privacy database, which holds the camera,
    /// microphone, contacts and Automation grants, where Full Disk Access does not
    /// reach. Only the system-wide grants can be read from then on.
    static var perUserPermissionsReadable: Bool {
        !ProcessInfo.processInfo.isOperatingSystemAtLeast(
            OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0))
    }

    /// macOS 27.3 added two confirmation dialogs to turning on Full Disk Access. The
    /// first offers to grant chosen folders instead and hides the grant behind
    /// Bypass System Protections; the second lists what the app will be able to do,
    /// and Turn On Full Disk Access stays unavailable until each item's OK button has
    /// been clicked, which changes it to Undo.
    static var fullDiskAccessNeedsConfirmation: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(
            OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 0))
    }

    /// What Full Disk Access opens besides the privacy database: the Background Task
    /// Management store, the Focus database, and the preference files macOS protects
    /// (see _flatten_plist_list in setshot.sh). Time Machine is read without it.
    static let fullDiskAccessCaptures =
        "login items, Focus, and the settings for Messages, Mail, Contacts, and Home"

    private var fdaDescription: AttributedString {
        let readable = Self.perUserPermissionsReadable
        let captures = Self.fullDiskAccessCaptures
        let what = readable
            ? "which apps have been granted access to the microphone, camera, contacts, and similar resources"
            : "which apps have Full Disk Access, can control your Mac, or can record the screen"
        let note = readable
            ? ""
            : " (macOS 27 doesn\u{2019}t let any app see which apps can use the camera, microphone, contacts, and similar resources.)"
        if fdaGranted == true {
            var str = AttributedString("SetShot is capturing \(captures), and detecting \(what).\(note) To turn this off, remove SetShot from the list in ")
            var link = AttributedString("System Settings \u{2192} Privacy & Security \u{2192} Full Disk Access.")
            link.link = Self.fullDiskAccessSettingsURL
            str += link
            return str
        }
        var str = AttributedString("For SetShot to capture \(captures), and to detect \(what), it needs Full Disk Access, which must be turned on manually.\(note) You can do so in ")
        var link = AttributedString("System Settings \u{2192} Privacy & Security \u{2192} Full Disk Access.")
        link.link = Self.fullDiskAccessSettingsURL
        str += link
        if Self.fullDiskAccessNeedsConfirmation {
            str += AttributedString(" After you turn on SetShot\u{2019}s switch there, click Bypass System Protections in the first dialog. In the second, click OK next to each item so it changes to Undo, and then click Turn On Full Disk Access.")
        }
        return str
    }

    static let mediaSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Media")!

    private var musicDescription: AttributedString {
        if musicStatus == .authorized {
            var str = AttributedString("SetShot is reading settings from the Music app, Home Sharing, and related systems. To turn this off, switch off SetShot in ")
            var link = AttributedString("System Settings \u{2192} Privacy & Security \u{2192} Media & Apple Music.")
            link.link = Self.mediaSettingsURL
            str += link
            return str
        }
        var str = AttributedString("For SetShot to read settings from the Music app, Home Sharing, and related systems, it needs Media & Apple Music access. Click the button below and then Allow, or turn on SetShot in ")
        var link = AttributedString("System Settings \u{2192} Privacy & Security \u{2192} Media & Apple Music.")
        link.link = Self.mediaSettingsURL
        str += link
        return str
    }

    private func loadPermissionState() async {
        async let fda = Task.detached(priority: .userInitiated) {
            SnapshotRunner.canReadSystemTCC()
        }.value
        async let music = Task.detached(priority: .userInitiated) {
            MusicAuthorization.currentStatus
        }.value
        fdaGranted = await fda
        let status = await music
        musicStatus = status
    }

    private func requestMusicAccess() {
        Task {
            let status = await MusicAuthorization.request()
            musicStatus = status
        }
    }

    private var schedulerDescription: AttributedString {
        var str = AttributedString("SetShot installs a macOS LaunchAgent that runs on the chosen schedule, saving a snapshot without opening the app. If recognized changes are found, a notification appears that you can click to see the comparison. For notifications that stay on screen until clicked or dismissed, set SetShot's Alert Style to Persistent in ")
        var link = AttributedString("System Settings \u{2192} Notifications \u{2192} SetShot.")
        link.link = URL(string: "x-apple.systempreferences:com.apple.preference.notifications?com.tidbits.SetShot")!
        str += link
        return str
    }

    private var schedulerSection: some View {
        SettingsSection("Automatic Snapshots") {
            Text(schedulerDescription)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            // Off and unavailable under translocation. A schedule records where
            // SetShot is, and a translocated copy sits in a mount macOS discards, so
            // the job would be written, report success, and never run. Refusing at
            // the switch says so before the user tries, rather than after.
            Toggle("Take automatic snapshots", isOn: $isEnabled)
                .disabled(Translocation.isActive)
                .onChange(of: isEnabled) { enabled in
                    if isRevertingSwitch {
                        isRevertingSwitch = false
                        return
                    }
                    if enabled { requestNotificationPermission() }
                    toggleScheduler(enabled: enabled)
                }

            if Translocation.isActive {
                Text("Unavailable because SetShot is running from a translocated copy. "
                     + "Move it to your Applications folder and open it from there.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if isEnabled {
                scheduleControls
                    .padding(.leading, 20)
                Toggle("Delete scheduled snapshots with no changes", isOn: $autoDeleteEmpty)
                    .padding(.leading, 20)
            }

            if let error = errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var scheduleControls: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("Every")

                if scheduleUnit.isInterval {
                    TextField("", value: $intervalCount, formatter: Self.intFormatter)
                        .frame(width: 44)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: intervalCount) { _ in toggleScheduler(enabled: true) }
                }

                Picker("", selection: $scheduleUnit) {
                    Section {
                        Text("minutes").tag(ScheduleUnit.minutes)
                        Text("hours").tag(ScheduleUnit.hours)
                    }
                    Section {
                        Text("day").tag(ScheduleUnit.day)
                        Text("week").tag(ScheduleUnit.week)
                        Text("month").tag(ScheduleUnit.month)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
                .onChange(of: scheduleUnit) { _ in toggleScheduler(enabled: true) }

                calendarSuffix()

                Spacer()
            }

            Text(nextRunDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func calendarSuffix() -> some View {
        switch scheduleUnit {
        case .day:
            HStack(spacing: 6) {
                Text("at")
                DatePicker("", selection: $scheduleTime, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .onChange(of: scheduleTime) { _ in toggleScheduler(enabled: true) }
            }
        case .week:
            HStack(spacing: 6) {
                Text("on")
                Picker("", selection: $scheduleWeekday) {
                    ForEach(1...7, id: \.self) { wd in Text(weekdayName(wd)).tag(wd) }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
                .onChange(of: scheduleWeekday) { _ in toggleScheduler(enabled: true) }
                Text("at")
                DatePicker("", selection: $scheduleTime, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .onChange(of: scheduleTime) { _ in toggleScheduler(enabled: true) }
            }
        case .month:
            HStack(spacing: 6) {
                Text("on the")
                Picker("", selection: $scheduleDay) {
                    ForEach(1...31, id: \.self) { day in Text(ordinal(day)).tag(day) }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
                .onChange(of: scheduleDay) { _ in toggleScheduler(enabled: true) }
                Text("at")
                DatePicker("", selection: $scheduleTime, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .onChange(of: scheduleTime) { _ in toggleScheduler(enabled: true) }
            }
        default:
            EmptyView()
        }
    }

    // MARK: - Scheduler logic

    private func toggleScheduler(enabled: Bool) {
        do {
            if enabled {
                try SchedulerManager.install(schedule: buildSchedule())
            } else {
                try SchedulerManager.uninstall()
            }
            errorMessage = nil
        } catch {
            errorMessage = "Failed: \(error.localizedDescription)"
            isRevertingSwitch = true
            isEnabled = !enabled
        }
    }

    private func buildSchedule() -> SnapshotSchedule {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: scheduleTime)
        let hour = comps.hour ?? 8
        let minute = comps.minute ?? 0
        switch scheduleUnit {
        case .minutes: return .interval(minutes: max(1, intervalCount))
        case .hours:   return .interval(minutes: max(1, intervalCount) * 60)
        case .day:     return .daily(hour: hour, minute: minute)
        case .week:    return .weekly(weekday: scheduleWeekday, hour: hour, minute: minute)
        case .month:   return .monthly(day: scheduleDay, hour: hour, minute: minute)
        }
    }

    private func requestNotificationPermission() {
        Task {
            try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
        }
    }

    // MARK: - Next run description

    private var nextRunDescription: String {
        guard let next = computeNextRun() else { return "" }
        return "Next run: \(formatNextRun(next))"
    }

    private func computeNextRun() -> Date? {
        let cal = Calendar.current
        let t = cal.dateComponents([.hour, .minute], from: scheduleTime)
        switch scheduleUnit {
        case .minutes:
            return Date.now.addingTimeInterval(Double(intervalCount * 60))
        case .hours:
            return Date.now.addingTimeInterval(Double(intervalCount * 3600))
        case .day:
            return cal.nextDate(after: .now,
                matching: DateComponents(hour: t.hour, minute: t.minute, second: 0),
                matchingPolicy: .nextTime)
        case .week:
            return cal.nextDate(after: .now,
                matching: DateComponents(hour: t.hour, minute: t.minute, second: 0, weekday: scheduleWeekday),
                matchingPolicy: .nextTime)
        case .month:
            return cal.nextDate(after: .now,
                matching: DateComponents(day: scheduleDay, hour: t.hour, minute: t.minute, second: 0),
                matchingPolicy: .nextTime)
        }
    }

    private func formatNextRun(_ date: Date) -> String {
        let cal = Calendar.current
        let tf = DateFormatter()
        tf.timeStyle = .short
        let timeStr = tf.string(from: date)
        if cal.isDateInToday(date) {
            return "today at \(timeStr)"
        } else if cal.isDateInTomorrow(date) {
            return "tomorrow at \(timeStr)"
        } else {
            let df = DateFormatter()
            df.setLocalizedDateFormatFromTemplate("EEEEMMMMd")
            return "\(df.string(from: date)) at \(timeStr)"
        }
    }

    // MARK: - Helpers

    private func weekdayName(_ weekday: Int) -> String {
        DateFormatter().weekdaySymbols[max(0, weekday - 1)]
    }

    private func ordinal(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .ordinal
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }

    // MARK: - Initial state loading

    private static func loadedUnit() -> ScheduleUnit {
        switch SchedulerManager.installedSchedule() {
        case .interval(let m) where m < 60: return .minutes
        case .interval:                     return .hours
        case .daily:                        return .day
        case .weekly:                       return .week
        case .monthly:                      return .month
        case nil:                           return .day
        }
    }

    private static func loadedIntervalCount() -> Int {
        switch SchedulerManager.installedSchedule() {
        case .interval(let m) where m < 60: return m
        case .interval(let m):              return m / 60
        default:                            return 24
        }
    }

    private static func loadedTime() -> Date {
        let hour: Int
        let minute: Int
        switch SchedulerManager.installedSchedule() {
        case .daily(let h, let m):
            hour = h; minute = m
        case .weekly(_, let h, let m):
            hour = h; minute = m
        case .monthly(_, let h, let m):
            hour = h; minute = m
        default:
            hour = 8; minute = 0
        }
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        comps.hour = hour
        comps.minute = minute
        return Calendar.current.date(from: comps) ?? .now
    }

    private static func loadedWeekday() -> Int {
        if case .weekly(let wd, _, _) = SchedulerManager.installedSchedule() { return wd }
        return 2
    }

    private static func loadedDay() -> Int {
        if case .monthly(let d, _, _) = SchedulerManager.installedSchedule() { return d }
        return 1
    }
}

/// One switch per ignored-change group. Its own view so each can bind @AppStorage to
/// the group's key, which SwiftUI only allows to be chosen at initialization.
private struct IgnoredChangeToggle: View {
    let group: IgnoredChangeGroup
    @AppStorage private var isIgnored: Bool

    init(group: IgnoredChangeGroup) {
        self.group = group
        _isIgnored = AppStorage(wrappedValue: false, group.defaultsKey)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(group.title, isOn: $isIgnored)
            Text(group.explanation)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 20)
        }
    }
}

/// The settings ignored one at a time from a row's context menu, each with a button to
/// stop ignoring it. Watches the stored list, so a row ignored in a comparison window
/// appears here without reopening Settings.
private struct IgnoredSettingsList: View {
    @AppStorage(IgnoredSettings.defaultsKey) private var data = Data()

    var body: some View {
        let settings = IgnoredSettings.decode(data)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        VStack(alignment: .leading, spacing: 8) {
            Text("Individual settings")
                .font(.headline)
            Text("To ignore one setting, Control-click it in a comparison or the Journal and choose Ignore Changes to This Setting.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if !settings.isEmpty {
                VStack(spacing: 0) {
                    ForEach(settings) { setting in
                        if setting.id != settings.first?.id { Divider() }
                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(setting.title)
                                    .fixedSize(horizontal: false, vertical: true)
                                if let location = setting.location {
                                    Text(location)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button("Stop Ignoring") { IgnoredSettings.remove(id: setting.id) }
                                .controlSize(.small)
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                    }
                }
                .background(Color.secondary.opacity(0.08))
                .cornerRadius(8)
            }
        }
    }
}

// MARK: - Layout helper

private struct SettingsSection<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title2)
                .fontWeight(.semibold)
            VStack(alignment: .leading, spacing: 10) {
                content
            }
            .padding(.leading, 12)
        }
    }
}
