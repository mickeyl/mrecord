import SwiftUI

struct EditorView: View {
    static let controlsHeight: CGFloat = 186

    let playback: Playback
    let reveal: () -> Void
    let export: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            PlayerView(player: playback.player)
                .background(.black)
                .onTapGesture { playback.toggle() }
            VStack(spacing: 10) {
                Transport(playback: playback)
                Timeline(playback: playback)
                HStack {
                    Button(R.L.Editor_ORIGINAL, action: reveal)
                    Spacer()
                    if playback.trim.isActive { Button(R.L.Editor_RESET) { playback.reset() } }
                    Button(playback.exporting ? R.L.Editor_SAVING : R.L.Editor_EXPORT, action: export)
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(height: Self.controlsHeight)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .disabled(playback.exporting)
    }
}
