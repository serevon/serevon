import Foundation

public enum AppVersion {
    static let bundleIdentifier = "io.github.serevon.SEREVON"

    /// Only our own bundle's version counts; `swift run` and test hosts have other bundles.
    static func version(of bundle: Bundle) -> String {
        guard bundle.bundleIdentifier == bundleIdentifier,
              let version = bundle.infoDictionary?["CFBundleShortVersionString"] as? String
        else { return "0.0.0-dev" }
        return version
    }

    public static var current: String { version(of: .main) }
}
