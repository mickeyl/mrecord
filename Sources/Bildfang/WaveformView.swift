import Core
import SwiftUI

struct WaveformView: View {
    let url: URL
    @State private var peaks = [Float]()

    var body: some View {
        Canvas { context, size in
            let middle = size.height / 2
            context.fill(
                Path(CGRect(x: 0, y: middle - 0.5, width: size.width, height: 1)), with: .color(.teal.opacity(0.5)))
            guard !peaks.isEmpty else { return }
            var path = Path()
            for x in stride(from: 0, to: size.width, by: 2) {
                let first = Int(x / size.width * CGFloat(peaks.count))
                let last = min(peaks.count, max(first + 1, Int((x + 2) / size.width * CGFloat(peaks.count))))
                guard first < last, let peak = peaks[first..<last].max() else { continue }
                // The square root keeps quiet sound visible.
                let height = max(1, CGFloat(peak.squareRoot()) * (size.height - 4))
                path.addRect(CGRect(x: x, y: middle - height / 2, width: 1.5, height: height))
            }
            context.fill(path, with: .color(.teal))
        }
        .background(Color(white: 0.1))
        .task(id: url) { peaks = (try? await Waveform.peaks(of: url, count: 2000)) ?? [] }
    }
}
