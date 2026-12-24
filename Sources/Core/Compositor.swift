import CoreImage
import CoreVideo
import Metal

/// Draws the latest surfaces onto the stage without color conversion or resampling.
final class Compositor {
    struct Surface {
        let buffer: CVPixelBuffer
        let content: CGRect
    }

    private let layout: StageLayout
    private let context: CIContext
    private let backdrop: CIImage

    init(layout: StageLayout) {
        self.layout = layout
        let options: [CIContextOption: Any] = [
            .workingColorSpace: NSNull(), .outputColorSpace: NSNull(), .cacheIntermediates: false,
        ]
        context =
            MTLCreateSystemDefaultDevice().map { CIContext(mtlDevice: $0, options: options) }
            ?? CIContext(options: options)
        backdrop = CIImage(color: CIColor(red: 0.11, green: 0.12, blue: 0.13))
            .cropped(to: CGRect(origin: .zero, size: layout.canvas))
    }

    func render(_ surfaces: [Surface?], to target: CVPixelBuffer) {
        var image = backdrop
        for (surface, slot) in zip(surfaces, layout.slots) {
            guard let surface else { continue }
            let height = CGFloat(CVPixelBufferGetHeight(surface.buffer))
            let content = surface.content
            // Core Image counts from the bottom, ScreenCaptureKit and the layout from the top.
            let source = CGRect(
                x: content.minX, y: height - content.maxY, width: content.width, height: content.height)
            let x = slot.minX + floor((slot.width - content.width) / 2)
            let y = layout.canvas.height - slot.minY - floor((slot.height - content.height) / 2) - content.height
            image = CIImage(cvPixelBuffer: surface.buffer, options: [.colorSpace: NSNull()])
                .cropped(to: source)
                .transformed(by: CGAffineTransform(translationX: x - source.minX, y: y - source.minY))
                .composited(over: image)
        }
        context.render(
            image, to: target, bounds: CGRect(origin: .zero, size: layout.canvas), colorSpace: nil)
    }
}
