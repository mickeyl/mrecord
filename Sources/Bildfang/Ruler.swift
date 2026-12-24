import SwiftUI

struct Ruler: View {
    private static let steps = [0.1, 0.5, 1, 2, 5, 10, 15, 30, 60, 120, 300, 600, 1800, 3600]
    private static let spacing: CGFloat = 70

    let scale: Timeline.Scale

    var body: some View {
        Canvas { context, size in
            guard scale.duration > 0 else { return }
            let unit = scale.x(1) - scale.x(0)
            let step = Self.steps.first { $0 * unit >= Self.spacing } ?? Self.steps.last!
            for index in 0...Int(scale.duration / step * 5) {
                let time = Double(index) * step / 5
                let x = scale.x(time)
                let major = index % 5 == 0
                context.fill(
                    Path(CGRect(x: x, y: size.height - (major ? 7 : 3), width: 1, height: major ? 7 : 3)),
                    with: .color(.secondary.opacity(major ? 0.8 : 0.4)))
                guard major, x < size.width - 44 else { continue }
                context.draw(
                    Text(Timecode.short(time)).font(.system(size: 9).monospacedDigit()).foregroundStyle(.secondary),
                    at: CGPoint(x: x + 4, y: 0), anchor: .topLeading)
            }
        }
    }
}
