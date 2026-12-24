import AVFoundation
import Core
import Observation

/// Plays the movie in the editor and holds the part to keep.
@MainActor @Observable
final class Playback {
    static let frame = 1.0 / 30

    let url: URL
    @ObservationIgnored let player: AVPlayer
    private(set) var trim = Trim(duration: 0)
    private(set) var time = 0.0
    private(set) var playing = false
    var exporting = false
    @ObservationIgnored private var observer: Any?
    @ObservationIgnored private var status: NSKeyValueObservation?
    @ObservationIgnored private var seeking = false
    @ObservationIgnored private var target: Double?

    init(url: URL) {
        self.url = url
        player = AVPlayer(url: url)
        player.actionAtItemEnd = .pause
        observer = player.addPeriodicTimeObserver(
            forInterval: CMTime(value: 1, timescale: 60), queue: .main
        ) { [weak self] time in
            MainActor.assumeIsolated { self?.update(time.seconds) }
        }
        observeStatus()
    }

    private func observeStatus() {
        // The periodic observer stays silent when the player stops at the end of the cut.
        status = player.observe(\.timeControlStatus) { [weak self] _, _ in
            Task { @MainActor in
                guard let self else { return }
                self.update(self.player.currentTime().seconds)
            }
        }
    }

    func load() async throws {
        guard let asset = player.currentItem?.asset else { return }
        trim = Trim(duration: try await asset.load(.duration).seconds)
    }

    func close() {
        player.pause()
        if let observer { player.removeTimeObserver(observer) }
        observer = nil
        status = nil
        player.replaceCurrentItem(with: nil)
    }

    private func update(_ seconds: Double) {
        // While seeking, the player still reports where it came from.
        guard !seeking else { return }
        playing = player.rate != 0
        if seconds.isFinite { time = min(seconds, trim.duration) }
    }

    func toggle() {
        guard !playing else {
            pause()
            return
        }
        playing = true
        seek(to: time < trim.start || time > trim.end - Self.frame ? trim.start : time)
    }

    func pause() {
        player.pause()
        playing = false
    }

    func scrub(to seconds: Double) {
        pause()
        seek(to: seconds)
    }

    func step(_ seconds: Double) { scrub(to: time + seconds) }

    func move(start seconds: Double) {
        trim.move(start: seconds)
        scrub(to: trim.start)
    }

    func move(end seconds: Double) {
        trim.move(end: seconds)
        scrub(to: trim.end)
    }

    func reset() { trim = Trim(duration: trim.duration) }

    /// Seeks one after the other, otherwise dragging would cancel every picture before it appears.
    private func seek(to seconds: Double) {
        time = min(max(0, seconds), trim.duration)
        target = time
        guard !seeking else { return }
        seeking = true
        Task {
            while let next = target {
                target = nil
                player.currentItem?.forwardPlaybackEndTime = .invalid
                await player.seek(to: Self.cm(next), toleranceBefore: .zero, toleranceAfter: .zero)
            }
            seeking = false
            // Starting earlier would stop at once when the player is still at the end of the cut.
            guard playing else { return }
            player.currentItem?.forwardPlaybackEndTime = Self.cm(trim.end)
            player.play()
        }
    }

    static func cm(_ seconds: Double) -> CMTime { CMTime(seconds: seconds, preferredTimescale: 60_000) }
}
