import CoreGraphics

/// Seconds since the last keyboard/mouse/trackpad input in this session.
enum IdleClock {
    static func seconds() -> Double {
        guard let anyInput = CGEventType(rawValue: UInt32.max) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }
}
