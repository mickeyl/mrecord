import AVFoundation
import Core
import Testing

@Test func areaCoordinates() {
    let bounds = CGRect(x: 0, y: 0, width: 1440, height: 900)
    #expect(
        Geometry.crop(from: CGPoint(x: 600, y: 280), to: CGPoint(x: -10, y: 80), in: bounds)
            == CGRect(x: 0, y: 80, width: 600, height: 200))
    #expect(Geometry.crop(from: .zero, to: CGPoint(x: 3, y: 3), in: bounds) == nil)
}

@Test func clientAndAppShareOneVersion() throws {
    let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Resources/Info.plist")
    let info = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any]
    #expect(info?["CFBundleShortVersionString"] as? String == version)
    #expect(info?["CFBundleIdentifier"] as? String == bundleID)
}

@Test func movieExport() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let source = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/silent.mp4")
    let target = folder.appending(path: "cut.mp4")
    try await Movie.export(source, from: .invalid, to: .invalid, destination: target)
    #expect(try Data(contentsOf: source) == Data(contentsOf: target))
    try await Movie.export(
        source, from: CMTime(value: 1, timescale: 2), to: CMTime(value: 3, timescale: 2), destination: target)
    let asset = AVURLAsset(url: target)
    let duration = try await asset.load(.duration)
    #expect(abs(duration.seconds - 1) < 0.06)
    #expect(try await asset.loadTracks(withMediaType: .audio).count == 1)
    #expect(try await asset.loadTracks(withMediaType: .video).count == 1)
}
