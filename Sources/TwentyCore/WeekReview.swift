import Foundation

/// When the weekly review window asks: Sunday from the evening prompt
/// time for this week; if that was missed, once more on Monday from
/// 09:30 until the evening prompt takes over. Weeks without entries and
/// weeks already reviewed never ask.
public enum WeekReview {
    /// Whether now is inside a review window (Sunday from the evening time,
    /// Monday from 09:30 until the evening time) — outside it nil is not final.
    public static func isInWindow(now: Date, calendar: Calendar, eveningMinute: Int) -> Bool {
        let minute = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        switch calendar.component(.weekday, from: now) {
        case 1: return minute >= eveningMinute
        case 2: return minute >= FazitCatchup.startMinute && minute < eveningMinute
        default: return false
        }
    }

    /// The Monday of the week to review now, or nil.
    public static func dueWeek(
        now: Date, calendar: Calendar, eveningMinute: Int,
        hasReview: (Date) -> Bool, hasEntries: (Date) -> Bool
    ) -> Date? {
        let minute = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        let weekday = calendar.component(.weekday, from: now)  // 1 = Sunday, 2 = Monday
        let week: Date?
        switch weekday {
        case 1 where minute >= eveningMinute:
            week = StatsMath.weekDays(containing: now, calendar: calendar).first
        case 2 where minute >= FazitCatchup.startMinute && minute < eveningMinute:
            week = calendar.date(byAdding: .day, value: -7, to: calendar.startOfDay(for: now))
        default:
            week = nil
        }
        guard let week, !hasReview(week), hasEntries(week) else { return nil }
        return week
    }
}
