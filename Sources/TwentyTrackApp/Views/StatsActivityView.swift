import SwiftUI
import TwentyCore

/// Statistics → Activity: what actually ran on this Mac (apps and
/// websites), next to what was logged. Day or ISO week.
struct StatsActivityView: View {
    let dayStore: DayStore
    let preferences: Preferences
    let calendar: Calendar
    let segmentsFor: (Date) -> [AppUsageSegment]
    var startInWeekMode = false

    @State private var weekMode = false
    @State private var anchorDay = Date()
    @State private var segmentsByDay: [Date: [AppUsageSegment]] = [:]
    @State private var entriesByDay: [Date: [Entry]] = [:]

    private static let listLimit = 12

    private var days: [Date] {
        weekMode
            ? StatsMath.weekDays(containing: anchorDay, calendar: calendar)
            : [calendar.startOfDay(for: anchorDay)]
    }

    private var period: DateInterval {
        let start = days.first ?? calendar.startOfDay(for: anchorDay)
        let last = days.last ?? start
        let end = calendar.date(byAdding: .day, value: 1, to: last) ?? last
        return DateInterval(start: start, end: end)
    }

    private var allSegments: [AppUsageSegment] { days.flatMap { segmentsByDay[$0] ?? [] } }
    private var totals: [AppUsageTotal] { AppUsageMath.totals(segments: allSegments, in: period) }
    private var colors: ActivityColors {
        ActivityColors(ranked: totals.prefix(ActivityColors.maxColored).map(\.bundleID))
    }

    private var labelsByID: [String: TrackLabel] {
        Dictionary(preferences.labels.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                tiles
                if weekMode { weekRows } else { dayComparison }
                appList
                Text(loc(
                    "Aufgezeichnet wird, welche App vorne ist (und bei Safari, Chrome, Arc die Website). Nach 5 Minuten ohne Eingabe zählt nichts mehr. Alles bleibt lokal.",
                    "Recorded: which app is in front (and the website in Safari, Chrome, Arc). After 5 minutes without input nothing counts. Everything stays local."
                ))
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            weekMode = startInWeekMode
            load()
        }
        .onChange(of: weekMode) { _ in load() }
    }

    // MARK: - Sections

    private var header: some View {
        HStack(spacing: 8) {
            Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                .buttonStyle(.borderless)
            Text(title).font(.headline)
            Button { shift(1) } label: { Image(systemName: "chevron.right") }
                .buttonStyle(.borderless)
                .disabled(isCurrentPeriod)
            Spacer()
            Picker("", selection: $weekMode) {
                Text(loc("Tag", "Day")).tag(false)
                Text(loc("Woche", "Week")).tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
    }

    private var tiles: some View {
        let active = ActivityMath.activeSeconds(allSegments, in: period)
        let activeDays = days.filter { !(segmentsByDay[$0] ?? []).isEmpty }.count
        return HStack(spacing: 8) {
            StatTile(title: loc("Am Mac", "At the Mac"), value: TimeFormatting.wording(seconds: active))
            if weekMode {
                StatTile(
                    title: loc("Ø pro Tag", "Ø per day"),
                    value: activeDays > 0 ? TimeFormatting.wording(seconds: active / Double(activeDays)) : "–"
                )
            }
            StatTile(title: loc("Meiste Zeit", "Most time"), value: totals.first?.name ?? "–")
        }
    }

    private var dayComparison: some View {
        let day = days[0]
        return VStack(alignment: .leading, spacing: 6) {
            Text(loc("Eingetragen", "Logged")).font(.caption).foregroundStyle(.secondary)
            DayStripView(
                day: shown(day).day, entries: entriesByDay[day] ?? [], labelsByID: labelsByID,
                calendar: shown(day).calendar, now: Date(), height: 16
            )
            Text(loc("Am Mac", "At the Mac")).font(.caption).foregroundStyle(.secondary)
                .padding(.top, 4)
            ActivityStripView(
                day: shown(day).day, segments: segmentsByDay[day] ?? [], colors: colors, calendar: shown(day).calendar
            )
            HourAxis()
        }
    }

    private var weekRows: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(days, id: \.self) { day in
                HStack(spacing: 8) {
                    Text(weekdayShort(day))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 24, alignment: .leading)
                    ActivityStripView(
                        day: shown(day).day, segments: segmentsByDay[day] ?? [], colors: colors,
                        calendar: shown(day).calendar, height: 13
                    )
                    Text(TimeFormatting.wording(seconds: ActivityMath.activeSeconds(
                        segmentsByDay[day] ?? [], in: dayRange(day)
                    )))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 78, alignment: .trailing)
                }
            }
            HourAxis().padding(.leading, 32).padding(.trailing, 86)
        }
    }

    @ViewBuilder
    private var appList: some View {
        let sum = totals.reduce(0) { $0 + $1.seconds }
        if totals.isEmpty {
            Text(loc("Für diesen Zeitraum ist keine Aktivität aufgezeichnet.", "No activity recorded for this period."))
                .font(.callout)
                .foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(totals.prefix(Self.listLimit), id: \.bundleID) { total in
                    ActivityRow(
                        name: total.name, seconds: total.seconds,
                        share: sum > 0 ? total.seconds / sum : 0,
                        color: colors.color(for: total.bundleID)
                    )
                }
                if totals.count > Self.listLimit {
                    let rest = totals.dropFirst(Self.listLimit).reduce(0) { $0 + $1.seconds }
                    ActivityRow(
                        name: loc("Sonstige (\(totals.count - Self.listLimit))", "Other (\(totals.count - Self.listLimit))"),
                        seconds: rest, share: sum > 0 ? rest / sum : 0, color: Color.gray.opacity(0.55)
                    )
                }
            }
        }
    }

    // MARK: - Helpers

    private var title: String {
        let formatter = DateFormatter()
        formatter.locale = l10nLocale
        formatter.calendar = calendar
        if weekMode {
            let week = calendar.component(.weekOfYear, from: days[0])
            formatter.dateFormat = loc("d. MMM", "MMM d")
            return loc("KW", "Week") + " \(week) · \(formatter.string(from: days[0])) – \(formatter.string(from: days[days.count - 1]))"
        }
        if calendar.isDateInToday(days[0]) { return loc("Heute", "Today") }
        if calendar.isDateInYesterday(days[0]) { return loc("Gestern", "Yesterday") }
        formatter.dateFormat = loc("EEE, d. MMMM", "EEE, MMMM d")
        return formatter.string(from: days[0])
    }

    /// The day in the zone it was recorded in (see DayZones).
    private func shown(_ day: Date) -> (day: Date, calendar: Calendar) { dayStore.shown(day, preferences) }

    private var isCurrentPeriod: Bool { period.contains(Date()) }

    private func dayRange(_ day: Date) -> DateInterval {
        let start = calendar.startOfDay(for: day)
        return DateInterval(start: start, end: calendar.date(byAdding: .day, value: 1, to: start) ?? start)
    }

    private func weekdayShort(_ day: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = l10nLocale
        formatter.dateFormat = "EEEEEE"
        return formatter.string(from: day)
    }

    private func shift(_ step: Int) {
        anchorDay = calendar.date(byAdding: .day, value: step * (weekMode ? 7 : 1), to: anchorDay) ?? anchorDay
        load()
    }

    private func load() {
        var segments: [Date: [AppUsageSegment]] = [:]
        var entries: [Date: [Entry]] = [:]
        for day in days {
            segments[day] = segmentsFor(day)
            entries[day] = dayStore.entries(onDay: day)
        }
        segmentsByDay = segments
        entriesByDay = entries
    }
}

/// One app/site: color dot, name, proportional bar, "2 h 10 min · 34 %".
private struct ActivityRow: View {
    let name: String
    let seconds: TimeInterval
    let share: Double
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(name).font(.callout).lineLimit(1).frame(width: 150, alignment: .leading)
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 3)
                    .fill(color.opacity(0.7))
                    .frame(width: max(2, geo.size.width * share))
            }
            .frame(height: 8)
            Text("\(seconds < 60 ? "< 1 min" : TimeFormatting.wording(seconds: seconds)) · \(Int((share * 100).rounded())) %")
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 120, alignment: .trailing)
        }
    }
}
