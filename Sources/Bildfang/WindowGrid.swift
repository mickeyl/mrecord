import SwiftUI

struct WindowGrid: View {
    let selection: WindowSelection
    let record: () -> Void
    let cancel: () -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                ForEach(selection.candidates) { candidate in
                    WindowTile(
                        candidate: candidate, preview: selection.previews[candidate.id],
                        position: selection.position(of: candidate)
                    ) { selection.toggle(candidate) }
                }
            }
            .padding(20)
        }
        .overlay {
            if !selection.loaded {
                ProgressView()
            } else if selection.candidates.isEmpty {
                Text(R.L.Windows_EMPTY).foregroundStyle(.secondary)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack {
                Text(R.L.Windows_HINT).font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button(R.L.Windows_CANCEL, action: cancel).keyboardShortcut(.cancelAction)
                Button(R.L.Windows_RECORD, action: record)
                    .keyboardShortcut(.defaultAction)
                    .disabled(selection.chosen.isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.bar)
        }
        .frame(minWidth: 520, minHeight: 340)
    }
}
