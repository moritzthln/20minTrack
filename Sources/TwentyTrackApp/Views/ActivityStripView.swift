import SwiftUI
import TwentyCore

/// Colors for the Activity tab: the top rows of the shown period get a
/// fixed color by rank, everything else is gray.
struct ActivityColors {
    let ranked: [String]

    private static let palette: [Color] = [.blue, .purple, .pink, .orange, .teal, .green, .yellow, .indigo]

    func color(for rowID: String) -> Color {
        guard let rank = ranked.firstIndex(of: rowID), rank < Self.palette.count else {
            return Color.gray.opacity(0.55)
        }
        return Self.palette[rank]
    }

    static let maxColored = palette.count
}

/// One day as a bar: every recorded segment where it happened, gaps = not
/// at the Mac. Shows only the zoomed `window` of the day; with a selected
/// row, every other row fades. Hover shows app/site and time.
struct ActivityStripView: View {
    let day: Date
    let segments: [AppUsageSegment]
    let colors: ActivityColors
    let rowID: (AppUsageSegment) -> String
    var selected: String?
    var window: TimelineWindow = .full
    let calendar: Calendar
    var height: CGFloat = 18

    @State private var hover: (segment: AppUsageSegment, x: CGFloat)?

    private var range: DateInterval {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return DateInterval(start: start, end: end)
    }

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                draw(in: &context, size: size)
            }
            .onContinuousHover { phase in
                switch phase {
                case .active(let point):
                    hover = segment(at: point.x, width: geo.size.width).map { ($0, point.x) }
                case .ended:
                    hover = nil
                }
            }
            .overlay(alignment: .topLeading) { tooltip(width: geo.size.width) }
        }
        .frame(height: height)
    }

    private func fraction(of date: Date) -> Double {
        date.timeIntervalSince(range.start) / range.duration
    }

    private func x(for date: Date, width: CGFloat) -> CGFloat {
        CGFloat(window.position(of: fraction(of: date))) * width
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let base = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 3)
        context.fill(base, with: .color(LabelPalette.untracked))
        context.clip(to: base)
        for segment in segments {
            let minX = x(for: max(segment.start, range.start), width: size.width)
            let maxX = x(for: min(segment.end, range.end), width: size.width)
            guard maxX > 0, minX < size.width, maxX > minX else { continue }
            let id = rowID(segment)
            let faded = selected != nil && selected != id
            let rect = CGRect(x: minX, y: 0, width: max(1, maxX - minX), height: size.height)
            context.fill(Path(rect), with: .color(colors.color(for: id).opacity(faded ? 0.15 : 1)))
        }
        if let hover {
            let start = x(for: max(hover.segment.start, range.start), width: size.width)
            let end = x(for: min(hover.segment.end, range.end), width: size.width)
            let rect = CGRect(x: start - 1, y: -1, width: max(3, end - start + 2), height: size.height + 2)
            context.stroke(Path(roundedRect: rect, cornerRadius: 2), with: .color(.primary.opacity(0.9)), lineWidth: 1.25)
        }
        let now = Date()
        if range.contains(now) {
            let nowX = x(for: now, width: size.width)
            context.fill(Path(CGRect(x: nowX - 0.75, y: 0, width: 1.5, height: size.height)), with: .color(.primary.opacity(0.7)))
        }
    }

    private func segment(at xPos: CGFloat, width: CGFloat) -> AppUsageSegment? {
        guard width > 0 else { return nil }
        let dayFraction = window.lower + Double(xPos / width) * window.span
        let date = range.start.addingTimeInterval(dayFraction * range.duration)
        // Short segments are hard to hit: accept the nearest within 3 pt.
        let slack = range.duration * window.span * Double(3 / width)
        return segments.first { $0.start <= date && date < $0.end }
            ?? segments.first { $0.start.addingTimeInterval(-slack) <= date && date < $0.end.addingTimeInterval(slack) }
    }

    @ViewBuilder
    private func tooltip(width: CGFloat) -> some View {
        if let hover {
            let text = "\(hover.segment.name) · \(TimeFormatting.clock(hover.segment.start, calendar: calendar))–\(TimeFormatting.clock(hover.segment.end, calendar: calendar))"
            let labelWidth = min(width, CGFloat(text.count) * 6.2 + 16)
            Text(text)
                .font(.caption2.weight(.medium))
                .monospacedDigit()
                .lineLimit(1)
                .frame(width: labelWidth, height: 16)
                .background(Capsule().fill(Color(nsColor: .windowBackgroundColor)))
                .overlay(Capsule().stroke(Color.primary.opacity(0.25), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                .offset(x: min(max(hover.x - labelWidth / 2, 0), max(0, width - labelWidth)), y: -20)
                .allowsHitTesting(false)
        }
    }
}

/// Hour labels under a day bar for the visible window: every 6 h for the
/// whole day, finer when zoomed in.
struct HourAxis: View {
    var window: TimelineWindow = .full

    private var ticks: [Int] {
        let hours = window.span * 24
        let step = hours > 12 ? 6 : hours > 6 ? 2 : 1
        let first = Int(ceil(window.lower * 24))
        let last = Int(floor(window.upper * 24))
        return stride(from: first, through: last, by: 1).filter { $0 % step == 0 }
    }

    var body: some View {
        GeometryReader { geo in
            ForEach(ticks, id: \.self) { hour in
                Text("\(hour)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize()
                    .position(
                        x: min(max(CGFloat(window.position(of: Double(hour) / 24)) * geo.size.width, 6), geo.size.width - 6),
                        y: 6
                    )
            }
        }
        .frame(height: 12)
    }
}
