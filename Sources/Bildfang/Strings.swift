import Foundation

enum R {
    enum L {
        static let Menu_AREA = NSLocalizedString("Menu_AREA", comment: "")
        static let Menu_SCREEN = NSLocalizedString("Menu_SCREEN", comment: "")
        static let Menu_WINDOWS = NSLocalizedString("Menu_WINDOWS", comment: "")
        static let Menu_STOP = NSLocalizedString("Menu_STOP", comment: "")
        static let Menu_QUIT = NSLocalizedString("Menu_QUIT", comment: "")
        static let Menu_ABOUT = NSLocalizedString("Menu_ABOUT", comment: "")
        static let Menu_LOGIN = NSLocalizedString("Menu_LOGIN", comment: "")
        static let Menu_FILES = NSLocalizedString("Menu_FILES", comment: "")
        static let Menu_BUSY = NSLocalizedString("Menu_BUSY", comment: "")
        static let Menu_FINISH = NSLocalizedString("Menu_FINISH", comment: "")
        static let Menu_CANCEL = NSLocalizedString("Menu_CANCEL", comment: "")
        static let Menu_HEADER = NSLocalizedString("Menu_HEADER", comment: "")
        static let Menu_CONFLICT = NSLocalizedString("Menu_CONFLICT", comment: "")
        static let Screen_HINT = NSLocalizedString("Screen_HINT", comment: "")
        static let Area_HINT = NSLocalizedString("Area_HINT", comment: "")
        static let Recorder_PERMISSION = NSLocalizedString("Recorder_PERMISSION", comment: "")
        static let Recorder_SETTINGS = NSLocalizedString("Recorder_SETTINGS", comment: "")
        static let Recorder_DISPLAY = NSLocalizedString("Recorder_DISPLAY", comment: "")
        static let Editor_EXPORT = NSLocalizedString("Editor_EXPORT", comment: "")
        static let Editor_RESET = NSLocalizedString("Editor_RESET", comment: "")
        static let Editor_START = NSLocalizedString("Editor_START", comment: "")
        static let Editor_END = NSLocalizedString("Editor_END", comment: "")
        static let Editor_PLAY = NSLocalizedString("Editor_PLAY", comment: "")
        static let Editor_BACK = NSLocalizedString("Editor_BACK", comment: "")
        static let Editor_FORWARD = NSLocalizedString("Editor_FORWARD", comment: "")
        static let Editor_LENGTH = NSLocalizedString("Editor_LENGTH", comment: "")
        static let Editor_POSITION = NSLocalizedString("Editor_POSITION", comment: "")
        static let Editor_SAVING = NSLocalizedString("Editor_SAVING", comment: "")
        static let Editor_ORIGINAL = NSLocalizedString("Editor_ORIGINAL", comment: "")
        static let Editor_FAILED = NSLocalizedString("Editor_FAILED", comment: "")
        static let Editor_AUDIO = NSLocalizedString("Editor_AUDIO", comment: "")
        static let Windows_TITLE = NSLocalizedString("Windows_TITLE", comment: "")
        static let Windows_HINT = NSLocalizedString("Windows_HINT", comment: "")
        static let Windows_RECORD = NSLocalizedString("Windows_RECORD", comment: "")
        static let Windows_CANCEL = NSLocalizedString("Windows_CANCEL", comment: "")
        static let Windows_EMPTY = NSLocalizedString("Windows_EMPTY", comment: "")
        static let Recorder_PICTURE = NSLocalizedString("Recorder_PICTURE", comment: "")
        static func Recorder_LOST(_ reason: String) -> String {
            String(format: NSLocalizedString("Recorder_LOST", comment: ""), reason)
        }
        static let Limit_TITLE = NSLocalizedString("Limit_TITLE", comment: "")
        static let Limit_NONE = NSLocalizedString("Limit_NONE", comment: "")
        static func Limit_EXPECTED(_ size: String) -> String {
            String(format: NSLocalizedString("Limit_EXPECTED", comment: ""), size)
        }
        static let Limit_INVALID = NSLocalizedString("Limit_INVALID", comment: "")
        static func Limit_SMALL(_ size: String) -> String {
            String(format: NSLocalizedString("Limit_SMALL", comment: ""), size)
        }
        static let Limit_MISSED = NSLocalizedString("Limit_MISSED", comment: "")
        static let About_CREDITS = NSLocalizedString("About_CREDITS", comment: "")
        static let About_MORE = NSLocalizedString("About_MORE", comment: "")
        static let About_SOURCE = NSLocalizedString("About_SOURCE", comment: "")
        static let Control_PORT = NSLocalizedString("Control_PORT", comment: "")
    }
}
