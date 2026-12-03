import Foundation
import TwentyCore

func runPromptPolicyTests() {
    func decide(
        pending: Double = 20, every: Int = 20, sinceLast: Double? = nil,
        idle: Double = 0, skipAway: Bool = false,
        minute: Int = 600, hours: (Int, Int)? = nil
    ) -> PromptPolicy.Decision {
        PromptPolicy.decide(.init(
            pendingSeconds: pending * 60, everyMinutes: every,
            secondsSinceLastPrompt: sinceLast.map { $0 * 60 },
            idleSeconds: idle * 60, skipWhenAway: skipAway,
            minuteOfDay: minute,
            activeHours: hours
        ))
    }

    test("default rhythm prompts at every boundary like before") {
        try expectEqual(decide(pending: 20), .prompt)
        try expectEqual(decide(pending: 40, sinceLast: 20), .prompt)
        try expectEqual(decide(pending: 0), .wait(.nothingPending))
    }

    test("a longer rhythm waits until enough time has piled up") {
        try expectEqual(decide(pending: 20, every: 60), .wait(.rhythm))
        try expectEqual(decide(pending: 40, every: 60), .wait(.rhythm))
        try expectEqual(decide(pending: 60, every: 60), .prompt)
    }

    test("after a prompt (e.g. Later) the next one waits a full rhythm") {
        try expectEqual(decide(pending: 80, every: 60, sinceLast: 20), .wait(.rhythm))
        try expectEqual(decide(pending: 120, every: 60, sinceLast: 60), .prompt)
        try expectEqual(decide(pending: 40, every: 20, sinceLast: 19), .prompt, "boundary jitter tolerated")
    }

    test("away: no prompt while idle, prompt as soon as input returns") {
        try expectEqual(decide(pending: 80, idle: 6, skipAway: true), .wait(.away))
        try expectEqual(decide(pending: 80, idle: 6, skipAway: false), .prompt, "off = old behavior")
        try expectEqual(decide(pending: 80, idle: 0.2, skipAway: true), .prompt)
    }

    test("active hours: silent outside, also across midnight") {
        try expectEqual(decide(minute: 7 * 60 + 59, hours: (480, 1320)), .wait(.outsideActiveHours))
        try expectEqual(decide(minute: 8 * 60, hours: (480, 1320)), .prompt)
        try expectEqual(decide(minute: 22 * 60, hours: (480, 1320)), .wait(.outsideActiveHours))
        try expectEqual(decide(minute: 23 * 60, hours: (1320, 120)), .prompt, "22:00–02:00 wraps")
        try expectEqual(decide(minute: 3 * 60, hours: (1320, 120)), .wait(.outsideActiveHours))
    }

    test("extend: 'for the next 2 h' runs past the pending end, never before it") {
        let pending = DateInterval(start: makeDate(2026, 12, 3, 9, 0), end: makeDate(2026, 12, 3, 10, 0))
        let plain = CheckinSpan.range(from: makeDate(2026, 12, 3, 8, 0), to: nil, pending: pending, extendMinutes: 0)
        try expectEqual(plain, pending, "clamped to pending")
        let extended = CheckinSpan.range(from: pending.start, to: nil, pending: pending, extendMinutes: 120)
        try expectEqual(extended?.end, makeDate(2026, 12, 3, 12, 0))
        let partial = CheckinSpan.range(
            from: pending.start, to: makeDate(2026, 12, 3, 9, 40), pending: pending, extendMinutes: 0
        )
        try expectEqual(partial?.end, makeDate(2026, 12, 3, 9, 40))
    }
}

func runActivityMathTests() {
    func seg(_ id: String, _ s: (Int, Int), _ e: (Int, Int)) -> AppUsageSegment {
        AppUsageSegment(
            bundleID: id, name: id,
            start: makeDate(2026, 12, 3, s.0, s.1), end: makeDate(2026, 12, 3, e.0, e.1)
        )
    }
    let range = DateInterval(start: makeDate(2026, 12, 3, 0, 0), end: makeDate(2026, 12, 4, 0, 0))

    test("active time is the union of segments, overlaps counted once") {
        let segments = [seg("a", (9, 0), (10, 0)), seg("b", (9, 30), (10, 30)), seg("c", (12, 0), (12, 15))]
        try expectEqual(ActivityMath.activeSeconds(segments, in: range), 105 * 60)
    }

    test("active time clips to the range") {
        let clipped = DateInterval(start: makeDate(2026, 12, 3, 9, 30), end: makeDate(2026, 12, 3, 9, 45))
        try expectEqual(ActivityMath.activeSeconds([seg("a", (9, 0), (10, 0))], in: clipped), 15 * 60)
    }

    test("top apps keep their rank order, the rest folds into one bucket") {
        let segments = [seg("a", (9, 0), (11, 0)), seg("b", (11, 0), (12, 0)), seg("c", (12, 0), (12, 30))]
        let top = ActivityMath.topBundleIDs(segments, in: range, limit: 2)
        try expectEqual(top, ["a", "b"])
    }
}

func runPromptPreferencesTests() {
    test("relaxed-prompt settings default to today's behavior and roundtrip") {
        let suite = "20minTrack-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let prefs = Preferences(defaults: defaults)
        try expectEqual(prefs.promptEveryMinutes, 20)
        try expect(!prefs.skipPromptWhenAway, "off by default")
        try expect(prefs.suggestFromActivity, "on by default")
        try expect(!prefs.activeHoursEnabled, "off by default")
        try expectEqual(prefs.activeHoursStart, 480)
        try expectEqual(prefs.activeHoursEnd, 1320)
        prefs.promptEveryMinutes = 60
        prefs.skipPromptWhenAway = true
        prefs.activeHoursStart = 420
        try expectEqual(prefs.promptEveryMinutes, 60)
        try expect(prefs.skipPromptWhenAway, "set")
        try expectEqual(prefs.activeHoursStart, 420)
        prefs.promptEveryMinutes = 7
        try expectEqual(prefs.promptEveryMinutes, 20, "unknown rhythm falls back")
    }
}
