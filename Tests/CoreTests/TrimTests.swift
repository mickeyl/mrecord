import Core
import Foundation
import Testing

@Test func trimKeepsItsEdgesInOrder() {
    var trim = Trim(duration: 10)
    #expect(!trim.isActive)
    trim.move(start: 4)
    trim.move(end: 2)
    #expect(trim.start == 4)
    #expect(trim.end > trim.start)
    trim.move(end: 99)
    trim.move(start: -1)
    #expect(!trim.isActive)
}

@Test func tinyMoviesCannotBeTrimmedAway() {
    var trim = Trim(duration: 0.05)
    trim.move(start: 1)
    trim.move(end: 0)
    #expect(trim.length == 0.05)
}

@Test func silenceHasNoPeaks() async throws {
    let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/silent.mp4")
    let peaks = try await Waveform.peaks(of: url, count: 50)
    #expect(peaks.allSatisfy { $0 < 0.01 })
}
