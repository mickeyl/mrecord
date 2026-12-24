import SwiftUI

struct WindowTile: View {
    let candidate: WindowSelection.Candidate
    let preview: NSImage?
    let position: Int?
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            VStack(alignment: .leading, spacing: 8) {
                thumbnail
                HStack(spacing: 6) {
                    if let icon = candidate.icon {
                        Image(nsImage: icon).resizable().frame(width: 18, height: 18)
                    }
                    Text(candidate.title).lineLimit(1).truncationMode(.middle)
                }
            }
            .padding(10)
            .background(
                position == nil ? AnyShapeStyle(.quaternary.opacity(0.5)) : AnyShapeStyle(.tint.opacity(0.18)),
                in: .rect(cornerRadius: 12)
            )
            .overlay {
                if position != nil { RoundedRectangle(cornerRadius: 12).strokeBorder(.tint, lineWidth: 2) }
            }
            .overlay(alignment: .topTrailing) { badge }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help("\(candidate.app) · \(candidate.title)")
        .accessibilityLabel("\(candidate.app), \(candidate.title)")
        .accessibilityValue(position.map(String.init) ?? "")
        .accessibilityAddTraits(position == nil ? [] : .isSelected)
    }

    private var thumbnail: some View {
        ZStack {
            if let preview {
                Image(nsImage: preview).resizable().scaledToFit().clipShape(.rect(cornerRadius: 4))
            } else if let icon = candidate.icon {
                Image(nsImage: icon).resizable().frame(width: 48, height: 48)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 130)
    }

    @ViewBuilder private var badge: some View {
        if let position {
            Text(position, format: .number)
                .font(.callout.bold().monospacedDigit())
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(.tint, in: .circle)
                .padding(6)
        }
    }
}
