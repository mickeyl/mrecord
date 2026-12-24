import AppKit

/// Redraws the image instead of animating a layer, because macOS mirrors the status item to the menu bar of
/// every display and only picks up new images reliably.
@MainActor
final class Pulse {
    private static let period = 2.4
    private static let framesPerSecond = 12.0
    private static let images: [NSImage] = {
        let count = Int(period * framesPerSecond)
        return (0..<count).map { index in
            let phase = Double(index) / Double(count) * 2 * .pi
            return Mark.image(recording: true, intensity: 0.65 + 0.35 * cos(phase))
        }
    }()

    private var timer: Timer?
    private var frame = 0

    func start(_ draw: @escaping @MainActor (NSImage) -> Void) {
        guard timer == nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        frame = 0
        let timer = Timer(timeInterval: 1 / Self.framesPerSecond, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.frame = (self.frame + 1) % Self.images.count
                draw(Self.images[self.frame])
            }
        }
        timer.tolerance = 0.02
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }
}
