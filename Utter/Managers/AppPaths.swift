import Foundation
import AppKit

/// Where Utter keeps its files
enum AppPaths {
    static let supportDirectory: URL = {
        if DocsMode.isOn, let dir = ProcessInfo.processInfo.environment["UTTER_SUPPORT_DIR"] {
            return URL(fileURLWithPath: dir, isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Utter", isDirectory: true)
    }()
}

/// Debug-only mode that renders the app's screens to PNGs for the README.
/// Uses a throwaway data folder, skips the model and update checks. Always off in release builds.
enum DocsMode {
    #if DEBUG
    static let isOn = ProcessInfo.processInfo.environment["UTTER_DOCS_RENDER"] == "1"
    #else
    static let isOn = false
    #endif
    /// Pre-filled values for screenshots (debug render only)
    nonisolated(unsafe) static var searchQuery = ""
    nonisolated(unsafe) static var fixPrefill: (wrote: String, said: String) = ("", "")
}

