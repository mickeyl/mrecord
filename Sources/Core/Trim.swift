/// The part of a movie to keep, in seconds.
public struct Trim: Equatable, Sendable {
    private static let shortest = 0.1

    public let duration: Double
    public private(set) var start = 0.0
    public private(set) var end: Double

    public init(duration: Double) {
        self.duration = max(0, duration)
        end = self.duration
    }

    public var length: Double { end - start }
    public var isActive: Bool { start > 0 || end < duration }

    private var gap: Double { min(Self.shortest, duration) }

    public mutating func move(start time: Double) { start = min(max(0, time), end - gap) }
    public mutating func move(end time: Double) { end = max(min(duration, time), start + gap) }
}
