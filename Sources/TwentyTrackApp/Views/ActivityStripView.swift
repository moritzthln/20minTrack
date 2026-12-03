import SwiftUI
import TwentyCore

/// Colors for the Activity tab: the top apps of the shown period get a
/// fixed color by rank, everything else is gray.
struct ActivityColors {
    let ranked: [String]

    private static let palette: [Color] = [.blue, .purple, .pink, .orange, .teal, .green, .yellow, .indigo]

    func color(for bundleID: String) -> Color {
        guard let rank = ranked.firstIndex(of: bundleID), rank < Self.palette.count else {
            return Color.gray.opacity(0.55)
        }
        return Self.palette[rank]
    }

    static let maxColored = palette.count
}

/// One day 00:00–24:00 as a bar: every recorded app/site segment where it
/// happened, gaps = not at the Mac. Hover shows app and time.
struct ActivityStripView: View {
    let day: Date
    let segments: [AppUsageSegment]
    let colors: ActivityColors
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

    private func x(for date: Date, width: CGFloat) -> CGFloat {
        CGFloat(date.timeIntervalSince(range.start) / range.duration) * width
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let base = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 3)
        context.fill(base, with: .color(LabelPalette.untracked))
        for segment in segments {
            let start = max(segment.start, range.start)
            let end = min(segment.end, range.end)
            guard start < end else { continue }
            let minX = x(for: start, width: size.width)
            let rect = CGRect(x: minX, y: 0, width: max(1, x(for: end, width: size.width) - minX), height: size.height)
            context.fill(Path(rect), with: .color(colors.color(for: segment.bundleID)))
        }
        if let hover {
            let start = x(for: max(hover.segment.start, range.start), width: size.width)
            let end = x(for: min(hover.segment.end, range.end), width: size.width)
            let rect = CGRect(x: start - 1, y: -1, width: max(3, end - start + 2), height: size.height + 2)
            context.stroke(Path(roundedRect: rect, cornerRadius: 2), with: .color(.primary.opacity(0.9)), lineWidth: 1.25)
        }
        if let nowX = nowFraction.map({ $0 * size.width }) {
            context.fill(Path(CGRect(x: nowX - 0.75, y: -1, width: 1.5, height: size.height + 2)), with: .color(.primary.opacity(0.7)))
        }
    }

    private var nowFraction: CGFloat? {
        let now = Date()
        guard range.contains(now) else { return nil }
        return CGFloat(now.timeIntervalSince(range.start) / range.duration)
    }

    private func segment(at xPos: CGFloat, width: CGFloat) -> AppUsageSegment? {
        guard width > 0 else { return nil }
        let date = range.start.addingTimeInterval(Double(xPos / width) * range.duration)
        // Short segments are hard to hit: accept the nearest within 3 pt.
        let slack = range.duration * Double(3 / width)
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

/// "0 · 6 · 12 · 18 · 24" under a day bar.
struct HourAxis: View {
    var body: some View {
        HStack {
            ForEach([0, 6, 12, 18, 24], id: \.self) { hour in
                Text("\(hour)")
                if hour < 24 { Spacer() }
            }
        }
        .font(.caption2)
        .foregroundStyle(.tertiary)
    }
}
