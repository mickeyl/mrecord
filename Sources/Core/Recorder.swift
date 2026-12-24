import AVFoundation
@preconcurrency import ScreenCaptureKit

/// Records one or more surfaces side by side into a single movie.
/// All mutable state is confined to `queue`, which also receives every sample.
public final class Recorder: NSObject, @unchecked Sendable {
    public struct Source {
        let filter: SCContentFilter
        let crop: CGRect?
        let window: CGWindowID?

        public init(_ filter: SCContentFilter, crop: CGRect? = nil) {
            self.filter = filter
            self.crop = crop
            window = nil
        }

        public init(_ window: SCWindow) {
            filter = SCContentFilter(desktopIndependentWindow: window)
            crop = nil
            self.window = window.windowID
        }

        var closed: Bool {
            guard let window else { return false }
            let list = CGWindowListCopyWindowInfo(.optionIncludingWindow, window) as? [Any]
            return list?.isEmpty ?? true
        }

        var pixels: CGSize {
            let size = crop?.size ?? filter.contentRect.size
            let scale = CGFloat(filter.pointPixelScale)
            return CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        }
    }

    public enum Event: Sendable {
        case started
        /// The movie is playable if `usable`. A recording that was stopped before its first picture has neither.
        case finished(error: Error?, usable: Bool)
    }

    public enum Problem: Error {
        case noPicture
        /// The movie continues without this window.
        case lostWindow(Error)
    }

    private enum Phase { case waiting, recording, finished }

    private let queue = DispatchQueue(label: "de.vanille-media.Bildfang.recorder", qos: .userInteractive)
    private let handler: @Sendable (Event) -> Void
    private let writer: MovieWriter
    private let compositor: Compositor
    private let sources: [Source]
    private var streams = [SCStream]()
    private var audioStream: SCStream?
    private var surfaces: [Compositor.Surface?]
    private var gone = Set<Int>()
    private var loss: Error?
    private var current: CVPixelBuffer?
    private var dirty = false
    private var phase = Phase.waiting
    private var timer: DispatchSourceTimer?
    private let created = ContinuousClock.now
    private var running = ContinuousClock.now

    /// Without `audio`, the only source delivers the sound itself. Several windows of one app would each
    /// deliver the whole sound of that app, so they need one shared audio filter.
    public init(
        _ sources: [Source], audio: SCContentFilter? = nil, url: URL, handler: @escaping @Sendable (Event) -> Void
    ) throws {
        let sizes = sources.map(\.pixels)
        guard !sizes.isEmpty, sizes.allSatisfy({ $0.width > 1 && $0.height > 1 }) else { throw Problem.noPicture }
        let layout = StageLayout(sizes)
        self.handler = handler
        self.sources = sources
        compositor = Compositor(layout: layout)
        writer = try MovieWriter(url: url, size: layout.canvas)
        surfaces = Array(repeating: nil, count: sources.count)
        super.init()
        for (index, source) in sources.enumerated() {
            let sound = audio == nil && index == 0
            let config = CaptureConfiguration.video(
                size: layout.slots[index].size, crop: source.crop, audio: sound)
            let stream = SCStream(filter: source.filter, configuration: config, delegate: self)
            try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
            if sound { try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue) }
            streams.append(stream)
        }
        if let audio {
            let stream = SCStream(filter: audio, configuration: CaptureConfiguration.audio(), delegate: self)
            // Without a screen output ScreenCaptureKit logs an error for every dropped frame.
            try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
            try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
            audioStream = stream
        }
    }

    public func start() async throws {
        do {
            // Sound first, so that it is already there with the first picture.
            for stream in [audioStream].compactMap({ $0 }) + streams {
                try await stream.startCapture()
                // `finish` may have run in the meantime and could not stop a stream that was still starting.
                guard queue.sync(execute: { phase != .finished }) else {
                    try? await stream.stopCapture()
                    return
                }
            }
        } catch {
            await finish(error)
            return
        }
        queue.async { [self] in
            guard phase != .finished else { return }
            running = .now
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now(), repeating: CaptureConfiguration.frameInterval.seconds)
            timer.setEventHandler { [weak self] in self?.tick() }
            timer.resume()
            self.timer = timer
        }
    }

    public func stop() async { await finish(nil) }

    private func finish(_ error: Error?) async {
        let previous = queue.sync {
            defer { phase = .finished }
            timer?.cancel()
            timer = nil
            return phase
        }
        guard previous != .finished else { return }
        let error = error ?? queue.sync { loss }
        let end = CMClockGetTime(CMClockGetHostTimeClock())
        if previous == .waiting {
            // Report first, because stopping a stream that is still starting may take a while.
            writer.cancel()
            handler(.finished(error: error, usable: false))
        }
        for stream in streams + [audioStream].compactMap({ $0 }) { try? await stream.stopCapture() }
        guard previous == .recording else { return }
        do {
            try await writer.finish(at: end)
            handler(.finished(error: error, usable: true))
        } catch let failure {
            handler(.finished(error: error ?? failure, usable: false))
        }
    }

    private func tick() {
        let now = CMClockGetTime(CMClockGetHostTimeClock())
        // The writer can fail on audio alone, which still content would hide until the next picture.
        if let error = writer.error {
            Task { await finish(error) }
            return
        }
        if phase == .waiting, running.duration(to: .now) > .seconds(5) {
            Task { await finish(Problem.noPicture) }
            return
        }
        if dirty {
            compose(at: now)
        } else if let current, let last = writer.last, (now - last).seconds > 0.5, writer.acceptsVideo {
            // Still content delivers no frames. Without a repeat the writer would hold back audio.
            append(current, at: now)
        }
    }

    private func compose(at time: CMTime) {
        if let last = writer.last {
            guard (time - last).seconds >= CaptureConfiguration.frameInterval.seconds * 0.9 else { return }
        } else {
            let missing = surfaces.indices.contains { surfaces[$0] == nil && !gone.contains($0) }
            guard !missing || created.duration(to: .now) > .seconds(2) else { return }
        }
        guard writer.acceptsVideo, let buffer = writer.emptyBuffer() else { return }
        compositor.render(surfaces, to: buffer)
        dirty = false
        append(buffer, at: time)
    }

    private func append(_ buffer: CVPixelBuffer, at time: CMTime) {
        guard writer.append(buffer, at: time) else {
            let error = writer.error
            Task { await finish(error) }
            return
        }
        current = buffer
        if phase == .waiting {
            phase = .recording
            handler(.started)
        }
    }
}

extension Recorder: SCStreamOutput, SCStreamDelegate {
    public func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of type: SCStreamOutputType)
    {
        guard phase != .finished, sample.isValid else { return }
        if type == .audio {
            writer.append(sample)
            return
        }
        guard let index = streams.firstIndex(where: { $0 === stream }), let buffer = sample.imageBuffer,
            let info =
                (CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: false)
                as? [[SCStreamFrameInfo: Any]])?.first,
            info[.status] as? Int == SCFrameStatus.complete.rawValue
        else { return }
        surfaces[index] = Compositor.Surface(buffer: buffer, content: Self.content(info, in: buffer))
        dirty = true
        compose(at: sample.presentationTimeStamp)
    }

    /// The part of the buffer that holds the window, which is smaller once the window shrinks while recording.
    private static func content(_ info: [SCStreamFrameInfo: Any], in buffer: CVPixelBuffer) -> CGRect {
        let bounds = CGRect(x: 0, y: 0, width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer))
        guard let value = info[.contentRect], let rect = CGRect(dictionaryRepresentation: value as! CFDictionary),
            let scale = info[.scaleFactor] as? CGFloat
        else { return bounds }
        let content = rect.applying(CGAffineTransform(scaleX: scale, y: scale)).integral.intersection(bounds)
        return content.isEmpty ? bounds : content
    }

    public func stream(_ stream: SCStream, didStopWithError error: Error) {
        queue.async { [self] in
            guard phase != .finished else { return }
            if (error as? SCStreamError)?.code == .userStopped {
                Task { await finish(nil) }
                return
            }
            guard let index = streams.firstIndex(where: { $0 === stream }), streams.count > 1 else {
                Task { await finish(error) }
                return
            }
            // A window that goes away leaves the stage, the others keep recording.
            if loss == nil, !sources[index].closed { loss = Problem.lostWindow(error) }
            gone.insert(index)
            surfaces[index] = nil
            dirty = true
            if gone.count == streams.count { Task { await finish(nil) } }
        }
    }
}
