import SwiftUI
import TwentyCore

/// One Activity row: color dot, name, share bar, 7-day sparkline, time and
/// share. Click selects it (the timeline highlights it); browser rows
/// fold out their other websites.
struct ActivityRowView: View {
    let row: ActivityRows.Row
    let share: Double
    let color: Color
    let sparkline: [TimeInterval]
    let isSelected: Bool
    let dimmed: Bool
    let isExpanded: Bool
    let onSelect: () -> Void
    let onToggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                disclosure
                Circle().fill(color).frame(width: 8, height: 8)
                Text(displayName).font(.callout).lineLimit(1).frame(width: 140, alignment: .leading)
                GeometryReader { geo in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color.opacity(0.7))
                        .frame(width: max(2, geo.size.width * share))
                }
                .frame(height: 8)
                SparklineView(values: sparkline, color: color)
                    .frame(width: 56, height: 16)
                    .help(loc("Letzte 7 Tage", "Last 7 days"))
                Text("\(duration(row.seconds)) · \(Int((share * 100).rounded())) %")
                    .font(.callout).monospacedDigit().foregroundStyle(.secondary)
                    .frame(width: 118, alignment: .trailing)
            }
            .padding(.vertical, 3)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 6).fill(isSelected ? color.opacity(0.14) : .clear))
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)
            .opacity(dimmed ? 0.45 : 1)
            if isExpanded {
                ForEach(row.domains, id: \.domain) { item in
                    HStack(spacing: 8) {
                        Text(item.domain).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        Spacer()
                        Text(duration(item.seconds)).font(.caption).monospacedDigit().foregroundStyle(.secondary)
                    }
                    .padding(.leading, 40)
                    .padding(.trailing, 4)
                }
            }
        }
    }

    @ViewBuilder
    private var disclosure: some View {
        if row.kind == .browser, !row.domains.isEmpty {
            Button(action: onToggle) {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 10)
            }
            .buttonStyle(.plain)
            .help(loc("Websites in diesem Browser", "Websites in this browser"))
        } else {
            Color.clear.frame(width: 10, height: 1)
        }
    }

    private var displayName: String {
        row.id == ActivityRows.unknownBrowserID ? loc("Browser (ohne Zuordnung)", "Browser (unassigned)") : row.name
    }

    private func duration(_ seconds: TimeInterval) -> String {
        seconds < 60 ? "< 1 min" : TimeFormatting.wording(seconds: seconds)
    }
}

/// Seven small bars, one per day, scaled to the highest day.
struct SparklineView: View {
    let values: [TimeInterval]
    let color: Color

    var body: some View {
        Canvas { context, size in
            let peak = max(values.max() ?? 0, 1)
            let count = max(values.count, 1)
            let slot = size.width / CGFloat(count)
            for (index, value) in values.enumerated() {
                let height = max(value > 0 ? 2 : 1, size.height * CGFloat(value / peak))
                let rect = CGRect(
                    x: CGFloat(index) * slot + 1, y: size.height - height,
                    width: max(1, slot - 2), height: height
                )
                context.fill(
                    Path(roundedRect: rect, cornerRadius: 1),
                    with: .color(value > 0 ? color.opacity(index == count - 1 ? 1 : 0.6) : Color.primary.opacity(0.12))
                )
            }
        }
    }
}
