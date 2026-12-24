import AVFoundation

/// Encodes a part of a movie again, so that the file stays below a size.
struct Compressor {
    private static let attempts = 5
    /// Sample tables of the container, in bits per second.
    private static let overhead = 12_000.0
    private static let lowestVideoRate = 60_000.0
    /// Below this, a smaller picture is easier to read than a full-size one with artifacts.
    private static let bitsPerPixel = 0.01

    let asset: AVURLAsset
    let range: CMTimeRange
    let limit: Int

    func write(to url: URL) async throws {
        guard let video = try await asset.loadTracks(withMediaType: .video).first else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let audio = try await asset.loadTracks(withMediaType: .audio).first
        var size = try await video.load(.naturalSize)
        let seconds = range.duration.seconds
        let total = Double(limit) * 8 * 0.97 / seconds - Self.overhead
        let audioRate = audio == nil ? 0 : total > 700_000 ? 128_000.0 : 64_000.0
        var rate = total - audioRate
        guard rate >= Self.lowestVideoRate else {
            let needed = (Self.lowestVideoRate + audioRate + Self.overhead) * seconds / 8 / 0.97
            throw Movie.Problem.limitTooSmall(needed: Int(needed.rounded(.up)))
        }
        for _ in 0..<Self.attempts {
            try? FileManager.default.removeItem(at: url)
            let settings = MovieSettings.video(size: Self.fitted(size, rate: rate), bitRate: Int(rate))
            try await encode(video, settings, audio, bitRate: Int(audioRate), to: url)
            let written = try Movie.size(of: url)
            if written <= limit { return }
            // The encoder only aims at the bit rate and overshoots with short or busy movies.
            let ratio = Double(limit) / Double(written)
            rate *= ratio * 0.93
            // Far above the goal, the encoder is already at its coarsest and only fewer pixels help.
            if ratio < 0.8 {
                let scale = max(0.5, ratio.squareRoot())
                size = CGSize(width: size.width * scale, height: size.height * scale)
            }
        }
        throw Movie.Problem.limitMissed
    }

    static func fitted(_ size: CGSize, rate: Double) -> CGSize {
        let pixels = rate / (30 * bitsPerPixel)
        let scale = min(1, (pixels / (size.width * size.height)).squareRoot())
        func even(_ value: CGFloat) -> CGFloat { max(2, (value * scale / 2).rounded(.down) * 2) }
        return CGSize(width: even(size.width), height: even(size.height))
    }

    private func encode(
        _ video: AVAssetTrack, _ settings: [String: Any], _ audio: AVAssetTrack?, bitRate: Int, to url: URL
    ) async throws {
        let reader = try AVAssetReader(asset: asset)
        reader.timeRange = range
        let writer = try AVAssetWriter(url: url, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        var lanes = [
            Lane(
                AVAssetReaderTrackOutput(
                    track: video,
                    outputSettings: [
                        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
                    ]),
                AVAssetWriterInput(mediaType: .video, outputSettings: settings))
        ]
        if let audio {
            lanes.append(
                Lane(
                    AVAssetReaderTrackOutput(
                        track: audio,
                        outputSettings: [
                            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 2,
                        ]),
                    AVAssetWriterInput(mediaType: .audio, outputSettings: MovieSettings.audio(bitRate: bitRate))))
        }
        for lane in lanes {
            reader.add(lane.output)
            writer.add(lane.input)
        }
        guard reader.startReading() else { throw reader.error ?? CocoaError(.fileReadUnknown) }
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        writer.startSession(atSourceTime: range.start)
        await withTaskGroup(of: Void.self) { group in
            for lane in lanes { group.addTask { await lane.run() } }
        }
        guard reader.status == .completed else {
            writer.cancelWriting()
            throw reader.error ?? writer.error ?? CocoaError(.fileReadUnknown)
        }
        writer.endSession(atSourceTime: range.end)
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }
}

extension Compressor {
    /// Moves one track from the reader to the writer. Only touched on its own queue once it runs.
    private final class Lane: @unchecked Sendable {
        let output: AVAssetReaderTrackOutput
        let input: AVAssetWriterInput
        private let queue = DispatchQueue(label: "de.vanille-media.Bildfang.compressor")
        private var finished = false

        init(_ output: AVAssetReaderTrackOutput, _ input: AVAssetWriterInput) {
            output.alwaysCopiesSampleData = false
            input.expectsMediaDataInRealTime = false
            self.output = output
            self.input = input
        }

        func run() async {
            await withCheckedContinuation { continuation in
                input.requestMediaDataWhenReady(on: queue) { [self] in
                    while !finished, input.isReadyForMoreMediaData {
                        if let sample = output.copyNextSampleBuffer(), input.append(sample) { continue }
                        finished = true
                        input.markAsFinished()
                        continuation.resume()
                    }
                }
            }
        }
    }
}
