import Foundation
import TwentyCore

func runWeekReviewTests() {
    let evening = 1290
    // 2026-11-29 is a Sunday, 2026-11-30 a Monday.
    func due(_ now: Date, reviewed: Bool = false, hadEntries: Bool = true) -> Date? {
        WeekReview.dueWeek(
            now: now, calendar: testCalendar, eveningMinute: evening,
            hasReview: { _ in reviewed }, hasEntries: { _ in hadEntries }
        )
    }

    test("Sunday evening asks for this week") {
        try expectNil(due(makeDate(2026, 11, 29, 21, 29)))
        try expectEqual(due(makeDate(2026, 11, 29, 21, 30)), makeDate(2026, 11, 23, 0, 0))
        try expectNil(due(makeDate(2026, 11, 28, 22, 0)), "Saturday never")
    }

    test("a missed review is asked once more on Monday, until the evening") {
        try expectNil(due(makeDate(2026, 11, 30, 9, 29)))
        try expectEqual(due(makeDate(2026, 11, 30, 10, 0)), makeDate(2026, 11, 23, 0, 0))
        try expectNil(due(makeDate(2026, 11, 30, 21, 30)), "evening prompt takes over")
    }

    test("no review when written already or the week had no entries") {
        try expectNil(due(makeDate(2026, 11, 29, 22, 0), reviewed: true))
        try expectNil(due(makeDate(2026, 11, 30, 10, 0), hadEntries: false))
    }

    test("the week review is stored with the week and survives reload") {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = DayStore(directory: dir, calendar: testCalendar)
        let wednesday = makeDate(2026, 11, 25, 12, 0)
        try expectNil(store.weekReview(weekOf: wednesday))
        store.setWeekReview("  Good week.  ", weekOf: wednesday)
        let reloaded = DayStore(directory: dir, calendar: testCalendar)
        try expectEqual(reloaded.weekReview(weekOf: makeDate(2026, 11, 29, 20, 0)), "Good week.")
        try expect(reloaded.entries(onDay: makeDate(2026, 11, 23, 0, 0)).isEmpty, "no fake entries")
        store.setWeekReview("   ", weekOf: wednesday)
        try expectNil(store.weekReview(weekOf: wednesday), "empty clears")
    }
}
