import CoreGraphics
import Testing

@testable import Core

@Test func singleSourceIsNeverResampled() {
    let layout = StageLayout([CGSize(width: 801, height: 533)])
    #expect(layout.slots == [CGRect(x: 0, y: 0, width: 801, height: 533)])
    #expect(layout.canvas == CGSize(width: 800, height: 532))
}

@Test func windowsStandSideBySideInNativeSize() {
    let layout = StageLayout([CGSize(width: 1000, height: 800), CGSize(width: 601, height: 400)])
    #expect(layout.slots[0] == CGRect(x: 48, y: 48, width: 1000, height: 800))
    #expect(layout.slots[1] == CGRect(x: 1096, y: 248, width: 601, height: 400))
    #expect(layout.canvas == CGSize(width: 1746, height: 896))
}

@Test func wideStageWrapsBeforeItScales() {
    let size = CGSize(width: 3000, height: 1000)
    let layout = StageLayout([size, size, size])
    #expect(layout.slots.allSatisfy { $0.size == size })
    #expect(layout.slots[0].minY == layout.slots[1].minY)
    #expect(layout.slots[2].minY > layout.slots[0].maxY)
}

@Test func hugeStageFitsTheEncoder() {
    let layout = StageLayout(Array(repeating: CGSize(width: 3840, height: 2160), count: 6))
    #expect(layout.canvas.width <= 8192 && layout.canvas.height <= 8192)
    #expect(layout.canvas.width * layout.canvas.height <= StageLayout.maximumArea)
    let bounds = CGRect(origin: .zero, size: layout.canvas)
    #expect(layout.slots.allSatisfy { bounds.contains($0) })
}
