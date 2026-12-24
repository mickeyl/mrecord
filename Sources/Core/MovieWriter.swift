import AVFoundation

/// Encodes in real time. Not thread-safe, callers serialize access.
final class MovieWriter {
    private let writer: AVAssetWriter
    private let video: AVAssetWriterInput
    private let audio: AVAssetWriterInput
    private let adaptor: AVAssetWriterInputPixelBufferAdaptor
    private var pendingAudio = [CMSampleBuffer]()
    private(set) var last: CMTime?
    var error: Error? { writer.error }

    init(url: URL, size: CGSize) throws {
        writer = try AVAssetWriter(url: url, fileType: .mp4)
        video = AVAssetWriterInput(mediaType: .video, outputSettings: MovieSettings.video(size: size))
        audio = AVAssetWriterInput(mediaType: .audio, outputSettings: MovieSettings.audio)
        video.expectsMediaDataInRealTime = true
        audio.expectsMediaDataInRealTime = true
        adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: video,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: Int(size.width),
                kCVPixelBufferHeightKey as String: Int(size.height),
                kCVPixelBufferMetalCompatibilityKey as String: true,
                kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
            ])
        writer.add(video)
        writer.add(audio)
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }

    func emptyBuffer() -> CVPixelBuffer? {
        guard let pool = adaptor.pixelBufferPool else { return nil }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
        if let buffer {
            CVBufferSetAttachment(
                buffer, kCVImageBufferCGColorSpaceKey, CGColorSpace(name: CGColorSpace.sRGB)!, .shouldPropagate)
        }
        return buffer
    }

    var acceptsVideo: Bool { writer.status == .writing && video.isReadyForMoreMediaData }

    func append(_ buffer: CVPixelBuffer, at time: CMTime) -> Bool {
        if last == nil { writer.startSession(atSourceTime: time) }
        // The encoder rejects timestamps that do not increase.
        let time = last.map { max(time, $0 + CMTime(value: 1, timescale: 1000)) } ?? time
        guard adaptor.append(buffer, withPresentationTime: time) else { return false }
        last = time
        drainAudio()
        return true
    }

    func append(_ sample: CMSampleBuffer) {
        guard last != nil else { return }
        pendingAudio.append(sample)
        drainAudio()
    }

    private func drainAudio() {
        while writer.status == .writing, !pendingAudio.isEmpty, audio.isReadyForMoreMediaData {
            guard audio.append(pendingAudio.removeFirst()) else { return }
        }
    }

    func cancel() {
        guard writer.status == .writing else { return }
        writer.cancelWriting()
    }

    func finish(at time: CMTime) async throws {
        guard let last, writer.status == .writing else {
            let error = writer.error
            if writer.status == .writing { writer.cancelWriting() }
            throw error ?? CocoaError(.fileWriteUnknown)
        }
        video.markAsFinished()
        // The audio input may be busy for a moment, and what is still pending belongs to the movie.
        for _ in 0..<100 {
            drainAudio()
            guard !pendingAudio.isEmpty, writer.status == .writing else { break }
            try? await Task.sleep(for: .milliseconds(10))
        }
        guard writer.status == .writing else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        audio.markAsFinished()
        writer.endSession(atSourceTime: max(time, last))
        await writer.finishWriting()
        if writer.status != .completed { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }
}
