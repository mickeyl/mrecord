import AVFoundation

public enum Movie {
    public static func export(_ source: URL, from start: CMTime, to end: CMTime, destination: URL) async throws {
        let manager = FileManager.default
        let staging = destination.deletingLastPathComponent().appendingPathComponent(".\(UUID()).mp4")
        defer { try? manager.removeItem(at: staging) }
        if !start.isNumeric && !end.isNumeric {
            try manager.copyItem(at: source, to: staging)
        } else {
            let asset = AVURLAsset(url: source)
            let duration = try await asset.load(.duration)
            guard let job = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHEVCHighestQuality)
            else {
                throw CocoaError(.fileWriteUnknown)
            }
            job.timeRange = CMTimeRange(start: start.isNumeric ? start : .zero, end: end.isNumeric ? end : duration)
            try await job.export(to: staging, as: .mp4)
        }
        if manager.fileExists(atPath: destination.path) {
            _ = try manager.replaceItemAt(destination, withItemAt: staging)
        } else {
            try manager.moveItem(at: staging, to: destination)
        }
    }
}
