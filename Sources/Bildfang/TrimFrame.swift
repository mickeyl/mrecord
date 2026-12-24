import SwiftUI

/// Dims what will be cut off and frames the rest.
struct TrimFrame: View {
    let start: CGFloat
    let end: CGFloat

    var body: some View {
        GeometryReader { geometry in
            let handle = Timeline.handle
            ZStack(alignment: .topLeading) {
                Color.black.opacity(0.65).frame(width: max(0, start - handle))
                    .padding(.leading, handle)
                    .frame(width: max(0, start), alignment: .leading).clipped()
                Color.black.opacity(0.65).frame(width: max(0, geometry.size.width - end - handle)).offset(x: end)
                Rectangle().strokeBorder(.yellow, lineWidth: 2.5)
                    .frame(width: max(0, end - start) + 4).offset(x: start - 2)
                grip("chevron.compact.left", leading: true).offset(x: start - handle)
                grip("chevron.compact.right", leading: false).offset(x: end)
            }
        }
    }

    private func grip(_ symbol: String, leading: Bool) -> some View {
        UnevenRoundedRectangle(
            topLeadingRadius: leading ? 5 : 0, bottomLeadingRadius: leading ? 5 : 0,
            bottomTrailingRadius: leading ? 0 : 5, topTrailingRadius: leading ? 0 : 5
        )
        .fill(.yellow)
        .overlay { Image(systemName: symbol).font(.system(size: 15, weight: .bold)).foregroundStyle(.black) }
        .frame(width: Timeline.handle)
        .pointerStyle(.frameResize(position: leading ? .leading : .trailing))
    }
}
