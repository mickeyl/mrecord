import Core
import Foundation
@preconcurrency import ScreenCaptureKit

@MainActor
final class Session {
    static let folder = URL.moviesDirectory.appending(path: "Bildfang")
    let url = folder.appending(
        path:
            "Bildfang-\(Date().ISO8601Format().replacingOccurrences(of: ":", with: "-"))-\(UUID().uuidString.prefix(4)).mp4"
    )
    private var recorder: Recorder?

    func start(
        _ sources: [Recorder.Source], audio: SCContentFilter?, handler: @escaping @MainActor (Recorder.Event) -> Void
    ) async throws {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let recorder = try Recorder(sources, audio: audio, url: url) { event in
            Task { @MainActor in handler(event) }
        }
        self.recorder = recorder
        try await recorder.start()
    }

    func stop() async { await recorder?.stop() }
}
