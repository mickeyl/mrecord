import AppKit

enum Mark {
    static func image(recording: Bool, intensity: CGFloat = 1) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 20), flipped: false) { _ in
            NSColor.labelColor.setStroke()
            let corners = NSBezierPath()
            corners.lineWidth = 1.8
            corners.lineCapStyle = .round
            corners.lineJoinStyle = .round
            corners.move(to: NSPoint(x: 2, y: 12))
            corners.line(to: NSPoint(x: 2, y: 18))
            corners.line(to: NSPoint(x: 8, y: 18))
            corners.move(to: NSPoint(x: 18, y: 8))
            corners.line(to: NSPoint(x: 18, y: 2))
            corners.line(to: NSPoint(x: 12, y: 2))
            corners.stroke()
            (recording ? NSColor.systemRed.withAlphaComponent(intensity) : NSColor.labelColor).setFill()
            let center = NSRect(x: 5, y: 5, width: 10, height: 10)
            let shape =
                recording ? NSBezierPath(roundedRect: center, xRadius: 2, yRadius: 2) : NSBezierPath(ovalIn: center)
            shape.fill()
            return true
        }
        image.isTemplate = !recording
        image.accessibilityDescription = recording ? R.L.Menu_STOP : R.L.Menu_HEADER
        return image
    }
}
