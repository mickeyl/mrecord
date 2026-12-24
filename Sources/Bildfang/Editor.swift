import AVKit
import Core
import UniformTypeIdentifiers

@MainActor
final class Editor: NSObject, NSWindowDelegate {
    private let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 720, height: 456),
        styleMask: [.titled, .closable, .resizable, .miniaturizable],
        backing: .buffered, defer: false)
    private let player = AVPlayerView()
    private let item: AVPlayerItem
    private let url: URL
    private let closed: () -> Void
    private lazy var trim = NSButton(title: R.L.Editor_TRIM, target: self, action: #selector(beginTrim))
    private lazy var export = NSButton(title: R.L.Editor_EXPORT, target: self, action: #selector(save))
    private var exporting = false

    init(url: URL, closed: @escaping () -> Void) {
        self.url = url
        self.closed = closed
        item = AVPlayerItem(url: url)
        super.init()
    }

    func show() {
        window.title = url.lastPathComponent
        window.representedURL = url
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.minSize = NSSize(width: 490, height: 300)
        player.player = AVPlayer(playerItem: item)
        player.showsFullScreenToggleButton = false
        export.keyEquivalent = "\r"
        let original = NSButton(title: R.L.Editor_ORIGINAL, target: self, action: #selector(reveal))
        let controls = NSStackView(views: [original, NSView(), trim, export])
        controls.orientation = .horizontal
        controls.edgeInsets = NSEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        window.contentView = Self.stack(player, above: controls)
        window.setContentSize(NSSize(width: 720, height: 456))
        window.center()
        Task {
            await fitToMovie()
            activate()
            do {
                if try await item.asset.loadTracks(withMediaType: .audio).isEmpty {
                    App.shared.alert(Failure(R.L.Editor_AUDIO))
                }
            } catch { App.shared.alert(error) }
        }
    }

    /// A stack view leaves the width of the player open, since it has no intrinsic size, and may collapse it.
    private static func stack(_ player: NSView, above controls: NSView) -> NSView {
        let content = NSView()
        for view in [player, controls] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
            NSLayoutConstraint.activate([
                view.leadingAnchor.constraint(equalTo: content.leadingAnchor),
                view.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            ])
        }
        controls.setContentHuggingPriority(.required, for: .vertical)
        NSLayoutConstraint.activate([
            player.topAnchor.constraint(equalTo: content.topAnchor),
            player.bottomAnchor.constraint(equalTo: controls.topAnchor),
            controls.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
        return content
    }

    /// Opens at one movie pixel per screen pixel where the screen allows it, since a scaled preview looks blurry.
    private func fitToMovie() async {
        guard let track = try? await item.asset.loadTracks(withMediaType: .video).first,
            let pixels = try? await track.load(.naturalSize), pixels.width > 0, pixels.height > 0,
            let screen = Self.screen, let content = window.contentView
        else { return }
        content.layoutSubtreeIfNeeded()
        let controls = content.frame.height - player.frame.height
        let available = window.contentRect(forFrameRect: screen.visibleFrame).size
        let natural = CGSize(
            width: pixels.width / screen.backingScaleFactor, height: pixels.height / screen.backingScaleFactor)
        let factor = min(
            1, available.width * 0.95 / natural.width, (available.height * 0.95 - controls) / natural.height)
        window.setContentSize(
            NSSize(width: max(490, natural.width * factor), height: max(300, natural.height * factor + controls)))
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
        player.player?.pause()
        player.player = nil
        closed()
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool { !exporting }
    @objc private func reveal() { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    @objc private func beginTrim() {
        guard player.canBeginTrimming else {
            NSSound.beep()
            return
        }
        player.player?.pause()
        trim.isEnabled = false
        export.isEnabled = false
        player.beginTrimming { [weak self] _ in
            Task { @MainActor in
                self?.trim.isEnabled = true
                self?.export.isEnabled = true
            }
        }
    }

    @objc private func save() {
        player.player?.pause()
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.mpeg4Movie]
        panel.nameFieldStringValue = url.deletingPathExtension().lastPathComponent + "-cut.mp4"
        panel.beginSheetModal(for: window) { [self] response in
            guard response == .OK, let target = panel.url else { return }
            guard target.standardizedFileURL != url.standardizedFileURL else {
                App.shared.alert(Failure(R.L.Editor_FAILED))
                return
            }
            Task { await write(to: target) }
        }
    }

    private func write(to target: URL) async {
        exporting = true
        trim.isEnabled = false
        export.isEnabled = false
        export.title = R.L.Editor_SAVING
        defer {
            exporting = false
            trim.isEnabled = true
            export.isEnabled = true
            export.title = R.L.Editor_EXPORT
        }
        do {
            let start = item.reversePlaybackEndTime
            let end = item.forwardPlaybackEndTime
            try await Movie.export(url, from: start, to: end, destination: target)
            NSWorkspace.shared.activateFileViewerSelecting([target])
        } catch { App.shared.alert(error) }
    }
}
