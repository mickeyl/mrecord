import Core
import Foundation

struct Failure: LocalizedError {
    let errorDescription: String?

    init(_ message: String) { errorDescription = message }

    init(_ error: Error) {
        errorDescription = error is Recorder.Problem ? R.L.Recorder_PICTURE : error.localizedDescription
    }
}
