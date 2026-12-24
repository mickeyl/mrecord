import AppKit
@preconcurrency import ScreenCaptureKit
import SwiftUI

@MainActor
final class WindowPicker: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var cancelled: (() -> Void)?

    func show(
        _ completion: @escaping ([SCWindow], SCContentFilter?) -> Void, cancel: @escaping () -> Void,
        failed: @escaping (Error) -> Void
    ) {
        let selection = WindowSelection()
        let grid = WindowGrid(
            selection: selection, record: { completion(selection.windows, selection.audio) }, cancel: cancel)
        let window = NSWindow(contentViewController: NSHostingController(rootView: grid))
        window.title = R.L.Windows_TITLE
        window.styleMask = [.titled, .closable, .resizable]
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 860, height: 580))
        window.delegate = self
        window.level = .floating
        window.center()
        cancelled = cancel
        self.window = window
        window.makeKeyAndOrderFront(nil)
        Task {
            do { try await selection.load() } catch {
                if self.window === window { failed(error) }
            }
        }
    }

    func hide() {
        cancelled = nil
        window?.orderOut(nil)
        window = nil
    }

    func windowWillClose(_ notification: Notification) { cancelled?() }
}
