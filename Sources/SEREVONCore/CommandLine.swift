import AppKit

public enum SerevonApp {
    /// Text to print for a non-GUI invocation, or nil when the app should open.
    static func output(for arguments: [String]) -> String? {
        arguments.contains("--version") ? "SEREVON \(AppVersion.current)" : nil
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
        app.run()  // blocks until quit, so `delegate` outlives the weak reference
    }
}
