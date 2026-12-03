import SwiftUI
import TwentyCore

/// Statistics → Activity: what actually ran on this Mac, Timer-style.
/// Day or ISO week; zoomable timeline under what was logged; apps,
/// promoted websites and browsers (with their other websites) as rows
/// with 7-day sparklines; clicking a row highlights it on the timeline.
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
    @State private var selected: String?
    @State private var expanded: Set<String> = []
    @State private var window = TimelineWindow.full
    @State private var pinchBase: CGFloat = 1
    @State private var lastDrag: CGFloat = 0
    @State private var timelineWidth: CGFloat = 420
    // Computed once per load — the body runs on every zoom/pan frame.
    @State private var rows: [ActivityRows.Row] = []
    @State private var colors = ActivityColors(ranked: [])
    @State private var spark: [Date: [String: TimeInterval]] = [:]
    @State private var activeTotal: TimeInterval = 0
    @State private var activeByDay: [Date: TimeInterval] = [:]
    @State private var promoted: [String] = []
    @State private var labelsByID: [String: TrackLabel] = [:]

    private static let listLimit = 14

    private var days: [Date] {
        weekMode
            ? StatsMath.weekDays(containing: anchorDay, calendar: calendar)
            : [calendar.startOfDay(for: anchorDay)]
    }

    /// The seven days each sparkline covers: the shown week, or the seven
    /// days ending with the shown day.
    private var sparkDays: [Date] {
        if weekMode { return days }
        let end = calendar.startOfDay(for: anchorDay)
        return (0..<7).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: end) }
    }

    private var period: DateInterval {
        let start = days.first ?? calendar.startOfDay(for: anchorDay)
        let last = days.last ?? start
        let end = calendar.date(byAdding: .day, value: 1, to: last) ?? last
        return DateInterval(start: start, end: end)
    }


    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                tiles
                timelineSection
                rowList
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

    // MARK: - Header and tiles

    private var header: some View {
        HStack(spacing: 8) {
            Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                .buttonStyle(.borderless)
            Text(title).font(.headline)
            Button { shift(1) } label: { Image(systemName: "chevron.right") }
                .buttonStyle(.borderless)
                .disabled(period.contains(Date()))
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
        let active = activeTotal
        let activeDays = days.filter { !(segmentsByDay[$0] ?? []).isEmpty }.count
        return HStack(spacing: 8) {
            StatTile(title: loc("Am Mac", "At the Mac"), value: TimeFormatting.wording(seconds: active))
            if weekMode {
                StatTile(
                    title: loc("Ø pro Tag", "Ø per day"),
                    value: activeDays > 0 ? TimeFormatting.wording(seconds: active / Double(activeDays)) : "–"
                )
            }
            StatTile(title: loc("Meiste Zeit", "Most time"), value: rows.first?.name ?? "–")
        }
    }

    // MARK: - Timeline (zoom: pinch, double-click, magnifier; drag pans)

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            zoomBar
            Group {
                if weekMode { weekRows } else { dayComparison }
            }
            .contentShape(Rectangle())
            .gesture(zoomGestures)
            .background(GeometryReader { geo in
                // Week rows lose the day label (32 pt) and total (86 pt) columns.
                let width = max(geo.size.width - (weekMode ? 118 : 0), 1)
                Color.clear
                    .onAppear { timelineWidth = width }
                    .onChange(of: width) { timelineWidth = $0 }
            })
        }
    }

    private var zoomBar: some View {
        HStack(spacing: 8) {
            if let selected, let row = rows.first(where: { $0.id == selected }) {
                Label(row.name, systemImage: "scope").font(.caption).foregroundStyle(.secondary)
                Button(loc("Alle zeigen", "Show all")) { self.selected = nil }
                    .buttonStyle(.link).font(.caption)
            }
            Spacer()
            if !window.isFull {
                Button(loc("Ganzer Tag", "Whole day")) { window = .full }.font(.caption)
            }
            Button { window.zoom(by: 0.5) } label: { Image(systemName: "minus.magnifyingglass") }
                .disabled(window.isFull)
            Button { window.zoom(by: 2) } label: { Image(systemName: "plus.magnifyingglass") }
                .disabled(window.span <= TimelineWindow.minSpan + 1e-9)
        }
        .buttonStyle(.borderless)
        .help(loc(
            "Zoomen: Pinch, Doppelklick oder Lupe · Verschieben: ziehen",
            "Zoom: pinch, double-click or magnifier · Pan: drag"
        ))
    }

    private var zoomGestures: some Gesture {
        let pinch = MagnificationGesture()
            .onChanged { value in
                window.zoom(by: Double(value / pinchBase))
                pinchBase = value
            }
            .onEnded { _ in pinchBase = 1 }
        let pan = DragGesture(minimumDistance: 4)
            .onChanged { value in
                let delta = value.translation.width - lastDrag
                window.pan(by: -Double(delta / timelineWidth))
                lastDrag = value.translation.width
            }
            .onEnded { _ in lastDrag = 0 }
        let doubleClick = SpatialTapGesture(count: 2)
            .onEnded { value in window.zoom(by: 2, around: Double(value.location.x / timelineWidth)) }
        return pinch.simultaneously(with: pan).simultaneously(with: doubleClick)
    }

    private var dayComparison: some View {
        let day = days[0]
        return VStack(alignment: .leading, spacing: 6) {
            Text(loc("Eingetragen", "Logged")).font(.caption).foregroundStyle(.secondary)
            DayStripView(
                day: calendar.startOfDay(for: day), entries: entriesByDay[day] ?? [], labelsByID: labelsByID,
                calendar: calendar, now: Date(), height: 16
            )
            .opacity(window.isFull ? 1 : 0.35)
            Text(loc("Am Mac", "At the Mac")).font(.caption).foregroundStyle(.secondary).padding(.top, 4)
            strip(day, height: 22)
            HourAxis(window: window)
        }
    }

    private var weekRows: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(days, id: \.self) { day in
                HStack(spacing: 8) {
                    Button {
                        anchorDay = day
                        weekMode = false
                    } label: {
                        Text(weekdayShort(day)).font(.caption).foregroundStyle(.secondary)
                            .frame(width: 24, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .help(loc("Diesen Tag öffnen", "Open this day"))
                    strip(day, height: 13)
                    Text(TimeFormatting.wording(seconds: activeByDay[day] ?? 0))
                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                    .frame(width: 78, alignment: .trailing)
                }
            }
            HourAxis(window: window).padding(.leading, 32).padding(.trailing, 86)
        }
    }

    private func strip(_ day: Date, height: CGFloat) -> some View {
        let promoted = self.promoted
        return ActivityStripView(
            day: calendar.startOfDay(for: day), segments: segmentsByDay[day] ?? [], colors: colors,
            rowID: { ActivityRows.rowID(for: $0, promoted: promoted) },
            selected: selected, window: window, calendar: calendar, height: height
        )
    }

    // MARK: - Rows

    @ViewBuilder
    private var rowList: some View {
        let rows = self.rows
        let sum = rows.reduce(0) { $0 + $1.seconds }
        if rows.isEmpty {
            Text(loc("Für diesen Zeitraum ist keine Aktivität aufgezeichnet.", "No activity recorded for this period."))
                .font(.callout).foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(rows.prefix(Self.listLimit), id: \.id) { row in
                    ActivityRowView(
                        row: row, share: sum > 0 ? row.seconds / sum : 0, color: colors.color(for: row.id),
                        sparkline: sparkDays.map { spark[$0]?[row.id] ?? 0 },
                        isSelected: selected == row.id, dimmed: selected != nil && selected != row.id,
                        isExpanded: expanded.contains(row.id),
                        onSelect: { selected = selected == row.id ? nil : row.id },
                        onToggle: { toggleExpanded(row.id) }
                    )
                }
                if rows.count > Self.listLimit {
                    let rest = rows.dropFirst(Self.listLimit).reduce(0) { $0 + $1.seconds }
                    Text(loc("Sonstige", "Other") + " (\(rows.count - Self.listLimit)) · " + TimeFormatting.wording(seconds: rest))
                        .font(.caption).foregroundStyle(.secondary).padding(.leading, 22)
                }
            }
        }
    }


    private func toggleExpanded(_ id: String) {
        if expanded.contains(id) { expanded.remove(id) } else { expanded.insert(id) }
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
        for day in Set(days + sparkDays) {
            segments[day] = ActivityRows.inferringBrowsers(segmentsFor(day))
        }
        var entries: [Date: [Entry]] = [:]
        for day in days { entries[day] = dayStore.entries(onDay: day) }
        segmentsByDay = segments
        entriesByDay = entries
        let promoted = preferences.activitySites
        let shownSegments = days.flatMap { segments[$0] ?? [] }
        let built = ActivityRows.build(shownSegments, in: period, promoted: promoted)
        self.promoted = promoted
        rows = built
        colors = ActivityColors(ranked: built.prefix(ActivityColors.maxColored).map(\.id))
        activeTotal = ActivityMath.activeSeconds(shownSegments, in: period)
        activeByDay = Dictionary(uniqueKeysWithValues: days.map {
            ($0, ActivityMath.activeSeconds(segments[$0] ?? [], in: dayRange($0)))
        })
        spark = Dictionary(uniqueKeysWithValues: sparkDays.map {
            ($0, ActivityRows.secondsByRow(segments[$0] ?? [], in: dayRange($0), promoted: promoted))
        })
        labelsByID = Dictionary(preferences.labels.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }
}
