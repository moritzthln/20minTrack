import Foundation

/// When the check-in window may ask. The grid stays 20 minutes; this only
/// decides how often and when the user is interrupted. Nothing is ever
/// filled in — a waiting span simply stays pending.
public enum PromptPolicy {
    public enum WaitReason: Equatable {
        case nothingPending, rhythm, away, outsideActiveHours
    }

    public enum Decision: Equatable {
        case prompt
        case wait(WaitReason)
    }

    public struct Input {
        public let pendingSeconds: TimeInterval
        public let everyMinutes: Int
        public let secondsSinceLastPrompt: TimeInterval?
        public let idleSeconds: TimeInterval
        public let skipWhenAway: Bool
        public let minuteOfDay: Int
        /// (start, end) minutes of day; end < start wraps past midnight.
        public let activeHours: (Int, Int)?

        public init(
            pendingSeconds: TimeInterval, everyMinutes: Int,
            secondsSinceLastPrompt: TimeInterval?, idleSeconds: TimeInterval,
            skipWhenAway: Bool, minuteOfDay: Int, activeHours: (Int, Int)?
        ) {
            self.pendingSeconds = pendingSeconds
            self.everyMinutes = everyMinutes
            self.secondsSinceLastPrompt = secondsSinceLastPrompt
            self.idleSeconds = idleSeconds
            self.skipWhenAway = skipWhenAway
            self.minuteOfDay = minuteOfDay
            self.activeHours = activeHours
        }
    }

    /// No keyboard/mouse input for this long = away from the Mac.
    public static let awayAfterSeconds: TimeInterval = 5 * 60
    /// Boundary timers fire a little late or early; don't skip a prompt over it.
    static let rhythmTolerance: TimeInterval = 90

    public static func decide(_ input: Input) -> Decision {
        guard input.pendingSeconds > 0 else { return .wait(.nothingPending) }
        if let hours = input.activeHours, !isWithin(input.minuteOfDay, hours) {
            return .wait(.outsideActiveHours)
        }
        if input.skipWhenAway, input.idleSeconds >= awayAfterSeconds {
            return .wait(.away)
        }
        let rhythm = TimeInterval(max(input.everyMinutes, 20) * 60) - rhythmTolerance
        guard input.pendingSeconds >= rhythm else { return .wait(.rhythm) }
        if let since = input.secondsSinceLastPrompt, since < rhythm {
            return .wait(.rhythm)
        }
        return .prompt
    }

    static func isWithin(_ minute: Int, _ hours: (Int, Int)) -> Bool {
        let (start, end) = hours
        if start == end { return true }
        return start < end ? (minute >= start && minute < end) : (minute >= start || minute < end)
    }
}

/// The span one check-in save covers: clamped to the pending range, or —
/// with "for the next 1 h / 2 h" — run on past its end, so the user is
/// not asked again for that time.
public enum CheckinSpan {
    public static func range(
        from: Date, to: Date?, pending: DateInterval, extendMinutes: Int
    ) -> DateInterval? {
        let start = min(max(from, pending.start), pending.end)
        let end: Date
        if extendMinutes > 0 {
            end = pending.end.addingTimeInterval(TimeInterval(extendMinutes * 60))
        } else {
            end = min(max(to ?? pending.end, pending.start), pending.end)
        }
        guard start < end else { return nil }
        return DateInterval(start: start, end: end)
    }
}

/// Figures for the Activity tab, from the recorded app/site segments.
public enum ActivityMath {
    /// Time at the Mac: the union of all segments within `range`.
    public static func activeSeconds(_ segments: [AppUsageSegment], in range: DateInterval) -> TimeInterval {
        let clipped = segments.compactMap { segment -> (Date, Date)? in
            let start = max(segment.start, range.start)
            let end = min(segment.end, range.end)
            return start < end ? (start, end) : nil
        }.sorted { $0.0 < $1.0 }
        var total: TimeInterval = 0
        var current: (Date, Date)?
        for piece in clipped {
            if let open = current, piece.0 <= open.1 {
                current = (open.0, max(open.1, piece.1))
            } else {
                if let open = current { total += open.1.timeIntervalSince(open.0) }
                current = piece
            }
        }
        if let open = current { total += open.1.timeIntervalSince(open.0) }
        return total
    }

    /// The `limit` most-used bundle ids in `range`, most used first.
    public static func topBundleIDs(_ segments: [AppUsageSegment], in range: DateInterval, limit: Int) -> [String] {
        AppUsageMath.totals(segments: segments, in: range).prefix(limit).map(\.bundleID)
    }
}
