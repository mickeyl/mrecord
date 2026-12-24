import AppKit

/// Covers every display with a view to choose from. Used instead of the macOS picker, which may not
/// offer every display when several are connected.
@MainActor
final class Overlays {
    private var panels = [NSPanel]()
    private var monitor: Any?

    func show(cancel: @escaping () -> Void, view: (NSScreen, CGDirectDisplayID) -> NSView) {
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
            panel.contentView = view(screen, id)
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

    func hide() {
        panels.forEach { $0.orderOut(nil) }
        panels.removeAll()
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    static func draw(_ text: String, in bounds: CGRect) {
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

private final class SelectionPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}
