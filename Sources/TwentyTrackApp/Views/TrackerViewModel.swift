import Foundation
import SwiftUI
import TwentyCore

/// Observable state over Preferences + DayStore (+ AppUsageStore) for the
/// popover views. All writes go through here so the status item can
/// refresh afterwards.
final class TrackerViewModel: ObservableObject {
    let preferences: Preferences
    let dayStore: DayStore
    let usageStore: AppUsageStore
    let calendar: Calendar

    @Published private(set) var pending: DateInterval?
    @Published private(set) var todayEntries: [Entry] = []
    @Published private(set) var activeLabels: [TrackLabel] = []
    @Published private(set) var labelsByID: [String: TrackLabel] = [:]
    @Published private(set) var todayFazit: String = ""
    @Published private(set) var mutedUntil: Date?

    /// Called after every data change — the status bar hooks its refresh here.
    var onDataChanged: (() -> Void)?
    /// Writes the recorder's open segment before usage queries.
    var flushUsage: (() -> Void)?

    init(
        preferences: Preferences, dayStore: DayStore,
        usageStore: AppUsageStore, calendar: Calendar
    ) {
        self.preferences = preferences
        self.dayStore = dayStore
        self.usageStore = usageStore
        self.calendar = calendar
        ensureAnchor()
        reload()
    }

    /// First launch: settled time starts at the current block — no giant
    /// pending range out of nowhere.
    private func ensureAnchor(now: Date = Date()) {
        if preferences.checkinAnchor == nil {
            preferences.checkinAnchor = SlotGrid.floorBoundary(now, calendar: calendar)
        }
    }

    func reload(now: Date = Date()) {
        ensureAnchor(now: now)
        normalizeAnchor(now: now)
        if let range = CheckinRules.pendingRange(
            anchor: preferences.checkinAnchor, now: now, calendar: calendar
        ) {
            pending = DateInterval(start: range.start, end: range.end)
        } else {
            pending = nil
        }
        todayEntries = dayStore.entries(onDay: now)
        let all = preferences.labels
        activeLabels = all.filter { !$0.archived }
        labelsByID = Dictionary(
            all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first }
        )
        todayFazit = dayStore.fazit(onDay: now) ?? ""
        updatePreselection()
        mutedUntil = preferences.isMuted(now: now) ? preferences.mutedUntil : nil
    }

    /// Clamps a future anchor (clock set back) and advances it over blocks
    /// that manual edits already covered — backfilled time never re-prompts.
    private func normalizeAnchor(now: Date) {
        guard let anchor = preferences.checkinAnchor else { return }
        let floorNow = SlotGrid.floorBoundary(now, calendar: calendar)
        let todayStart = calendar.startOfDay(for: now)
        let lookbackFloor = calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart
        var adjusted = max(min(anchor, floorNow), min(lookbackFloor, floorNow))
        adjusted = AnchorAdvance.advanced(
            from: adjusted, upTo: floorNow,
            entries: entriesYesterdayAndToday(now: now), calendar: calendar
        )
        // Away days are settled by definition: the return check-in starts
        // at the first midnight after the absence, never inside it.
        adjusted = AbsenceRules.normalizedAnchor(
            adjusted, absences: preferences.absences, calendar: calendar
        )
        if adjusted != anchor {
            preferences.checkinAnchor = adjusted
        }
    }

    private func entriesYesterdayAndToday(now: Date) -> [Entry] {
        var result = dayStore.entries(onDay: now)
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now) {
            result += dayStore.entries(onDay: yesterday)
        }
        return result
    }

    // MARK: - App usage

    /// Per-app time within `range` (memory aid line for the check-in and
    /// the slot editor).
    func usageTotals(in range: DateInterval) -> [AppUsageTotal] {
        flushUsage?()
        return usageStore.totals(in: range)
    }

    /// The most recent non-empty note (yesterday + today) — offered as a
    /// one-click "continue the same thing" fill in the check-in.
    /// Pre-planned future entries do not count until they have started
    /// (a running pre-planned block does — continuing it is the point).
    var lastEntryText: String? {
        let now = Date()
        return entriesYesterdayAndToday(now: now)
            .filter { $0.start <= now }
            .sorted { $0.end < $1.end }
            .last { !$0.text.isEmpty }?
            .text
    }

    /// "Heute: Fokus Arbeit 2 h 40 · Ablenkung 40 min · …" — top four.
    var todaySummaryLine: String? {
        let totals = StatsMath.totals(todayEntries)
        guard !totals.isEmpty else { return nil }
        return totals
            .sorted { $0.value > $1.value }
            .prefix(4)
            .map { id, seconds in
                "\(labelsByID[id]?.name ?? "Unbekannt") \(TimeFormatting.wording(seconds: seconds))"
            }
            .joined(separator: " · ")
    }

    /// The check-in's preselection and its "because of" hint — computed
    /// once per reload, never while a view renders.
    struct Preselection: Equatable {
        var labelID: String?
        var hint: String?
    }

    @Published private(set) var preselection = Preselection()

    /// Preselection for the pending span: "Fokus Arbeit" when Timer focus
    /// sessions covered at least half of it, else the label usually picked
    /// for the apps used in it (with a hint); nil defers to the last label.
    private func updatePreselection() {
        guard let range = pending else {
            preselection = Preselection()
            return
        }
        if let focusLabel = labelsByID["focus-mma"], !focusLabel.archived {
            let intervals = TimerFocusReader.intervals(in: range, calendar: calendar)
            if !intervals.isEmpty, Overlap.seconds(of: intervals, with: range) >= range.duration * 0.5 {
                preselection = Preselection(labelID: focusLabel.id)
                return
            }
        }
        guard preferences.suggestFromActivity, let history = currentHistory() else {
            preselection = Preselection()
            return
        }
        let suggestion = LabelSuggestion.suggest(
            history, usage: usageTotals(in: range), allowedLabelIDs: Set(activeLabels.map(\.id))
        )
        preselection = Preselection(
            labelID: suggestion?.labelID,
            hint: suggestion.map { loc("Vorgeschlagen wegen", "Suggested because of") + " " + $0.becauseOf }
        )
    }

    private var cachedHistory: (day: Date, history: LabelSuggestion.History)?
    private var historyLoading = false

    /// What was logged next to which apps over the last three weeks. Built
    /// once a day in the background (42 files); nil until it is ready, then
    /// the preselection is refreshed.
    private func currentHistory() -> LabelSuggestion.History? {
        let today = calendar.startOfDay(for: Date())
        if let cachedHistory, cachedHistory.day == today { return cachedHistory.history }
        guard !historyLoading else { return nil }
        historyLoading = true
        let dayStore = dayStore, usageStore = usageStore, calendar = calendar
        DispatchQueue.global(qos: .utility).async { [weak self] in
            var history: LabelSuggestion.History = [:]
            for back in 1...21 {
                guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { continue }
                let dayHistory = LabelSuggestion.learn(
                    entries: dayStore.entries(onDay: day), segments: usageStore.segments(onDay: day)
                )
                history.merge(dayHistory) { old, new in old.merging(new, uniquingKeysWith: +) }
            }
            DispatchQueue.main.async {
                guard let self else { return }
                self.cachedHistory = (today, history)
                self.historyLoading = false
                self.updatePreselection()
            }
        }
        return nil
    }

    // MARK: - Check-in

    /// Fills only the untracked gaps of [from, pending.end) — manual strip
    /// edits inside the window survive — then settles the whole window.
    /// Fills the chosen part of the pending window. `to` defaults to the
    /// window's end; a shorter span leaves the rest pending on purpose.
    func saveCheckin(
        from: Date, to: Date? = nil, labelID: String,
        secondLabelID: String? = nil, text: String, extendMinutes: Int = 0
    ) {
        guard let pending,
              let range = CheckinSpan.range(
                  from: from, to: to, pending: pending, extendMinutes: extendMinutes
              ) else { return }
        let blocked = entriesAround(range).map { DateInterval(start: $0.start, end: $0.end) }
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for gap in GapFill.gaps(in: range, blocked: blocked) {
            insertSpan(gap, labelID: labelID, secondLabelID: secondLabelID, text: trimmedText)
        }
        // No manual anchor jump: normalizeAnchor advances over covered
        // blocks on reload. A save from a later "Von" keeps the earlier
        // part pending — nothing is silently dropped, the check-in keeps
        // asking until every block is labeled.
        preferences.lastLabelID = labelID
        finishChange()
    }

    /// Writes one span: a single label fills it whole, two labels halve
    /// every 20-minute block (10 min each).
    func insertSpan(
        _ span: DateInterval, labelID: String, secondLabelID: String?, text: String
    ) {
        guard let secondLabelID, secondLabelID != labelID else {
            dayStore.insert(
                start: span.start, end: span.end, labelID: labelID, text: text
            )
            return
        }
        for pair in HalfSplit.halves(of: span, calendar: calendar) {
            dayStore.insert(
                start: pair.first.start, end: pair.first.end, labelID: labelID, text: text
            )
            dayStore.insert(
                start: pair.second.start, end: pair.second.end,
                labelID: secondLabelID, text: text
            )
        }
    }

    /// The pending window spans at most yesterday + today (lookback cap).
    private func entriesAround(_ range: DateInterval) -> [Entry] {
        var result = dayStore.entries(onDay: range.start)
        if !calendar.isDate(range.start, inSameDayAs: range.end) {
            result += dayStore.entries(onDay: range.end)
        }
        return result
    }

    // MARK: - Manual edits

    func replaceEntry(
        originalID: UUID?, day: Date,
        start: Date, end: Date, labelID: String, secondLabelID: String? = nil, text: String
    ) {
        if let originalID {
            dayStore.remove(id: originalID, onDay: day)
        }
        insertSpan(
            DateInterval(start: start, end: end),
            labelID: labelID, secondLabelID: secondLabelID,
            text: text.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        preferences.lastLabelID = labelID
        finishChange()
    }

    func deleteEntry(id: UUID, day: Date) {
        dayStore.remove(id: id, onDay: day)
        finishChange()
    }

    func setTodayFazit(_ text: String) {
        dayStore.setFazit(text, onDay: Date())
        finishChange()
    }

    /// Live-save path for the always-visible popover notes field: writes
    /// straight through without a reload (no cursor fights while typing);
    /// `todayFazit` catches up on the next reload.
    func saveFazitLive(_ text: String) {
        dayStore.setFazit(text, onDay: Date())
    }

    /// Resumes when paused, otherwise pauses for the maximum (one week).
    func togglePause() {
        preferences.trackingPaused.toggle()
        pauseChanged()
    }

    /// Pauses until `date` (capped at one week) — tracking always resumes.
    func pause(until date: Date) {
        preferences.pause(until: date)
        pauseChanged()
    }

    func pauseUntilTomorrow() {
        let todayStart = calendar.startOfDay(for: Date())
        pause(until: calendar.date(byAdding: .day, value: 1, to: todayStart) ?? todayStart)
    }

    func resume() {
        preferences.trackingPaused = false
        pauseChanged()
    }

    private func pauseChanged() {
        NotificationCenter.default.post(name: .trackerSettingsChanged, object: nil)
        finishChange()
    }

    /// "14:00", "morgen 08:00", "Mo., 7. Dez." — when a pause or mute ends.
    func untilText(_ date: Date) -> String {
        if calendar.isDateInToday(date) { return TimeFormatting.clock(date, calendar: calendar) }
        if calendar.isDateInTomorrow(date), calendar.startOfDay(for: date) != date {
            return loc("morgen", "tomorrow") + " " + TimeFormatting.clock(date, calendar: calendar)
        }
        if calendar.isDateInTomorrow(date) { return loc("morgen", "tomorrow") }
        let formatter = DateFormatter()
        formatter.locale = l10nLocale
        formatter.calendar = calendar
        formatter.dateFormat = loc("EEE, d. MMM HH:mm", "EEE, MMM d HH:mm")
        return formatter.string(from: date)
    }

    /// The "in a call" switch: prompts stay silent for the chosen span,
    /// tracking continues, and sound comes back on its own.
    func mute(for duration: TimeInterval) {
        preferences.mutedUntil = Date().addingTimeInterval(duration)
        finishChange()
    }

    /// Silent for the rest of today (until next midnight).
    func muteUntilTomorrow() {
        let todayStart = calendar.startOfDay(for: Date())
        preferences.mutedUntil = calendar.date(byAdding: .day, value: 1, to: todayStart)
        finishChange()
    }

    func unmute() {
        preferences.mutedUntil = nil
        finishChange()
    }

    private func finishChange() {
        reload()
        onDataChanged?()
    }
}
