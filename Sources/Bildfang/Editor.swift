import AVFoundation
import Core
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class Editor: NSObject, NSWindowDelegate {
    private static let smallest = NSSize(width: 560, height: EditorView.controlsHeight + 200)

    private let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 720, height: 600),
        styleMask: [.titled, .closable, .resizable, .miniaturizable],
        backing: .buffered, defer: false)
    private let playback: Playback
    private let url: URL
    private let closed: () -> Void

    init(url: URL, closed: @escaping () -> Void) {
        self.url = url
        self.closed = closed
        playback = Playback(url: url)
        super.init()
    }

    func show() {
        window.title = url.lastPathComponent
        window.representedURL = url
        window.isReleasedWhenClosed = false
        window.delegate = self
        // Pictures are easier to judge in dark surroundings.
        window.appearance = NSAppearance(named: .darkAqua)
        window.titlebarAppearsTransparent = true
        window.contentMinSize = Self.smallest
        let content = DirectHostingView(
            rootView: EditorView(
                playback: playback, reveal: { [weak self] in self?.reveal() },
                export: { [weak self] in self?.save() }))
        content.sizingOptions = []
        window.contentView = content
        window.center()
        Task {
            await fitToMovie()
            activate()
            do {
                try await playback.load()
                if try await AVURLAsset(url: url).loadTracks(withMediaType: .audio).isEmpty {
                    App.shared.alert(Failure(R.L.Editor_AUDIO))
                }
            } catch { App.shared.alert(error) }
        }
    }

    /// Opens at one movie pixel per screen pixel where the screen allows it, since a scaled preview looks blurry.
    private func fitToMovie() async {
        guard let track = try? await AVURLAsset(url: url).loadTracks(withMediaType: .video).first,
            let pixels = try? await track.load(.naturalSize), pixels.width > 0, pixels.height > 0,
            let screen = Self.screen
        else { return }
        let controls = EditorView.controlsHeight
        let available = window.contentRect(forFrameRect: screen.visibleFrame).size
        let natural = CGSize(
            width: pixels.width / screen.backingScaleFactor, height: pixels.height / screen.backingScaleFactor)
        let factor = min(
            1, available.width * 0.95 / natural.width, (available.height * 0.95 - controls) / natural.height)
        window.setContentSize(
            NSSize(
                width: max(Self.smallest.width, natural.width * factor),
                height: max(Self.smallest.height, natural.height * factor + controls)))
        window.setFrameOrigin(
            NSPoint(
                x: (screen.visibleFrame.midX - window.frame.width / 2).rounded(),
                y: (screen.visibleFrame.midY - window.frame.height / 2).rounded()))
    }

    /// The display in use, which is not necessarily the one with the key window of a menu-bar app.
    private static var screen: NSScreen? {
        NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? .main
    }

    func activate() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        // macOS may refuse to activate a menu-bar app, and the editor would open behind all other windows.
        window.orderFrontRegardless()
    }

    func windowWillClose(_ notification: Notification) {
        playback.close()
        closed()
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool { !playback.exporting }
    private func reveal() { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    private func save() {
        playback.pause()
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.mpeg4Movie]
        panel.nameFieldStringValue = url.deletingPathExtension().lastPathComponent + "-cut.mp4"
        let trim = playback.trim
        let share = trim.duration > 0 ? trim.length / trim.duration : 1
        let limit = SizeLimit(expected: (try? Movie.estimate(url, share: share)) ?? 0)
        panel.accessoryView = limit.view
        panel.delegate = limit
        panel.beginSheetModal(for: window) { [self] response in
            guard response == .OK, let target = panel.url else { return }
            guard target.standardizedFileURL != url.standardizedFileURL else {
                App.shared.alert(Failure(R.L.Editor_FAILED))
                return
            }
            Task { await write(to: target, limit: limit.bytes) }
        }
    }

    private func write(to target: URL, limit: Int?) async {
        playback.exporting = true
        defer { playback.exporting = false }
        let trim = playback.trim
        do {
            try await Movie.export(
                url, from: trim.start > 0 ? Playback.cm(trim.start) : .invalid,
                to: trim.end < trim.duration ? Playback.cm(trim.end) : .invalid, limit: limit, destination: target)
            NSWorkspace.shared.activateFileViewerSelecting([target])
        } catch { App.shared.alert(Failure(error)) }
    }
}
