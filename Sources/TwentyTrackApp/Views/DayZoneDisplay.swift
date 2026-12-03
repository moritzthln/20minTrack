import Foundation
import TwentyCore

extension DayStore {
    /// A past day shown in the zone it was recorded in — so a Berlin day
    /// still reads 07:00–23:00 when the Mac is in Bangkok.
    func shown(_ day: Date, _ preferences: Preferences) -> (day: Date, calendar: Calendar) {
        displayDay(day, legacyZone: preferences.legacyZone)
    }
}
