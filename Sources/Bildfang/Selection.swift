import AppKit
import Core
@preconcurrency import ScreenCaptureKit

extension App: SCContentSharingPickerObserver {
    func select(_ command: Command, display: UInt32?) {
        NSApp.activate()
        if command == .screen, display == nil {
            presentScreenPicker()
            return
        }
        guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
            cancel()
            explainPermission()
            return
        }
        if let display {
            capture(display, crop: nil)
        } else if command == .windows {
            windowPicker.show(
                { [self] windows, audio in
                    windowPicker.hide()
                    start(windows.map { .init($0) }, audio: audio)
                }, cancel: cancel,
                failed: { [self] in
                    cancel()
                    alert($0)
                })
        } else {
            area.show(capture, cancel: cancel)
        }
    }

    private func explainPermission() {
        let alert = NSAlert()
        alert.messageText = R.L.Recorder_PERMISSION
        alert.addButton(withTitle: R.L.Recorder_SETTINGS)
        alert.addButton(withTitle: R.L.Windows_CANCEL)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        NSWorkspace.shared.open(
            URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
    }

    private func presentScreenPicker() {
        var config = SCContentSharingPickerConfiguration()
        config.allowedPickerModes = .singleDisplay
        config.allowsChangingSelectedContent = false
        picker.defaultConfiguration = config
        picker.isActive = true
        picker.present(using: .display)
    }

    private func capture(_ id: CGDirectDisplayID, crop: CGRect?) {
        area.hide()
        state = .starting
        Task {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                guard state == .starting else { return }
                guard let display = content.displays.first(where: { $0.displayID == id }) else {
                    throw Failure(R.L.Recorder_DISPLAY)
                }
                start([.init(SCContentFilter(display: display, excludingWindows: []), crop: crop)])
            } catch {
                cancel()
                alert(error)
            }
        }
    }

    nonisolated func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) {
        Task { @MainActor in if state == .screen { cancel() } }
    }
    nonisolated func contentSharingPickerStartDidFailWithError(_ error: Error) {
        Task { @MainActor in
            guard state == .screen else { return }
            cancel()
            alert(error)
        }
    }
    nonisolated func contentSharingPicker(
        _ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter, for stream: SCStream?
    ) {
        Task { @MainActor in
            guard state == .screen else { return }
            start([.init(filter)])
        }
    }

    func start(_ sources: [Recorder.Source], audio: SCContentFilter? = nil) {
        state = .starting
        let current = Session()
        session = current
        let url = current.url
        Task {
            do {
                try await current.start(sources, audio: audio) { event in
                    guard let current = self.session, current.url == url else { return }
                    self.receive(event, from: current)
                }
            } catch {
                session = nil
                cancel()
                alert(Failure(error))
            }
        }
    }

    private func receive(_ event: Recorder.Event, from current: Session) {
        switch event {
            case .started:
                if state == .starting { state = .recording }
            case .finished(let error, let usable):
                session = nil
                cancel()
                if usable { edit(current.url) }
                if let error { alert(Failure(error)) }
        }
    }
}
