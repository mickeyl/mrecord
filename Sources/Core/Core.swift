import CoreGraphics
import Foundation

public let version = "1.0.0"
public let bundleID = "de.vanille-media.Bildfang"
public let portName = "de.vanille-media.Bildfang.control"
public enum Command: String, CaseIterable, Sendable {
    case area, screen, windows, stop, status, toggle
}

public enum Geometry {
    public static func crop(from start: CGPoint, to end: CGPoint, in bounds: CGRect) -> CGRect? {
        let rect = CGRect(
            x: min(start.x, end.x), y: min(start.y, end.y),
            width: abs(start.x - end.x), height: abs(start.y - end.y)
        ).integral.intersection(bounds)
        guard rect.width >= 16, rect.height >= 16 else { return nil }
        return rect
    }
}
