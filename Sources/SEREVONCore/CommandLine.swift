import AppKit
import Playback

public enum SerevonApp {
    /// Text to print for a non-GUI invocation, or nil when the app should open.
    static func output(for arguments: [String]) -> String? {
        let flags = arguments.dropFirst()
        if flags.contains("--version") { return "SEREVON \(AppVersion.current)" }
        if flags.contains("--formats") { return PlaybackModule.supportedPathExtensions.sorted().joined(separator: "\n") }
        return nil
    }

    @MainActor
    public static func main(arguments: [String]) {
        if let text = output(for: arguments) {
            print(text)
            exit(0)
        }
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        // NSApplication.delegate is weak; keep it alive for the whole run.
        withExtendedLifetime(delegate) { app.run() }
    }
}
