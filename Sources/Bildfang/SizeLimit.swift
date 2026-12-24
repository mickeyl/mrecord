import AppKit
import SwiftUI

/// Optional maximum file size in the save panel.
@MainActor
final class SizeLimit: NSObject, NSOpenSavePanelDelegate {
    @Observable
    final class Entry { var text = "" }

    private let entry = Entry()
    let view: NSView

    init(expected: Int) {
        let view = NSHostingView(rootView: Field(entry: entry, expected: expected))
        view.frame.size = view.fittingSize
        self.view = view
    }

    /// Mail providers count megabytes differently, a million bytes is safe with all of them.
    var bytes: Int? { megabytes.map { Int($0 * 1_000_000) } }

    private var text: String { entry.text.trimmingCharacters(in: .whitespaces) }

    private var megabytes: Double? {
        guard let value = Double(text.replacing(",", with: ".")), value.isFinite, (0.01...1_000_000).contains(value)
        else { return nil }
        return value
    }

    func panel(_ sender: Any, validate url: URL) throws {
        if !text.isEmpty, megabytes == nil { throw Failure(R.L.Limit_INVALID) }
    }
}

extension SizeLimit {
    private struct Field: View {
        @Bindable var entry: Entry
        let expected: Int

        var body: some View {
            HStack(spacing: 6) {
                Text(R.L.Limit_TITLE)
                TextField("", text: $entry.text, prompt: Text(R.L.Limit_NONE))
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .frame(width: 90)
                    .accessibilityLabel(R.L.Limit_TITLE)
                Text("MB")
                Text(R.L.Limit_EXPECTED(expected.formatted(.byteCount(style: .file))))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 8)
            }
            .fixedSize()
            .padding(12)
        }
    }
}
