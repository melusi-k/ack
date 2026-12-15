import Foundation

/// Whether this launch asked for the diagnostics a capture prints on screen.
///
/// The notes exist so a screenshot can say what the store sent and what the app did with it: how many
/// pages a search read before the budget ran out, what the catalogue asked for, what the bag restored
/// at launch. They are diagnostics, and a DEBUG build is what a tester installs, so a note that is only
/// compiled into debug builds still lands in front of someone shopping. They are off unless the launch
/// asks for them with `-captureNotes`, which the capture workflows pass and nothing else does.
enum CaptureNotes {
    static var isOn: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-captureNotes")
        #else
        false
        #endif
    }
}
