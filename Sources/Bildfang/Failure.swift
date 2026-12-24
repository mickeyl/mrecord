import Core
import Foundation

struct Failure: LocalizedError {
    let errorDescription: String?

    init(_ message: String) { errorDescription = message }

    init(_ error: Error) {
        errorDescription =
            switch error {
                case Recorder.Problem.noPicture: R.L.Recorder_PICTURE
                case Recorder.Problem.lostWindow(let cause): R.L.Recorder_LOST(cause.localizedDescription)
                default: error.localizedDescription
            }
    }
}
