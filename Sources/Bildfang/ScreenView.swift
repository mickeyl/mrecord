import AppKit

final class ScreenView: NSView {
    var selected: (() -> Void)?
    var cancel: (() -> Void)?
    private let name: String
    private var hovered: Bool { didSet { needsDisplay = true } }

    init(_ screen: NSScreen) {
        name = screen.localizedName
        hovered = screen.frame.contains(NSEvent.mouseLocation)
        super.init(frame: CGRect(origin: .zero, size: screen.frame.size))
        addTrackingArea(
            NSTrackingArea(
                rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
    override func mouseEntered(with event: NSEvent) { hovered = true }
    override func mouseExited(with event: NSEvent) { hovered = false }
    override func rightMouseDown(with event: NSEvent) { cancel?() }
    override func mouseUp(with event: NSEvent) { selected?() }

    override func draw(_ dirtyRect: NSRect) {
        // Never fully transparent, clicks would fall through to the windows below.
        NSColor.black.withAlphaComponent(hovered ? 0.08 : 0.5).setFill()
        bounds.fill()
        if hovered {
            NSColor.controlAccentColor.setStroke()
            let frame = NSBezierPath(rect: bounds.insetBy(dx: 4, dy: 4))
            frame.lineWidth = 8
            frame.stroke()
        }
        Overlays.draw("\(name)   ·   \(R.L.Screen_HINT)", in: bounds)
    }
}
