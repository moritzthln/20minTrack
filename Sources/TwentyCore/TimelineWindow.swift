import Foundation

/// The visible part of a 0–24 h timeline as fractions of the day: zoom
/// around a point, pan, never past the edges, never closer than 1 hour.
public struct TimelineWindow: Equatable {
    public private(set) var lower: Double
    public private(set) var upper: Double

    public static let full = TimelineWindow(lower: 0, upper: 1)
    public static let minSpan = 1.0 / 24

    public init(lower: Double, upper: Double) {
        self.lower = lower
        self.upper = upper
    }

    public var span: Double { upper - lower }
    public var isFull: Bool { span >= 0.999 }

    /// factor > 1 zooms in, keeping `anchor` (0…1 within the visible
    /// part) at the same place on screen.
    public mutating func zoom(by factor: Double, around anchor: Double = 0.5) {
        let newSpan = min(1, max(Self.minSpan, span / factor))
        let point = lower + span * min(max(anchor, 0), 1)
        set(lower: point - newSpan * anchor, span: newSpan)
    }

    /// delta as a fraction of the visible width (positive = later).
    public mutating func pan(by delta: Double) {
        set(lower: lower + delta * span, span: span)
    }

    /// Maps a day fraction to 0…1 of the visible width.
    public func position(of fraction: Double) -> Double { (fraction - lower) / span }

    private mutating func set(lower newLower: Double, span: Double) {
        lower = min(max(newLower, 0), 1 - span)
        upper = lower + span
    }
}
