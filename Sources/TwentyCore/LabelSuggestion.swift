import Foundation

/// Learns which label the user picks while which apps are in front, and
/// proposes it for a new span. A preselection only — the user still
/// confirms; nothing is saved on its own.
public enum LabelSuggestion {
    /// bundle id → label id → seconds logged with that label while the
    /// app was in front.
    public typealias History = [String: [String: TimeInterval]]

    public struct Suggestion: Equatable {
        public let labelID: String
        /// Name of the app/site that weighed most, for "because of …".
        public let becauseOf: String
    }

    /// An app needs this much logged history before it may vote.
    static let minAppHistory: TimeInterval = 30 * 60
    /// The span needs this much recorded usage to say anything.
    static let minUsage: TimeInterval = 5 * 60
    /// The winning label needs this share of all votes.
    static let minShare = 0.6

    public static func learn(entries: [Entry], segments: [AppUsageSegment]) -> History {
        var history: History = [:]
        for entry in entries {
            for segment in segments {
                let overlap = min(entry.end, segment.end).timeIntervalSince(max(entry.start, segment.start))
                guard overlap > 0 else { continue }
                history[segment.bundleID, default: [:]][entry.labelID, default: 0] += overlap
            }
        }
        return history
    }

    public static func suggest(
        _ history: History, usage: [AppUsageTotal], allowedLabelIDs: Set<String>
    ) -> Suggestion? {
        var scores: [String: Double] = [:]
        var topApp: [String: (name: String, weight: Double)] = [:]
        var total = 0.0
        var used: TimeInterval = 0
        for app in usage {
            used += app.seconds
            guard let labels = history[app.bundleID] else { continue }
            let appTotal = labels.values.reduce(0, +)
            guard appTotal >= minAppHistory else { continue }
            for (label, seconds) in labels {
                let weight = app.seconds * seconds / appTotal
                total += weight
                guard allowedLabelIDs.contains(label) else { continue }
                scores[label, default: 0] += weight
                if weight > (topApp[label]?.weight ?? 0) {
                    topApp[label] = (app.name, weight)
                }
            }
        }
        guard used >= minUsage, total > 0,
              let best = scores.max(by: { $0.value < $1.value }),
              best.value / total >= minShare,
              let reason = topApp[best.key] else { return nil }
        return Suggestion(labelID: best.key, becauseOf: reason.name)
    }
}
