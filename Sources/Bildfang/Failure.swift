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
                case Movie.Problem.limitTooSmall(let needed):
                    R.L.Limit_SMALL((needed + 50_000).formatted(.byteCount(style: .file)))
                case Movie.Problem.limitMissed: R.L.Limit_MISSED
                default: error.localizedDescription
            }
    }
}
