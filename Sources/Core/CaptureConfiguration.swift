import ScreenCaptureKit

public enum CaptureConfiguration {
    public static let frameInterval = CMTime(value: 1, timescale: 30)
    // ScreenCaptureKit borrows this CGColor until it copies the configuration.
    private static let background = CGColor(gray: 0, alpha: 0)

    /// `size` is in pixels and has to match the source exactly, otherwise ScreenCaptureKit resamples the image.
    public static func video(size: CGSize, crop: CGRect?, audio: Bool) -> SCStreamConfiguration {
        let config = audio ? self.audio() : SCStreamConfiguration()
        config.width = max(1, Int(size.width))
        config.height = max(1, Int(size.height))
        if let crop { config.sourceRect = crop }
        config.minimumFrameInterval = frameInterval
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.colorSpaceName = CGColorSpace.sRGB
        config.captureResolution = .best
        config.ignoreShadowsSingleWindow = true
        config.queueDepth = 6
        config.showsCursor = true
        config.backgroundColor = background
        return config
    }

    public static func audio() -> SCStreamConfiguration {
        let config = SCStreamConfiguration()
        config.width = 2
        config.height = 2
        config.minimumFrameInterval = CMTime(value: 1, timescale: 1)
        config.capturesAudio = true
        config.sampleRate = 48000
        config.channelCount = 2
        config.excludesCurrentProcessAudio = true
        config.backgroundColor = background
        return config
    }
}
