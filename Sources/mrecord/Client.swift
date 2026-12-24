import AppKit
import ArgumentParser
import Core

@main
struct Client: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "mrecord",
        abstract: "Control Bildfang in the current Mac login session.",
        discussion: """
            mrecord screen     Pick a display and record with system audio.
            mrecord displays   List IDs and names. Use mrecord screen --display ID.
            mrecord stop       Finish recording and open the trim editor. Cancels while starting.
            Originals stay in ~/Movies/Bildfang. Commands launch the app if needed.
            Exit 0 for accepted commands, 1 for unavailable app, 2 for invalid state, 64 for usage.
            """, version: version)
    @Argument(help: "displays | area | screen | windows | stop | status | toggle")
    var action: String

    @Option(help: "Record the specified display directly. Requires screen recording permission.")
    var display: UInt32?

    @Flag(help: "Output the display list as JSON.")
    var json = false

    struct Display: Codable {
        let id: UInt32
        let name: String
    }

    @MainActor mutating func run() async throws {
        guard !json || action == "displays" else { throw ValidationError("Try mrecord displays --json.") }
        guard display == nil || action == "screen" else { throw ValidationError("Try mrecord screen --display ID.") }
        if action == "displays" || display != nil {
            let screens = NSScreen.screens.compactMap { screen -> Display? in
                guard let id = screen.deviceDescription[.init("NSScreenNumber")] as? UInt32 else { return nil }
                return Display(id: id, name: screen.localizedName)
            }
            if action == "displays" {
                if json {
                    print(String(decoding: try JSONEncoder().encode(screens), as: UTF8.self))
                } else {
                    screens.forEach { print("\($0.id)\t\($0.name)") }
                }
                return
            }
            guard screens.contains(where: { $0.id == display }) else {
                throw ValidationError("Display unavailable. Try mrecord displays.")
            }
        }
        guard let command = Command(rawValue: action) else {
            throw ValidationError("Unknown command ‘\(action)’. Try mrecord area.")
        }
        let name = portName as CFString
        var port = CFMessagePortCreateRemote(nil, name)
        if port == nil {
            guard let app = Self.enclosingApp ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
            else { throw CleanExitFailure.unavailable }
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            for attempt in 0..<50 {
                // Launch Services briefly refuses to start an app whose previous instance is still quitting.
                if attempt % 10 == 0 {
                    _ = try? await NSWorkspace.shared.openApplication(at: app, configuration: config)
                }
                port = CFMessagePortCreateRemote(nil, name)
                if port != nil { break }
                try await Task.sleep(for: .milliseconds(100))
            }
        }
        var result: Unmanaged<CFData>?
        guard let port,
            CFMessagePortSendRequest(
                port, Int32(bitPattern: display ?? 0), Data(command.rawValue.utf8) as CFData, 2, 3,
                CFRunLoopMode.defaultMode.rawValue, &result) == 0,
            let data = result?.takeRetainedValue()
        else { throw CleanExitFailure.unavailable }
        let reply = String(decoding: data as Data, as: UTF8.self)
        if reply.hasPrefix("error") {
            FileHandle.standardError.write(Data((reply + "\n").utf8))
            throw ExitCode(2)
        }
        print(reply)
    }

    /// The client ships inside the app and is usually reached through a symbolic link in the PATH.
    private static var enclosingApp: URL? {
        let app = Bundle.main.executableURL!.resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return app.pathExtension == "app" ? app : nil
    }

    enum CleanExitFailure: LocalizedError {
        case unavailable
        var errorDescription: String? { "Open Bildfang.app and retry mrecord status." }
    }
}
