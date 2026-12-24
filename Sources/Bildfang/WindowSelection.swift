import AppKit
import Observation
@preconcurrency import ScreenCaptureKit

@MainActor @Observable
final class WindowSelection {
    struct Candidate: Identifiable {
        let window: SCWindow
        let app: String
        let icon: NSImage?
        var id: CGWindowID { window.windowID }
        var title: String {
            guard let title = window.title, !title.isEmpty else { return app }
            return title
        }
    }

    private static let previewSize: CGFloat = 480

    private(set) var candidates = [Candidate]()
    private(set) var previews = [CGWindowID: NSImage]()
    private(set) var chosen = [CGWindowID]()
    private(set) var loaded = false
    @ObservationIgnored private var displays = [SCDisplay]()

    var windows: [SCWindow] { chosen.compactMap { id in candidates.first { $0.id == id }?.window } }

    /// All apps share one filter, otherwise two windows of the same app would double its sound.
    var audio: SCContentFilter? {
        guard let display = displays.first else { return nil }
        let apps = windows.compactMap(\.owningApplication).reduce(into: [pid_t: SCRunningApplication]()) {
            $0[$1.processID] = $1
        }
        return SCContentFilter(display: display, including: Array(apps.values), exceptingWindows: [])
    }

    func position(of candidate: Candidate) -> Int? { chosen.firstIndex(of: candidate.id).map { $0 + 1 } }

    func toggle(_ candidate: Candidate) {
        if let index = chosen.firstIndex(of: candidate.id) {
            chosen.remove(at: index)
        } else {
            chosen.append(candidate.id)
        }
    }

    func load() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
        displays = content.displays
        candidates = content.windows.compactMap(Self.candidate).sorted {
            let order = $0.app.localizedStandardCompare($1.app)
            return order == .orderedSame
                ? $0.title.localizedStandardCompare($1.title) == .orderedAscending : order == .orderedAscending
        }
        loaded = true
        await withTaskGroup(of: Void.self) { group in
            for candidate in candidates { group.addTask { await self.preview(candidate) } }
        }
    }

    private static func candidate(_ window: SCWindow) -> Candidate? {
        guard window.windowLayer == 0, window.isOnScreen, window.frame.width >= 100, window.frame.height >= 60,
            let app = window.owningApplication, !app.applicationName.isEmpty,
            app.processID != ProcessInfo.processInfo.processIdentifier
        else { return nil }
        return Candidate(
            window: window, app: app.applicationName,
            icon: NSRunningApplication(processIdentifier: app.processID)?.icon)
    }

    private func preview(_ candidate: Candidate) async {
        let filter = SCContentFilter(desktopIndependentWindow: candidate.window)
        let size = filter.contentRect.size
        let factor = min(CGFloat(filter.pointPixelScale), Self.previewSize / max(size.width, size.height))
        let config = SCStreamConfiguration()
        config.width = max(1, Int(size.width * factor))
        config.height = max(1, Int(size.height * factor))
        config.ignoreShadowsSingleWindow = true
        config.showsCursor = false
        // A window without a picture stays selectable through its icon and title.
        guard let image = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        else { return }
        previews[candidate.id] = NSImage(cgImage: image, size: .zero)
    }
}
