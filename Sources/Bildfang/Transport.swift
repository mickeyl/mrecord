import SwiftUI

/// Position, playback buttons and the length of the part to keep.
struct Transport: View {
    let playback: Playback

    var body: some View {
        ZStack {
            HStack {
                Text(Timecode.string(playback.time)).foregroundStyle(.primary)
                Spacer()
                Label(Timecode.string(playback.trim.length), systemImage: "timer")
                    .foregroundStyle(playback.trim.isActive ? AnyShapeStyle(.yellow) : AnyShapeStyle(.secondary))
                    .help(R.L.Editor_LENGTH)
                    .accessibilityLabel("\(R.L.Editor_LENGTH) \(Timecode.string(playback.trim.length))")
            }
            .font(.system(size: 13, weight: .medium).monospacedDigit())
            HStack(spacing: 18) {
                edge("[", R.L.Editor_START, "i") { playback.move(start: playback.time) }
                button("backward.frame.fill", R.L.Editor_BACK, .leftArrow) { playback.step(-Playback.frame) }
                button(playback.playing ? "pause.fill" : "play.fill", R.L.Editor_PLAY, .space, size: 20) {
                    playback.toggle()
                }
                button("forward.frame.fill", R.L.Editor_FORWARD, .rightArrow) { playback.step(Playback.frame) }
                edge("]", R.L.Editor_END, "o") { playback.move(end: playback.time) }
            }
        }
        .frame(height: 24)
    }

    private func edge(
        _ bracket: String, _ title: String, _ key: KeyEquivalent, action: @escaping () -> Void
    ) -> some View {
        button(title, key, action) {
            Text(bracket).font(.system(size: 18, weight: .semibold)).foregroundStyle(.yellow).offset(y: -1)
        }
    }

    private func button(
        _ symbol: String, _ title: String, _ key: KeyEquivalent, size: CGFloat = 14, action: @escaping () -> Void
    ) -> some View {
        button(title, key, action) { Image(systemName: symbol).font(.system(size: size)) }
    }

    private func button(
        _ title: String, _ key: KeyEquivalent, _ action: @escaping () -> Void, @ViewBuilder label: () -> some View
    ) -> some View {
        Button(action: action) { label().frame(width: 26, height: 24).contentShape(.rect) }
            .buttonStyle(.plain)
            .keyboardShortcut(key, modifiers: [])
            .help(title)
            .accessibilityLabel(title)
    }
}
