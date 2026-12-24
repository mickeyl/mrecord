import SwiftUI

/// Pictures and sound of the whole movie with handles around the part to keep.
struct Timeline: View {
    private enum Grip { case start, end, playhead }

    nonisolated static let handle: CGFloat = 12
    private static let rulerHeight: CGFloat = 16
    private static let trackHeight: CGFloat = 76

    let playback: Playback
    @State private var grip: Grip?
    @State private var offset: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let scale = Scale(width: geometry.size.width, duration: playback.trim.duration)
            VStack(spacing: 2) {
                Ruler(scale: scale).frame(height: Self.rulerHeight)
                ZStack(alignment: .topLeading) {
                    VStack(spacing: 0) {
                        Filmstrip(url: playback.url, duration: playback.trim.duration)
                        WaveformView(url: playback.url).frame(height: 28)
                    }
                    .clipShape(.rect(cornerRadius: 3))
                    .padding(.horizontal, Self.handle)
                    TrimFrame(start: scale.x(playback.trim.start), end: scale.x(playback.trim.end))
                        .accessibilityHidden(true)
                    playhead.offset(x: scale.x(playback.time) - 1)
                }
                .frame(height: Self.trackHeight)
            }
            .contentShape(.rect)
            .gesture(drag(scale))
        }
        .frame(height: Self.rulerHeight + 2 + Self.trackHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(R.L.Editor_POSITION)
        .accessibilityValue(Timecode.string(playback.time))
        .accessibilityAdjustableAction { playback.step($0 == .increment ? 1 : -1) }
    }

    private var playhead: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(.white)
            .frame(width: 2, height: Self.trackHeight + 6)
            .shadow(color: .black.opacity(0.6), radius: 1.5)
            .offset(y: -3)
            .allowsHitTesting(false)
    }

    private func drag(_ scale: Scale) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if grip == nil { take(value.startLocation, scale) }
                let time = scale.time(value.location.x - offset)
                switch grip {
                    case .start: playback.move(start: time)
                    case .end: playback.move(end: time)
                    default: playback.scrub(to: time)
                }
            }
            .onEnded { _ in grip = nil }
    }

    /// Keeps the distance between pointer and edge, so that a handle does not jump when it is touched.
    private func take(_ point: CGPoint, _ scale: Scale) {
        let start = scale.x(playback.trim.start)
        let end = scale.x(playback.trim.end)
        let onTrack = point.y > Self.rulerHeight
        if onTrack, (start - Self.handle - 4...start + 2).contains(point.x) {
            grip = .start
            offset = point.x - start
        } else if onTrack, (end - 2...end + Self.handle + 4).contains(point.x) {
            grip = .end
            offset = point.x - end
        } else {
            grip = .playhead
            offset = 0
        }
    }
}

extension Timeline {
    /// Leaves room for a handle on both sides of the movie.
    struct Scale: Equatable {
        let width: CGFloat
        let duration: Double

        private var track: CGFloat { max(1, width - 2 * Timeline.handle) }

        func x(_ time: Double) -> CGFloat {
            Timeline.handle + (duration > 0 ? track * time / duration : 0)
        }

        func time(_ x: CGFloat) -> Double { duration * (x - Timeline.handle) / track }
    }
}
