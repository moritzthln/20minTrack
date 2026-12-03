import Foundation
import TwentyCore

func runDayZoneTests() {
    var bangkok = Calendar(identifier: .gregorian)
    bangkok.timeZone = TimeZone(identifier: "Asia/Bangkok")!
    let berlin = TimeZone(identifier: "Europe/Berlin")!

    func tempDir() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    test("a Berlin day viewed from Bangkok spans Berlin midnight to midnight") {
        let bangkokDay = bangkok.date(from: DateComponents(year: 2026, month: 11, day: 20))!
        let shown = ZonedDay.resolve(bangkokDay, base: bangkok, zone: berlin)
        try expectEqual(shown.calendar.timeZone, berlin)
        try expectEqual(shown.day, makeDate(2026, 11, 20, 0, 0), "Berlin midnight (testCalendar is Berlin)")
        let same = ZonedDay.resolve(bangkokDay, base: bangkok, zone: nil)
        try expectEqual(same.day, bangkokDay, "no zone = unchanged")
        try expectEqual(same.calendar.timeZone, bangkok.timeZone)
    }

    test("writes record the zone of the day once; reads fall back to the legacy zone") {
        let root = tempDir()
        defer { try? FileManager.default.removeItem(at: root) }
        let zones = DayZones(directory: root)
        let store = DayStore(directory: root.appendingPathComponent("days"), calendar: testCalendar, zones: zones)
        let day = makeDate(2026, 11, 20, 0, 0)
        try expectNil(zones.zone(forKey: "2026-11-20"))
        store.insert(start: makeDate(2026, 11, 20, 9, 0), end: makeDate(2026, 11, 20, 10, 0), labelID: "x", text: "")
        try expectEqual(zones.zone(forKey: "2026-11-20"), berlin)
        zones.record(key: "2026-11-20", zone: bangkok.timeZone)
        try expectEqual(DayZones(directory: root).zone(forKey: "2026-11-20"), berlin, "first zone wins, persisted")
        let legacy = store.displayDay(makeDate(2026, 11, 19, 12, 0), legacyZone: bangkok.timeZone)
        try expectEqual(legacy.calendar.timeZone, bangkok.timeZone, "unrecorded day uses the legacy zone")
        try expectEqual(store.displayDay(day, legacyZone: bangkok.timeZone).calendar.timeZone, berlin)
    }
}
