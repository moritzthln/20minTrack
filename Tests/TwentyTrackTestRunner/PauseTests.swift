import Foundation
import TwentyCore

func runPauseTests() {
    func withPrefs(_ body: (Preferences, UserDefaults) throws -> Void) rethrows {
        let suite = "20minTrack-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(Preferences(defaults: defaults), defaults)
    }
    let now = makeDate(2026, 12, 3, 10, 0)

    test("a pause ends on its own") {
        try withPrefs { prefs, _ in
            try expect(!prefs.isPaused(now: now), "not paused by default")
            prefs.pause(until: makeDate(2026, 12, 3, 11, 0), now: now)
            try expect(prefs.isPaused(now: now), "paused")
            try expect(!prefs.isPaused(now: makeDate(2026, 12, 3, 11, 0)), "expired")
        }
    }

    test("a pause never lasts longer than one week") {
        try withPrefs { prefs, _ in
            prefs.pause(until: makeDate(2027, 6, 1, 0, 0), now: now)
            try expectEqual(prefs.pausedUntil, now.addingTimeInterval(Preferences.maxPause))
        }
    }

    test("the old open-ended pause flag no longer pauses") {
        try withPrefs { prefs, defaults in
            defaults.set(true, forKey: "trackingPaused")
            try expect(!prefs.isPaused(now: now), "legacy flag ignored")
            try expect(!prefs.trackingPaused, "legacy flag ignored")
        }
    }

    test("trackingPaused toggles a one-week pause and resumes") {
        try withPrefs { prefs, _ in
            prefs.trackingPaused = true
            try expect(prefs.trackingPaused, "paused")
            let until = prefs.pausedUntil ?? .distantPast
            try expect(until.timeIntervalSinceNow > Preferences.maxPause - 60, "one week")
            prefs.trackingPaused = false
            try expectNil(prefs.pausedUntil)
        }
    }
}
