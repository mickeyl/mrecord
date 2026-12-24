import AppKit
import Carbon
import Core

@MainActor
final class Control {
    private var port: CFMessagePort?
    private var hotKey: EventHotKeyRef?

    func install() {
        port = CFMessagePortCreateLocal(
            nil, portName as CFString,
            { _, id, data, _ in
                guard let data, let command = Command(rawValue: String(decoding: data as Data, as: UTF8.self)) else {
                    return nil
                }
                let reply = MainActor.assumeIsolated {
                    App.shared.handle(command, display: id == 0 ? nil : UInt32(bitPattern: id))
                }
                return .passRetained(Data(reply.utf8) as CFData)
            }, nil, nil)
        if let port {
            CFRunLoopAddSource(CFRunLoopGetMain(), CFMessagePortCreateRunLoopSource(nil, port, 0), .commonModes)
        } else {
            App.shared.alert(Failure(R.L.Control_PORT))
        }

        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, _ in
                Task { @MainActor in _ = App.shared.handle(.toggle) }
                return noErr
            }, 1, &event, nil, nil)
        let result = RegisterEventHotKey(
            UInt32(kVK_ANSI_R), UInt32(controlKey | optionKey | cmdKey),
            EventHotKeyID(signature: 0x4D52_4543, id: 1),
            GetApplicationEventTarget(), 0, &hotKey)
        if result != noErr { App.shared.alert(Failure(R.L.Menu_CONFLICT)) }
    }
}
