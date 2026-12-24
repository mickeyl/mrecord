import AVFoundation

public enum Movie {
    public enum Problem: Error {
        case limitTooSmall(needed: Int)
        case limitMissed
    }

    /// Writes the part between `start` and `end`. An invalid time stands for the edge of the movie.
    /// With a `limit` in bytes, quality and picture size are reduced as far as necessary.
    public static func export(
        _ source: URL, from start: CMTime, to end: CMTime, limit: Int? = nil, destination: URL
    ) async throws {
        let manager = FileManager.default
        let staging = destination.deletingLastPathComponent().appendingPathComponent(".\(UUID()).mp4")
        defer { try? manager.removeItem(at: staging) }
        let asset = AVURLAsset(url: source)
        let duration = try await asset.load(.duration)
        let range = CMTimeRange(start: start.isNumeric ? start : .zero, end: end.isNumeric ? end : duration)
        let whole = !start.isNumeric && !end.isNumeric
        let expected = try estimate(source, share: whole ? 1 : range.duration.seconds / duration.seconds)
        // Without a cut the movie is copied and does not lose quality.
        if whole, expected <= limit ?? .max {
            try manager.copyItem(at: source, to: staging)
        } else {
            var done = false
            if expected <= limit ?? .max {
                guard let job = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHEVCHighestQuality)
                else { throw CocoaError(.fileWriteUnknown) }
                job.timeRange = range
                try await job.export(to: staging, as: .mp4)
                done = try size(of: staging) <= limit ?? .max
            }
            if !done, let limit { try await Compressor(asset: asset, range: range, limit: limit).write(to: staging) }
        }
        if manager.fileExists(atPath: destination.path) {
            _ = try manager.replaceItemAt(destination, withItemAt: staging)
        } else {
            try manager.moveItem(at: staging, to: destination)
        }
    }

    /// Bytes to expect without a limit.
    public static func estimate(_ source: URL, share: Double) throws -> Int {
        Int(Double(try size(of: source)) * share)
    }

    static func size(of url: URL) throws -> Int {
        // Unlike resource values, attributes are never cached.
        try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int ?? 0
    }
}
