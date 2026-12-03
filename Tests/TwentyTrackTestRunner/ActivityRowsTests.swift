import Foundation
import TwentyCore

func runActivityRowsTests() {
    func seg(_ id: String, _ s: (Int, Int), _ e: (Int, Int), browser: String? = nil) -> AppUsageSegment {
        let name = id.hasPrefix("site:") ? String(id.dropFirst(5)) : id
        return AppUsageSegment(
            bundleID: id, name: name,
            start: makeDate(2026, 12, 3, s.0, s.1), end: makeDate(2026, 12, 3, e.0, e.1),
            browserBundleID: browser
        )
    }
    let range = DateInterval(start: makeDate(2026, 12, 3, 0, 0), end: makeDate(2026, 12, 4, 0, 0))
    let chrome = "com.google.Chrome"
    let segments = [
        seg("com.apple.dt.Xcode", (9, 0), (11, 0)),
        seg(chrome, (11, 0), (11, 10)),
        seg("site:github.com", (11, 10), (11, 40), browser: chrome),
        seg("site:m.youtube.com", (12, 0), (12, 30), browser: chrome),
        seg("site:youtube.com", (13, 0), (13, 20), browser: "com.apple.Safari"),
        seg("site:docs.google.com", (14, 0), (14, 15)),
    ]
    let promoted = ["youtube.com", "instagram.com"]

    test("promoted websites become one row across browsers, subdomains included") {
        let rows = ActivityRows.build(segments, in: range, promoted: promoted)
        let youtube = rows.first { $0.id == "site:youtube.com" }
        try expectEqual(youtube?.seconds, 50 * 60)
        try expectEqual(youtube?.kind, .site)
        try expect(!rows.contains { $0.id == "site:instagram.com" }, "no row without time")
    }

    test("a browser row is its own time plus its other websites, listed below it") {
        let rows = ActivityRows.build(segments, in: range, promoted: promoted)
        let chromeRow = rows.first { $0.id == chrome }
        try expectEqual(chromeRow?.kind, .browser)
        let safariRow = rows.first { $0.id == "com.apple.Safari" }
        try expectNil(safariRow, "Safari only had a promoted site — no row left")
        let onlySites = ActivityRows.build(
            [seg("site:github.com", (9, 0), (9, 30), browser: chrome)], in: range, promoted: promoted
        )
        try expectEqual(onlySites.first?.name, "Google Chrome", "named even without own segments")
        try expectEqual(chromeRow?.seconds, 40 * 60, "10 min browser + 30 min github, youtube left out")
        let chromeDomains: [String] = chromeRow?.domains.map { $0.domain } ?? []
        try expectEqual(chromeDomains, ["github.com"])
        try expectEqual(rows.first?.id, "com.apple.dt.Xcode", "sorted by time")
    }

    test("websites recorded without a browser gather in one browser row") {
        let rows = ActivityRows.build(segments, in: range, promoted: promoted)
        let unknown = rows.first { $0.id == ActivityRows.unknownBrowserID }
        try expectEqual(unknown?.seconds, 15 * 60)
        let firstDomain: String? = unknown?.domains.first?.domain
        try expectEqual(firstDomain, "docs.google.com")
    }

    test("each segment maps to the row it is counted in — drill-down and sparklines") {
        try expectEqual(ActivityRows.rowID(for: segments[3], promoted: promoted), "site:youtube.com")
        try expectEqual(ActivityRows.rowID(for: segments[2], promoted: promoted), chrome)
        try expectEqual(ActivityRows.rowID(for: segments[0], promoted: promoted), "com.apple.dt.Xcode")
        let perRow = ActivityRows.secondsByRow(segments, in: range, promoted: promoted)
        try expectEqual(perRow[chrome], 40 * 60)
    }

    test("promoted site list: defaults, URL cleanup, no duplicates") {
        let suite = "20minTrack-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let prefs = Preferences(defaults: defaults)
        try expectEqual(prefs.activitySites, ["instagram.com", "youtube.com"])
        prefs.activitySites = ["https://www.Reddit.com/r/swift", "reddit.com", "  ", "x.com"]
        try expectEqual(prefs.activitySites, ["reddit.com", "x.com"])
    }

    test("websites without a browser take the browser in front closest in time") {
        let mixed = [
            seg(chrome, (9, 0), (9, 10)),
            seg("site:netflix.com", (9, 10), (9, 40)),
            seg("site:x.com", (10, 0), (10, 5), browser: "com.apple.Safari"),
            seg("site:y.com", (10, 6), (10, 8)),
        ]
        let fixed = ActivityRows.inferringBrowsers(mixed)
        try expectEqual(fixed[1].browserBundleID, chrome, "right after Chrome")
        try expectEqual(fixed[3].browserBundleID, "com.apple.Safari", "closest is the Safari site")
        let lonely = ActivityRows.inferringBrowsers([seg("site:a.com", (9, 0), (9, 5))])
        try expectNil(lonely[0].browserBundleID, "no browser anywhere — stays unassigned")
    }

    test("old site segments without a browser still decode") {
        let json = #"[{"id":"A80F827D-7A1F-4FA8-8ADD-F072A05C4FCE","bundleID":"site:x.com","name":"x.com","start":0,"end":60}]"#
        let decoded = try JSONDecoder().decode([AppUsageSegment].self, from: Data(json.utf8))
        try expectNil(decoded[0].browserBundleID)
    }
}

func runTimelineWindowTests() {
    test("zoom keeps the point under the pointer, stops at 1 hour") {
        var window = TimelineWindow.full
        window.zoom(by: 2, around: 0.5)
        try expectEqual(window, TimelineWindow(lower: 0.25, upper: 0.75))
        window.zoom(by: 100)
        try expectEqual(window.span, TimelineWindow.minSpan, accuracy: 1e-9)
        window.zoom(by: 0.0001)
        try expect(window.isFull, "zooming out ends at the whole day")
    }

    test("pan never leaves the day") {
        var window = TimelineWindow(lower: 0.5, upper: 0.75)
        window.pan(by: 4)
        try expectEqual(window.upper, 1, accuracy: 1e-9)
        window.pan(by: -10)
        try expectEqual(window.lower, 0, accuracy: 1e-9)
        try expectEqual(window.span, 0.25, accuracy: 1e-9)
    }
}
