import AppKit
import Core

final class AreaView: NSView {
    var selected: ((CGRect) -> Void)?
    var cancel: (() -> Void)?
    private var origin = CGPoint.zero
    private var rect: CGRect?
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
    override func rightMouseDown(with event: NSEvent) { cancel?() }
    override func mouseDown(with event: NSEvent) {
        origin = convert(event.locationInWindow, from: nil)
    }
    override func mouseDragged(with event: NSEvent) {
        rect = Geometry.crop(from: origin, to: convert(event.locationInWindow, from: nil), in: bounds)
        needsDisplay = true
    }
    override func mouseUp(with event: NSEvent) {
        mouseDragged(with: event)
        if let rect { selected?(rect) }
    }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.38).setFill()
        bounds.fill()
        if let rect {
            NSColor.clear.setFill()
            rect.fill(using: .copy)
            NSColor.white.setStroke()
            NSBezierPath(rect: rect).stroke()
        }
        let text = rect.map { "\(Int($0.width)) × \(Int($0.height))" } ?? R.L.Area_HINT
        Overlays.draw(text, in: bounds)
    }
}
