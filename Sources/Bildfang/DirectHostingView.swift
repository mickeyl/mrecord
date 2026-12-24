import SwiftUI

/// The editor can open without focus, and the first click should then already grab a handle.
final class DirectHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
