import Foundation
import TwentyCore

func runReviewFixTests() {
    func tempStore() -> (AppUsageStore, URL) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return (AppUsageStore(directory: dir, calendar: testCalendar), dir)
    }

    test("the browser of a website survives saving and loading") {
        let (store, dir) = tempStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        store.upsert(AppUsageSegment(
            bundleID: "site:netflix.com", name: "netflix.com",
            start: makeDate(2026, 12, 3, 9, 0), end: makeDate(2026, 12, 3, 9, 30),
            browserBundleID: "com.google.Chrome"
        ))
        try expectEqual(store.segments(onDay: makeDate(2026, 12, 3, 0, 0)).first?.browserBundleID, "com.google.Chrome")
    }

    test("a segment shortened back before midnight leaves no piece in the next day") {
        let (store, dir) = tempStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let id = UUID()
        let start = makeDate(2026, 12, 3, 23, 50)
        store.upsert(AppUsageSegment(id: id, bundleID: "a", name: "a", start: start, end: makeDate(2026, 12, 4, 0, 5)))
        store.upsert(AppUsageSegment(id: id, bundleID: "a", name: "a", start: start, end: makeDate(2026, 12, 3, 23, 55)))
        try expect(store.segments(onDay: makeDate(2026, 12, 4, 0, 0)).isEmpty, "phantom piece removed")
        try expectEqual(store.segments(onDay: makeDate(2026, 12, 3, 0, 0)).first?.end, makeDate(2026, 12, 3, 23, 55))
    }

    test("browser guessing only borrows a browser that was in front within 10 minutes") {
        func seg(_ id: String, _ s: (Int, Int), _ e: (Int, Int), browser: String? = nil) -> AppUsageSegment {
            AppUsageSegment(bundleID: id, name: id, start: makeDate(2026, 12, 3, s.0, s.1),
                            end: makeDate(2026, 12, 3, e.0, e.1), browserBundleID: browser)
        }
        let fixed = ActivityRows.inferringBrowsers([
            seg("site:a.com", (8, 50), (8, 51), browser: "com.apple.Safari"),
            seg("site:b.com", (15, 0), (15, 30)),
            seg("site:c.com", (8, 55), (8, 58)),
        ])
        try expectNil(fixed[1].browserBundleID, "hours away — stays unassigned")
        try expectEqual(fixed[2].browserBundleID, "com.apple.Safari")
    }

    test("weekly review window: Sunday from the evening time, Monday 09:30 until the evening") {
        let evening = 1290
        try expect(WeekReview.isInWindow(now: makeDate(2026, 11, 29, 22, 0), calendar: testCalendar, eveningMinute: evening), "Sunday evening")
        try expect(!WeekReview.isInWindow(now: makeDate(2026, 11, 29, 10, 0), calendar: testCalendar, eveningMinute: evening), "Sunday morning")
        try expect(WeekReview.isInWindow(now: makeDate(2026, 11, 30, 10, 0), calendar: testCalendar, eveningMinute: evening), "Monday")
        try expect(!WeekReview.isInWindow(now: makeDate(2026, 12, 1, 10, 0), calendar: testCalendar, eveningMinute: evening), "Tuesday")
    }
}
