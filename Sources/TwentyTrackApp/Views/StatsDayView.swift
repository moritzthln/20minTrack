import SwiftUI
import TwentyCore

/// One day: navigation, clickable strip (backfill editor), per-label
/// totals, Fazit.
struct StatsDayView: View {
    let dayStore: DayStore
    let preferences: Preferences
    let calendar: Calendar
    let usageFor: (DateInterval) -> [AppUsageTotal]

    private struct EditTarget: Identifiable {
        let id = UUID()
        let slot: DateInterval
        let existing: Entry?
        /// All underlying entry ids the editor's save/delete must replace
        /// (several when a merged display row was clicked).
        let existingIDs: [UUID]
    }

    @State private var day = Date()
    @State private var entries: [Entry] = []
    @State private var fazitDraft = ""
    @State private var savedFazit = ""
    @State private var editTarget: EditTarget?

    private var labelsByID: [String: TrackLabel] {
        Dictionary(
            preferences.labels.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    private var isToday: Bool {
        calendar.isDate(day, inSameDayAs: Date())
    }

    /// The day in the zone it was recorded in (see DayZones).
    private var shown: (day: Date, calendar: Calendar) { dayStore.shown(day, preferences) }

    /// Totals plus the leftover "Nicht erfasst" — on settled days
    /// (older than yesterday) gaps count as Ablenkung.
    private var attribution: (totals: [String: TimeInterval], untracked: TimeInterval) {
        DayAttribution.totals(
            day: shown.day, entries: entries, now: Date(),
            calendar: shown.calendar, distractionLabelID: "no-focus",
            isAbsent: AbsenceRules.isAbsent(
                day: day, in: preferences.absences, calendar: calendar
            )
        )
    }

    private var totals: [String: TimeInterval] {
        attribution.totals
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                tileRow
                GoalsSection(labels: preferences.labels, totals: totals)
                stripSection
                LabelTotalsList(
                    totals: totals,
                    untrackedSeconds: attribution.untracked,
                    labelsByID: labelsByID
                )
                entryList
                fazitSection
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear(perform: load)
        .sheet(item: $editTarget) { target in
            SlotEditView(
                day: day,
                slot: target.slot,
                existing: target.existing,
                labels: preferences.activeLabels,
                calendar: calendar,
                preselectedLabelID: preferences.lastLabelID,
                usageFor: usageFor,
                eventsFor: { CalendarHints.current(in: $0, preferences: preferences) },
                onSave: { start, end, labelID, secondLabelID, text in
                    for id in target.existingIDs {
                        dayStore.remove(id: id, onDay: day)
                    }
                    let span = DateInterval(start: start, end: end)
                    if let secondLabelID, secondLabelID != labelID {
                        for pair in HalfSplit.halves(of: span, calendar: calendar) {
                            dayStore.insert(
                                start: pair.first.start, end: pair.first.end,
                                labelID: labelID, text: text
                            )
                            dayStore.insert(
                                start: pair.second.start, end: pair.second.end,
                                labelID: secondLabelID, text: text
                            )
                        }
                    } else {
                        dayStore.insert(start: start, end: end, labelID: labelID, text: text)
                    }
                    preferences.lastLabelID = labelID
                    finishEdit()
                },
                onDelete: {
                    for id in target.existingIDs {
                        dayStore.remove(id: id, onDay: day)
                    }
                    finishEdit()
                },
                onCancel: { editTarget = nil }
            )
            .padding(16)
            .frame(width: 320)
        }
    }

    private func finishEdit() {
        editTarget = nil
        load()
        // Today edited here → menu bar / popover must reload (anchor advance).
        NotificationCenter.default.post(name: .trackerSettingsChanged, object: nil)
    }

    private func entry(at slot: DateInterval) -> Entry? {
        let mid = slot.start.addingTimeInterval(slot.duration / 2)
        return entries.first { $0.start <= mid && mid < $0.end }
    }

    /// A tapped empty slot expands to the whole surrounding untracked gap
    /// (capped at the running block when viewing today).
    private func expandedSlot(_ slot: DateInterval) -> DateInterval {
        guard entry(at: slot) == nil else { return slot }
        let dayStart = calendar.startOfDay(for: day)
        guard let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return slot }
        let blocked = entries.map { DateInterval(start: $0.start, end: $0.end) }
        let mid = slot.start.addingTimeInterval(slot.duration / 2)
        guard var gap = GapFill.gaps(in: DateInterval(start: dayStart, end: dayEnd), blocked: blocked)
            .first(where: { $0.start <= mid && mid < $0.end }) else { return slot }
        if isToday {
            let cap = max(slot.end, SlotGrid.floorBoundary(Date(), calendar: calendar))
            if gap.end > cap {
                gap = DateInterval(start: gap.start, end: cap)
            }
        }
        return gap.duration > 0 ? gap : slot
    }

    private var tileRow: some View {
        HStack(spacing: 8) {
            StatTile(
                title: loc("Fokus", "Focus"),
                value: TimeFormatting.wording(seconds: StatsFigures.focusSeconds(totals))
            )
            StatTile(title: loc("Fokus-Quote", "Focus ratio"), value: StatsFigures.focusShare(totals))
            StatTile(
                title: loc("Ablenkung", "Distraction"),
                value: TimeFormatting.wording(seconds: totals["no-focus"] ?? 0)
            )
        }
    }

    /// Chronological entries with their notes — adjacent same-label,
    /// same-text blocks collapse into one row; click edits the whole span.
    private var entryList: some View {
        let merged = EntryMerge.merged(entries)
        return VStack(alignment: .leading, spacing: 4) {
            if !merged.isEmpty {
                Text(loc("Einträge", "Entries"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(merged) { row in
                    entryRow(row)
                }
            }
        }
    }

    private func entryRow(_ row: MergedEntry) -> some View {
        Button {
            editTarget = EditTarget(
                slot: DateInterval(start: row.start, end: row.end),
                existing: Entry(
                    id: row.ids[0], start: row.start, end: row.end,
                    labelID: row.labelID, text: row.text
                ),
                existingIDs: row.ids
            )
        } label: {
            HStack(spacing: 6) {
                Text("\(TimeFormatting.clock(row.start, calendar: shown.calendar))–\(TimeFormatting.clock(row.end, calendar: shown.calendar))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 88, alignment: .leading)
                Circle()
                    .fill(LabelPalette.color(labelID: row.labelID, labelsByID: labelsByID))
                    .frame(width: 7, height: 7)
                Text(labelsByID[row.labelID]?.name ?? loc("Unbekannt", "Unknown"))
                    .lineLimit(1)
                Text(TimeFormatting.wording(seconds: row.end.timeIntervalSince(row.start)))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                if !row.text.isEmpty {
                    Text("· \(row.text)")
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .font(.caption)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(loc("Zeitraum bearbeiten", "Edit span"))
    }

    private var header: some View {
        HStack {
            Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                .buttonStyle(.plain)
            Text(dayTitle)
                .font(.headline)
                .frame(minWidth: 150)
            Button { shift(1) } label: { Image(systemName: "chevron.right") }
                .buttonStyle(.plain)
                .disabled(isToday)
            if let absence = AbsenceRules.absence(
                containing: day, in: preferences.absences, calendar: calendar
            ) {
                Text("· \(absence.name)")
                    .font(.callout)
                    .foregroundStyle(.orange)
            }
            Spacer()
            Text(TimeFormatting.wording(seconds: StatsMath.trackedSeconds(entries)))
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var dayTitle: String {
        let formatter = DateFormatter()
        formatter.locale = l10nLocale
        formatter.dateFormat = loc("EEE, d. MMMM", "EEE, MMMM d")
        formatter.timeZone = calendar.timeZone
        return isToday ? loc("Heute", "Today") : formatter.string(from: day)
    }

    private var stripSection: some View {
        VStack(spacing: 2) {
            DayStripView(
                day: shown.day,
                entries: entries,
                labelsByID: labelsByID,
                calendar: shown.calendar,
                now: isToday ? Date() : nil,
                height: 26,
                onSelect: { interval in
                    let blocks = SlotGrid.blockCount(
                        start: interval.start, end: interval.end, calendar: calendar
                    )
                    if blocks <= 1 {
                        let existing = entry(at: interval)
                        editTarget = EditTarget(
                            slot: expandedSlot(interval),
                            existing: existing,
                            existingIDs: existing.map { [$0.id] } ?? []
                        )
                    } else {
                        editTarget = EditTarget(slot: interval, existing: nil, existingIDs: [])
                    }
                }
            )
            HStack {
                ForEach(["0", "6", "12", "18", "24"], id: \.self) { mark in
                    Text(mark)
                    if mark != "24" { Spacer() }
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }

    private var fazitSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(loc("Tagesfazit", "Daily review"))
                .font(.caption)
                .foregroundStyle(.secondary)
            NotesEditor(text: $fazitDraft, font: .body)
                .frame(minHeight: 64, maxHeight: 110)
            HStack {
                Spacer()
                Button(loc("Fazit speichern", "Save review")) {
                    dayStore.setFazit(fazitDraft, onDay: day)
                    savedFazit = fazitDraft
                }
                .disabled(fazitDraft == savedFazit)
            }
        }
    }

    private func shift(_ days: Int) {
        guard let shifted = calendar.date(byAdding: .day, value: days, to: day) else { return }
        day = min(shifted, Date())
        load()
    }

    private func load() {
        entries = dayStore.entries(onDay: day)
        savedFazit = dayStore.fazit(onDay: day) ?? ""
        fazitDraft = savedFazit
    }
}
