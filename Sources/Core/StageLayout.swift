import CoreGraphics

/// Places captured surfaces next to each other, in pixels with a top-left origin.
public struct StageLayout: Equatable, Sendable {
    public static let spacing: CGFloat = 48
    static let maximumEdge: CGFloat = 8192
    // Beyond a 6K display, the hardware encoder falls clearly behind 30 fps.
    static let maximumArea: CGFloat = 6016 * 3384

    public let canvas: CGSize
    public let slots: [CGRect]

    public init(_ sizes: [CGSize]) {
        guard sizes.count > 1 else {
            self.init(single: sizes.first ?? .zero)
            return
        }
        // Another row keeps text sharp where a wider row would need downscaling.
        let candidates = (1...sizes.count).map { Self.arrange(sizes, rows: $0) }
        self = candidates.first { $0.factor == 1 } ?? candidates.max { $0.factor < $1.factor }!.scaled(sizes)
    }

    private init(canvas: CGSize, slots: [CGRect]) {
        self.canvas = canvas
        self.slots = slots
    }

    private init(single size: CGSize) {
        let factor = Self.factor(for: size)
        let slot = CGSize(width: floor(size.width * factor), height: floor(size.height * factor))
        // HEVC needs even dimensions. Cropping one pixel stays sharp, resampling the whole image does not.
        canvas = CGSize(width: max(2, floor(slot.width / 2) * 2), height: max(2, floor(slot.height / 2) * 2))
        slots = [CGRect(origin: .zero, size: slot)]
    }

    private var factor: CGFloat { Self.factor(for: canvas) }

    private func scaled(_ sizes: [CGSize]) -> StageLayout {
        let factor = factor
        func fit(_ value: CGFloat) -> CGFloat { floor(value * factor) }
        return StageLayout(
            canvas: CGSize(width: floor(fit(canvas.width) / 2) * 2, height: floor(fit(canvas.height) / 2) * 2),
            slots: slots.map {
                CGRect(x: fit($0.minX), y: fit($0.minY), width: fit($0.width), height: fit($0.height))
            })
    }

    private static func factor(for size: CGSize) -> CGFloat {
        guard size.width > 0, size.height > 0 else { return 1 }
        return min(1, maximumEdge / max(size.width, size.height), sqrt(maximumArea / (size.width * size.height)))
    }

    private static func arrange(_ sizes: [CGSize], rows: Int) -> StageLayout {
        let columns = Int((Double(sizes.count) / Double(rows)).rounded(.up))
        let lines = stride(from: 0, to: sizes.count, by: columns).map {
            Array(sizes[$0..<min($0 + columns, sizes.count)])
        }
        let widths = lines.map { $0.reduce(spacing) { $0 + $1.width + spacing } }
        let width = widths.max() ?? 0
        var y = spacing
        var slots = [CGRect]()
        for (line, lineWidth) in zip(lines, widths) {
            let height = line.map(\.height).max() ?? 0
            var x = floor((width - lineWidth) / 2) + spacing
            for size in line {
                slots.append(CGRect(origin: CGPoint(x: x, y: y + floor((height - size.height) / 2)), size: size))
                x += size.width + spacing
            }
            y += height + spacing
        }
        return StageLayout(canvas: CGSize(width: ceil(width / 2) * 2, height: ceil(y / 2) * 2), slots: slots)
    }
}
