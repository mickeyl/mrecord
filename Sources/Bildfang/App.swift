import AppKit
import Core
@preconcurrency import ScreenCaptureKit

@main @MainActor
final class App: NSObject, NSApplicationDelegate {
    static let shared = App()
    static func main() {
        let app = NSApplication.shared
        app.delegate = shared
        app.run()
    }

    enum State: String { case idle, area, screen, windows, starting, recording, stopping }
    let control = Control()
    let overlays = Overlays()
    let windowPicker = WindowPicker()
    private let pulse = Pulse()
    var session: Session?
    var editors = [URL: Editor]()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    var state = State.idle { didSet { refresh() } }

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.button?.target = self
        item.button?.action = #selector(menu)
        refresh()
        control.install()
    }

    func application(_ sender: NSApplication, open urls: [URL]) {
        for url in urls where url.pathExtension.lowercased() == "mp4" { edit(url) }
    }

    func edit(_ url: URL) {
        if let editor = editors[url] {
            editor.activate()
            return
        }
        let editor = Editor(url: url) { self.editors[url] = nil }
        editors[url] = editor
        editor.show()
    }

    func refresh() {
        let active = state == .recording || state == .stopping
        item.button?.image = Mark.image(recording: active)
        if state == .recording {
            pulse.start { [weak item] in item?.button?.image = $0 }
        } else {
            pulse.stop()
        }
        item.button?.toolTip = active ? R.L.Menu_STOP : R.L.Menu_HEADER
    }

    @objc func menu() {
        if state == .recording {
            _ = handle(.stop)
            return
        }
        let menu = NSMenu()
        func add(_ title: String, _ symbol: String, _ key: String, _ action: Selector?, _ command: Command? = nil) {
            let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            entry.keyEquivalentModifierMask = []
            entry.target = self
            entry.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            entry.representedObject = command
        }
        switch state {
            case .idle:
                menu.addItem(.sectionHeader(title: R.L.Menu_HEADER))
                add(R.L.Menu_AREA, "viewfinder", "a", #selector(choose), .area)
                add(R.L.Menu_SCREEN, "display", "b", #selector(choose), .screen)
                add(R.L.Menu_WINDOWS, "macwindow.on.rectangle", "c", #selector(choose), .windows)
            case .area, .screen, .windows: add(R.L.Menu_CANCEL, "xmark", "", #selector(cancel))
            case .starting: add(R.L.Windows_CANCEL, "xmark", "", #selector(cancelStart))
            case .stopping: add(R.L.Menu_FINISH, "clock", "", nil)
            default: add(R.L.Menu_BUSY, "clock", "", nil)
        }
        menu.addItem(.separator())
        add(R.L.Menu_FILES, "folder", "", #selector(files))
        add(R.L.Menu_LOGIN, "person.crop.circle", "", #selector(toggleLoginItem))
        menu.items.last?.state = LoginItem.enabled ? .on : .off
        menu.addItem(.separator())
        add(R.L.Menu_ABOUT, "info.circle", "", #selector(about))
        if session == nil { add(R.L.Menu_QUIT, "power", "", #selector(quit)) }
        if let button = item.button {
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY + 4), in: button)
        }
    }

    @objc func files() {
        do {
            try FileManager.default.createDirectory(at: Session.folder, withIntermediateDirectories: true)
            NSWorkspace.shared.open(Session.folder)
        } catch { alert(error) }
    }
    @objc func about() { About.show() }
    @objc func toggleLoginItem() {
        do { try LoginItem.toggle() } catch { alert(error) }
    }
    // Quitting while recording would leave an unfinished movie behind.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        session == nil ? .terminateNow : .terminateCancel
    }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func choose(_ sender: NSMenuItem) {
        if let command = sender.representedObject as? Command {
            Task { _ = handle(command) }
        }
    }
    @objc func cancel() {
        overlays.hide()
        windowPicker.hide()
        state = .idle
    }

    @objc func cancelStart() { _ = handle(.stop) }

    func handle(_ command: Command, display: UInt32? = nil) -> String {
        switch command {
            case .status: break
            case .toggle where state == .idle:
                Task {
                    NSApp.activate()
                    menu()
                }
                return "menu"
            case .toggle where [.area, .screen, .windows].contains(state): cancel()
            case .stop, .toggle:
                if state == .starting, session == nil {
                    cancel()
                    break
                }
                guard state == .recording || state == .starting, let session else { return "error: \(state.rawValue) — try mrecord status" }
                state = .stopping
                Task { await session.stop() }
            default:
                guard state == .idle else {
                    return "error: \(state.rawValue) — finish the current selection or recording first"
                }
                state = State(rawValue: command.rawValue)!
                Task { select(command, display: display) }
        }
        return state.rawValue
    }

    func alert(_ error: Error) {
        NSApp.activate()
        NSAlert(error: error).runModal()
    }
}
