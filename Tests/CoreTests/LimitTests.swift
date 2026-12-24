import AVFoundation
import Foundation
import Testing

@testable import Core

private let source = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/silent.mp4")

@Test func impossibleLimitNamesTheSizeNeeded() async throws {
    let target = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).mp4")
    do {
        try await Movie.export(source, from: .invalid, to: .invalid, limit: 500, destination: target)
        Issue.record("500 bytes are not enough")
    } catch Movie.Problem.limitTooSmall(let needed) {
        #expect(needed > 500)
    }
    #expect(!FileManager.default.fileExists(atPath: target.path))
}

@Test func pictureShrinksOnlyWhenBitsAreScarce() {
    let size = CGSize(width: 3840, height: 1600)
    #expect(Compressor.fitted(size, rate: 20_000_000) == size)
    let small = Compressor.fitted(size, rate: 200_000)
    #expect(small.width < 1300 && small.width > 1200)
    #expect(Int(small.width) % 2 == 0 && Int(small.height) % 2 == 0)
}
