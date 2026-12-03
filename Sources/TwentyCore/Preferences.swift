import Foundation

/// UserDefaults-backed settings (production domain
/// `com.moritzthelen.twentymintrack` via the app bundle id).
public final class Preferences {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    private enum Key: String {
        case labels
        case checkinAnchor
        case lastLabelID
        case chimeVolume
        case autoOpenPopover
        case trackingPaused
        case pausedUntil
        case mutedUntil
        case suppressDuringFocus
        case fazitPromptEnabled
        case fazitPromptMinute
        case absences
        case calendarHintsEnabled
        case calendarIDs
        case promptEveryMinutes
        case skipPromptWhenAway
        case activeHoursEnabled
        case activeHoursStart
        case activeHoursEnd
        case suggestFromActivity
        case weekReviewEnabled
        case legacyZoneIdentifier
        case activitySites
    }

    // MARK: - Labels

    /// Never-set (or undecodable) → the six seeded defaults. A written
    /// list — including a shorter one — persists as written.
    public var labels: [TrackLabel] {
        get {
            guard let data = defaults.data(forKey: Key.labels.rawValue),
                  let stored = try? JSONDecoder().decode([TrackLabel].self, from: data) else {
                return TrackLabel.defaults()
            }
            return stored
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            defaults.set(data, forKey: Key.labels.rawValue)
        }
    }

    public var activeLabels: [TrackLabel] {
        labels.filter { !$0.archived }
    }

    /// Trims the name; empty names are rejected. Returns the stored label.
    @discardableResult
    public func addLabel(name: String, colorKey: String) -> TrackLabel? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let label = TrackLabel(id: UUID().uuidString, name: trimmed, colorKey: colorKey)
        labels = labels + [label]
        return label
    }

    /// Replaces the stored label with the same id; unknown ids are ignored.
    /// An empty (whitespace-only) name never persists — the old name stays.
    public func updateLabel(_ label: TrackLabel) {
        var sanitized = label
        sanitized.name = label.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sanitized.name.isEmpty else { return }
        labels = labels.map { $0.id == sanitized.id ? sanitized : $0 }
    }

    public func archiveLabel(id: String) {
        labels = labels.map { stored in
            guard stored.id == id else { return stored }
            var archived = stored
            archived.archived = true
            return archived
        }
    }

    public func label(byID id: String) -> TrackLabel? {
        labels.first { $0.id == id }
    }

    // MARK: - Check-in

    /// End of settled time — everything before it was logged or skipped.
    public var checkinAnchor: Date? {
        get { defaults.object(forKey: Key.checkinAnchor.rawValue) as? Date }
        set { defaults.set(newValue, forKey: Key.checkinAnchor.rawValue) }
    }

    /// The most recently saved label — preselected in the next check-in
    /// so the common "same activity continues" case is a single Return.
    public var lastLabelID: String? {
        get { defaults.string(forKey: Key.lastLabelID.rawValue) }
        set { defaults.set(newValue, forKey: Key.lastLabelID.rawValue) }
    }

    public var chimeVolume: Double {
        get {
            guard defaults.object(forKey: Key.chimeVolume.rawValue) != nil else { return 0.5 }
            return min(1, max(0, defaults.double(forKey: Key.chimeVolume.rawValue)))
        }
        set { defaults.set(min(1, max(0, newValue)), forKey: Key.chimeVolume.rawValue) }
    }

    public var autoOpenPopover: Bool {
        get {
            guard defaults.object(forKey: Key.autoOpenPopover.rawValue) != nil else { return true }
            return defaults.bool(forKey: Key.autoOpenPopover.rawValue)
        }
        set { defaults.set(newValue, forKey: Key.autoOpenPopover.rawValue) }
    }

    /// Longest possible pause: tracking always comes back on its own.
    public static let maxPause: TimeInterval = 7 * 24 * 3600

    /// End of the current pause; nil = tracking. The old open-ended
    /// `trackingPaused` flag is ignored, so a forgotten pause ends.
    public var pausedUntil: Date? {
        get { defaults.object(forKey: Key.pausedUntil.rawValue) as? Date }
        set { defaults.set(newValue, forKey: Key.pausedUntil.rawValue) }
    }

    public func isPaused(now: Date = Date()) -> Bool {
        (pausedUntil ?? .distantPast) > now
    }

    /// Pauses until `date`, capped at one week from `now`.
    public func pause(until date: Date, now: Date = Date()) {
        pausedUntil = min(date, now.addingTimeInterval(Self.maxPause))
        defaults.removeObject(forKey: Key.trackingPaused.rawValue)
    }

    /// true pauses for the maximum (one week), false resumes.
    public var trackingPaused: Bool {
        get { isPaused() }
        set {
            if newValue {
                pause(until: .distantFuture)
            } else {
                pausedUntil = nil
                defaults.removeObject(forKey: Key.trackingPaused.rawValue)
            }
        }
    }

    /// Manual "in a call" switch with an expiry: prompts and chimes stay
    /// silent until this moment, then come back on their own — never
    /// silent forever. nil = not muted.
    public var mutedUntil: Date? {
        get { defaults.object(forKey: Key.mutedUntil.rawValue) as? Date }
        set { defaults.set(newValue, forKey: Key.mutedUntil.rawValue) }
    }

    public func isMuted(now: Date = Date()) -> Bool {
        (mutedUntil ?? .distantPast) > now
    }

    /// Evening Fazit reminder (default on, 21:30). The minute is clamped
    /// to a sane evening range.
    public var fazitPromptEnabled: Bool {
        get {
            guard defaults.object(forKey: Key.fazitPromptEnabled.rawValue) != nil else { return true }
            return defaults.bool(forKey: Key.fazitPromptEnabled.rawValue)
        }
        set { defaults.set(newValue, forKey: Key.fazitPromptEnabled.rawValue) }
    }

    /// Minute of day for the Fazit prompt, default 21:30 (1290).
    public var fazitPromptMinute: Int {
        get {
            guard defaults.object(forKey: Key.fazitPromptMinute.rawValue) != nil else { return 1290 }
            return min(max(defaults.integer(forKey: Key.fazitPromptMinute.rawValue), 0), 1439)
        }
        set { defaults.set(min(max(newValue, 0), 1439), forKey: Key.fazitPromptMinute.rawValue) }
    }

    /// Planned away periods, sorted by start. Never-set → empty.
    public var absences: [Absence] {
        get {
            guard let data = defaults.data(forKey: Key.absences.rawValue),
                  let stored = try? JSONDecoder().decode([Absence].self, from: data) else {
                return []
            }
            return stored
        }
        set {
            let sorted = newValue.sorted { $0.startDay < $1.startDay }
            guard let data = try? JSONEncoder().encode(sorted) else { return }
            defaults.set(data, forKey: Key.absences.rawValue)
        }
    }

    /// Start/end swapped if needed; whole-day semantics live in the rules.
    @discardableResult
    public func addAbsence(name: String, startDay: Date, endDay: Date) -> Absence {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let absence = Absence(
            name: trimmed.isEmpty ? "Abwesend" : trimmed,
            startDay: min(startDay, endDay),
            endDay: max(startDay, endDay)
        )
        absences = absences + [absence]
        return absence
    }

    public func removeAbsence(id: UUID) {
        absences = absences.filter { $0.id != id }
    }

    /// Suppress prompts while a macOS Focus mode is active (default on).
    /// How often the check-in window asks: 20 (default, every block), 40,
    /// 60 or 120 minutes. The grid itself stays 20 minutes.
    public static let promptRhythms = [20, 40, 60, 120]

    public var promptEveryMinutes: Int {
        get {
            let stored = defaults.integer(forKey: Key.promptEveryMinutes.rawValue)
            return Self.promptRhythms.contains(stored) ? stored : 20
        }
        set { defaults.set(newValue, forKey: Key.promptEveryMinutes.rawValue) }
    }

    /// Websites shown as their own rows in the Activity tab (merged across
    /// browsers, subdomains included); the rest stays under its browser.
    public var activitySites: [String] {
        get { defaults.stringArray(forKey: Key.activitySites.rawValue) ?? ["instagram.com", "youtube.com"] }
        set {
            let cleaned = newValue.map(Self.normalizedSite).filter { !$0.isEmpty }
            defaults.set(cleaned.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } },
                         forKey: Key.activitySites.rawValue)
        }
    }

    /// "https://www.YouTube.com/watch" → "youtube.com".
    public static func normalizedSite(_ raw: String) -> String {
        var host = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let range = host.range(of: "://") { host = String(host[range.upperBound...]) }
        host = String(host.prefix { $0 != "/" && $0 != "?" && $0 != "#" })
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// Zone for days recorded before zones were stored per day; nil = the
    /// Mac's current zone (the old behavior).
    public var legacyZone: TimeZone? {
        get { defaults.string(forKey: Key.legacyZoneIdentifier.rawValue).flatMap(TimeZone.init(identifier:)) }
        set { defaults.set(newValue?.identifier, forKey: Key.legacyZoneIdentifier.rawValue) }
    }

    /// Weekly review on Sunday evening (missed: Monday). Default on.
    public var weekReviewEnabled: Bool {
        get { defaults.object(forKey: Key.weekReviewEnabled.rawValue) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.weekReviewEnabled.rawValue) }
    }

    /// Preselect the label usually picked for the apps in front (default on;
    /// a preselection only — saving still needs Return or a click).
    public var suggestFromActivity: Bool {
        get { defaults.object(forKey: Key.suggestFromActivity.rawValue) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.suggestFromActivity.rawValue) }
    }

    /// Don't ask while the user is away from the Mac (no input for 5 min);
    /// ask once on return instead.
    public var skipPromptWhenAway: Bool {
        get { defaults.bool(forKey: Key.skipPromptWhenAway.rawValue) }
        set { defaults.set(newValue, forKey: Key.skipPromptWhenAway.rawValue) }
    }

    /// Only ask within these hours (minute of day, end may wrap midnight).
    public var activeHoursEnabled: Bool {
        get { defaults.bool(forKey: Key.activeHoursEnabled.rawValue) }
        set { defaults.set(newValue, forKey: Key.activeHoursEnabled.rawValue) }
    }

    public var activeHoursStart: Int {
        get { minute(Key.activeHoursStart, default: 480) }
        set { defaults.set(min(max(newValue, 0), 1439), forKey: Key.activeHoursStart.rawValue) }
    }

    public var activeHoursEnd: Int {
        get { minute(Key.activeHoursEnd, default: 1320) }
        set { defaults.set(min(max(newValue, 0), 1439), forKey: Key.activeHoursEnd.rawValue) }
    }

    private func minute(_ key: Key, default fallback: Int) -> Int {
        guard defaults.object(forKey: key.rawValue) != nil else { return fallback }
        return min(max(defaults.integer(forKey: key.rawValue), 0), 1439)
    }

    /// Show overlapping calendar events in the check-in (opt-in — needs
    /// calendar access).
    public var calendarHintsEnabled: Bool {
        get { defaults.bool(forKey: Key.calendarHintsEnabled.rawValue) }
        set { defaults.set(newValue, forKey: Key.calendarHintsEnabled.rawValue) }
    }

    /// Calendars to read hints from; empty = all calendars.
    public var calendarIDs: [String] {
        get { defaults.stringArray(forKey: Key.calendarIDs.rawValue) ?? [] }
        set { defaults.set(newValue, forKey: Key.calendarIDs.rawValue) }
    }

    public var suppressDuringFocus: Bool {
        get {
            guard defaults.object(forKey: Key.suppressDuringFocus.rawValue) != nil else { return true }
            return defaults.bool(forKey: Key.suppressDuringFocus.rawValue)
        }
        set { defaults.set(newValue, forKey: Key.suppressDuringFocus.rawValue) }
    }
}
