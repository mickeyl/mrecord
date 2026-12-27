import AppKit

@MainActor
enum About {
    private static let links = [
        (R.L.About_MORE, "https://www.vanille.de/"),
        (R.L.About_SOURCE, "https://github.com/mickeyl/mrecord")
    ]

    static func show() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        // macOS may refuse the activation and leave the panel behind other apps.
        for case let panel as NSPanel in NSApp.windows where panel.isVisible && panel.styleMask.contains(.titled) {
            panel.orderFrontRegardless()
        }
    }

    private static var credits: NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.paragraphSpacing = 4
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: style
        ]
        let text = NSMutableAttributedString(string: R.L.About_CREDITS, attributes: base)
        for (title, address) in links {
            text.append(NSAttributedString(string: "\n", attributes: base))
            var attributes = base
            attributes[.link] = URL(string: address)
            text.append(NSAttributedString(string: title, attributes: attributes))
        }
        return text
    }
}
