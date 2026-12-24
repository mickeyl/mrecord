import AVFoundation
import SwiftUI

struct Filmstrip: View {
    private struct Request: Equatable {
        let count: Int
        let duration: Double
    }

    let url: URL
    let duration: Double
    @State private var pictures = [Int: CGImage]()
    @State private var aspect: CGFloat = 16 / 9

    var body: some View {
        GeometryReader { geometry in
            let count = max(1, Int((geometry.size.width / (geometry.size.height * aspect)).rounded(.up)))
            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { index in
                    Color(white: 0.12)
                        .overlay {
                            if let picture = pictures[index] {
                                Image(decorative: picture, scale: 1).resizable().scaledToFill()
                            }
                        }
                        .clipped()
                }
            }
            .task(id: url) { await shape() }
            .task(id: Request(count: count, duration: duration)) { await load(count, height: geometry.size.height) }
        }
    }

    private func shape() async {
        guard let track = try? await AVURLAsset(url: url).loadTracks(withMediaType: .video).first,
            let size = try? await track.load(.naturalSize), size.height > 0
        else { return }
        // Extremely tall or wide movies would otherwise get hundreds of pictures or a single one.
        aspect = min(max(size.width / size.height, 0.5), 4)
    }

    private func load(_ count: Int, height: CGFloat) async {
        guard duration > 0 else { return }
        // Resizing the window asks for a new count with every step.
        if !pictures.isEmpty {
            do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
        }
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 0, height: height * 2)
        let tolerance = Playback.cm(duration / Double(count) / 2)
        generator.requestedTimeToleranceBefore = tolerance
        generator.requestedTimeToleranceAfter = tolerance
        let times = (0..<count).map { Playback.cm(duration * (Double($0) + 0.5) / Double(count)) }
        var fresh = [Int: CGImage]()
        for await result in generator.images(for: times) {
            guard !Task.isCancelled else { return }
            guard let image = try? result.image, let index = times.firstIndex(of: result.requestedTime)
            else { continue }
            fresh[index] = image
            pictures[index] = image
        }
        pictures = fresh
    }
}
