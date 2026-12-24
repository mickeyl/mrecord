import AVFoundation

public enum Waveform {
    /// Peak levels from 0 to 1, evenly spread over the sound of a movie.
    public static func peaks(of url: URL, count: Int) async throws -> [Float] {
        let asset = AVURLAsset(url: url)
        guard count > 0, let track = try await asset.loadTracks(withMediaType: .audio).first else { return [] }
        let duration = try await asset.load(.duration).seconds
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(
            track: track,
            outputSettings: [
                AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true,
                AVLinearPCMIsNonInterleaved: false, AVLinearPCMIsBigEndianKey: false, AVNumberOfChannelsKey: 1,
                AVSampleRateKey: 48000,
            ])
        reader.add(output)
        guard duration > 0, reader.startReading() else { throw reader.error ?? CocoaError(.fileReadUnknown) }
        var peaks = [Float](repeating: 0, count: count)
        while let sample = output.copyNextSampleBuffer() {
            try Task.checkCancellation()
            let start = sample.presentationTimeStamp.seconds
            try sample.dataBuffer?.withContiguousStorage { bytes in
                for (index, value) in bytes.bindMemory(to: Float.self).enumerated() {
                    let position = (start + Double(index) / 48000) / duration
                    let bucket = min(count - 1, max(0, Int(position * Double(count))))
                    peaks[bucket] = max(peaks[bucket], min(1, abs(value)))
                }
            }
        }
        if reader.status == .failed { throw reader.error ?? CocoaError(.fileReadUnknown) }
        return peaks
    }
}
