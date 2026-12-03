import SwiftUI
import TwentyCore

/// Weekly review: the week in numbers next to the week before, the
/// daily reviews, and a field for the week's own review. On Sunday it
/// also carries today's daily review, so only one window asks.
struct WeekReviewView: View {
    let dayStore: DayStore
    let preferences: Preferences
    let calendar: Calendar
    let monday: Date
    let includeTodayFazit: Bool
    let onDone: () -> Void

    @State private var weekText = ""
    @State private var todayText = ""

    private var days: [Date] { StatsMath.weekDays(containing: monday, calendar: calendar) }
    private var previousDays: [Date] {
        let previous = calendar.date(byAdding: .day, value: -7, to: monday) ?? monday
        return StatsMath.weekDays(containing: previous, calendar: calendar)
    }

    private var labelsByID: [String: TrackLabel] {
        Dictionary(preferences.labels.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        let this = Self.attributedTotals(days, dayStore: dayStore, preferences: preferences, calendar: calendar)
        let last = Self.attributedTotals(previousDays, dayStore: dayStore, preferences: preferences, calendar: calendar)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.title3.weight(.semibold))
                HStack(spacing: 8) {
                    comparisonTile(loc("Fokus", "Focus"), StatsFigures.focusSeconds(this.totals),
                                   StatsFigures.focusSeconds(last.totals), higherIsBetter: true)
                    comparisonTile(loc("Ablenkung", "Distraction"), this.totals["no-focus"] ?? 0,
                                   last.totals["no-focus"] ?? 0, higherIsBetter: false)
                    StatTile(title: loc("Fokus-Quote", "Focus ratio"), value: StatsFigures.focusShare(this.totals))
                }
                LabelTotalsList(totals: this.totals, untrackedSeconds: this.untracked, labelsByID: labelsByID)
                dailyReviews
                editor(loc("Wie war die Woche?", "How was the week?"), text: $weekText,
                       placeholder: loc("Was lief gut, was nimmst du dir vor?", "What went well, what's next?"))
                if includeTodayFazit {
                    editor(loc("Tagesfazit heute", "Today's review"), text: $todayText, placeholder: "")
                }
                HStack {
                    Spacer()
                    Button(loc("Später", "Later"), action: onDone)
                        .buttonStyle(PillButtonStyle())
                    Button(loc("Speichern", "Save")) {
                        dayStore.setWeekReview(weekText, weekOf: monday)
                        if includeTodayFazit { dayStore.setFazit(todayText, onDay: Date()) }
                        onDone()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(20)
        }
        .frame(width: 560, height: 640)
        .onAppear {
            weekText = dayStore.weekReview(weekOf: monday) ?? ""
            todayText = dayStore.fazit(onDay: Date()) ?? ""
        }
    }

    private var title: String {
        let week = calendar.component(.weekOfYear, from: monday)
        return loc("Wochenrückblick · KW \(week)", "Weekly review · week \(week)")
    }

    private func comparisonTile(_ title: String, _ now: TimeInterval, _ before: TimeInterval, higherIsBetter: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            StatTile(title: title, value: TimeFormatting.wording(seconds: now))
            if before > 0 || now > 0 {
                let delta = now - before
                let good = higherIsBetter ? delta >= 0 : delta <= 0
                Text((delta >= 0 ? "+" : "−") + TimeFormatting.wording(seconds: abs(delta)) + loc(" zur Vorwoche", " vs last week"))
                    .font(.caption2)
                    .foregroundStyle(delta == 0 ? Color.secondary : (good ? Color.green : Color.orange))
            }
        }
    }

    @ViewBuilder
    private var dailyReviews: some View {
        let items = days.compactMap { day in dayStore.fazit(onDay: day).map { (day, $0) } }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(loc("Deine Tagesfazite", "Your daily reviews")).font(.caption).foregroundStyle(.secondary)
                ForEach(items, id: \.0) { day, text in
                    HStack(alignment: .top, spacing: 8) {
                        Text(weekdayShort(day)).foregroundStyle(.secondary).frame(width: 24, alignment: .leading)
                        Text(text).lineLimit(3)
                    }
                    .font(.caption)
                }
            }
        }
    }

    private func editor(_ title: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            NotesEditor(text: text, font: .body, placeholder: placeholder)
                .frame(height: 80)
        }
    }

    private func weekdayShort(_ day: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = l10nLocale
        formatter.dateFormat = "EEEEEE"
        return formatter.string(from: day)
    }

    /// Per-day attribution folded into one total (settled gaps count as
    /// Ablenkung) — same rule as the statistics.
    static func attributedTotals(
        _ days: [Date], dayStore: DayStore, preferences: Preferences, calendar: Calendar
    ) -> (totals: [String: TimeInterval], untracked: TimeInterval) {
        var totals: [String: TimeInterval] = [:]
        var untracked: TimeInterval = 0
        let now = Date()
        for day in days where day <= now {
            let shown = dayStore.shown(day, preferences)
            let result = DayAttribution.totals(
                day: shown.day, entries: dayStore.entries(onDay: day), now: now,
                calendar: shown.calendar, distractionLabelID: "no-focus",
                isAbsent: AbsenceRules.isAbsent(day: day, in: preferences.absences, calendar: calendar)
            )
            for (id, seconds) in result.totals { totals[id, default: 0] += seconds }
            untracked += result.untracked
        }
        return (totals, untracked)
    }
}
