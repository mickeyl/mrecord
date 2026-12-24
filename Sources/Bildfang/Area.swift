import AppKit
import Core

@MainActor
final class Area {
    private var panels = [NSPanel]()

    func show(_ completion: @escaping (CGDirectDisplayID, CGRect) -> Void, cancel: @escaping () -> Void) {
        for screen in NSScreen.screens {
            guard let id = screen.deviceDescription[.init("NSScreenNumber")] as? UInt32 else { continue }
            let panel = SelectionPanel(
                contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered, defer: false)
            panel.setFrame(screen.frame, display: false)
            panel.level = .screenSaver
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hidesOnDeactivate = false
            let overlay = Overlay(frame: CGRect(origin: .zero, size: screen.frame.size))
            overlay.selected = { completion(id, $0) }
            overlay.cancel = cancel
            panel.contentView = overlay
            panel.orderFrontRegardless()
            panels.append(panel)
        }
        guard !panels.isEmpty else {
            cancel()
            return
        }
        panels.first?.makeKey()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 {
                cancel()
                return nil
            }
            return event
        }
    }

    private var monitor: Any?
    func hide() {
        panels.forEach { $0.orderOut(nil) }
        panels.removeAll()
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

private final class SelectionPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

private final class Overlay: NSView {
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
        let label = NSAttributedString(
            string: text,
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 15, weight: .medium), .foregroundColor: NSColor.white,
            ])
        let point = CGPoint(x: bounds.midX - label.size().width / 2, y: 58)
        NSColor.black.withAlphaComponent(0.8).setFill()
        NSBezierPath(
            roundedRect: CGRect(origin: point, size: label.size()).insetBy(dx: -16, dy: -9), xRadius: 18, yRadius: 18
        ).fill()
        label.draw(at: point)
    }
}
