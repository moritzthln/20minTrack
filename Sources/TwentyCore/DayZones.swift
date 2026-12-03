import Foundation

/// Which time zone each recorded day belongs to — "2026-11-20" was a
/// Berlin day even when viewed later from Bangkok. One small JSON map
/// (`zones.json`) next to the days/ and usage/ folders; the first zone
/// written for a day sticks.
public final class DayZones {
    private let url: URL
    private var map: [String: String]

    public init(directory: URL) {
        url = directory.appendingPathComponent("zones.json")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        map = (try? Data(contentsOf: url))
            .flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
    }

    public func zone(forKey key: String) -> TimeZone? {
        map[key].flatMap(TimeZone.init(identifier:))
    }

    /// Remembers `zone` for the day `key` unless one is recorded already.
    public func record(key: String, zone: TimeZone) {
        guard map[key] == nil else { return }
        map[key] = zone.identifier
        guard let data = try? JSONEncoder().encode(map) else { return }
        try? data.write(to: url, options: .atomic)
    }
}

/// Shows a calendar day in the zone it was recorded in.
public enum ZonedDay {
    /// `day` is a date on the base calendar; the result is that same
    /// calendar date's midnight in `zone`, with a calendar in that zone.
    /// nil or equal zone → unchanged.
    public static func resolve(
        _ day: Date, base: Calendar, zone: TimeZone?
    ) -> (day: Date, calendar: Calendar) {
        guard let zone, zone != base.timeZone else { return (base.startOfDay(for: day), base) }
        var zoned = base
        zoned.timeZone = zone
        let parts = base.dateComponents([.year, .month, .day], from: day)
        let start = zoned.date(from: parts) ?? base.startOfDay(for: day)
        return (start, zoned)
    }
}
