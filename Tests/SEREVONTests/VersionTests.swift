import Foundation
import Testing
@testable import SEREVONCore

@Test func versionFallsBackOutsideABundle() {
    #expect(AppVersion.current == "0.0.0-dev")
}

@Test func versionFlagPrintsVersionLine() {
    #expect(SerevonApp.output(for: ["x", "--version"]) == "SEREVON 0.0.0-dev")
    #expect(SerevonApp.output(for: ["x"]) == nil)
    #expect(SerevonApp.output(for: ["--version"]) == nil)  // argv[0] never counts
}

@Test func formatsFlagListsSortedExtensions() throws {
    let lines = try #require(SerevonApp.output(for: ["x", "--formats"])).split(separator: "\n").map(String.init)
    #expect(lines == lines.sorted() && lines.contains("flac") && lines.contains("dsf"))
    #expect(SerevonApp.output(for: ["--formats"]) == nil)
}

private func bundle(id: String) throws -> Bundle {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString).appendingPathComponent("X.bundle/Contents")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let plist: [String: String] = ["CFBundleIdentifier": id, "CFBundleShortVersionString": "1.2.3"]
    try (plist as NSDictionary).write(to: dir.appendingPathComponent("Info.plist"))
    return try #require(Bundle(url: dir.deletingLastPathComponent()))
}

@Test func versionComesFromOwnBundle() throws {
    #expect(AppVersion.version(of: try bundle(id: "io.github.serevon.SEREVON")) == "1.2.3")
}

@Test func versionIgnoresForeignBundle() throws {
    #expect(AppVersion.version(of: try bundle(id: "com.example.other")) == "0.0.0-dev")
}
