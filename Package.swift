// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "serevon",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "SerevonKit", targets: ["Playback", "Output", "DSP", "Library", "Import"]),
    ],
    targets: [
        .target(name: "SEREVONCore"),
        .executableTarget(name: "SEREVON", dependencies: ["SEREVONCore"]),
        .testTarget(name: "SEREVONTests", dependencies: ["SEREVONCore"]),
        .target(name: "Playback"),
        .testTarget(name: "PlaybackTests", dependencies: ["Playback"]),
        .target(name: "Output"),
        .testTarget(name: "OutputTests", dependencies: ["Output"]),
        .target(name: "DSP"),
        .testTarget(name: "DSPTests", dependencies: ["DSP"]),
        .target(name: "Library"),
        .testTarget(name: "LibraryTests", dependencies: ["Library"]),
        .target(name: "Import"),
        .testTarget(name: "ImportTests", dependencies: ["Import"]),
        .target(name: "Fixtures"),
        .testTarget(name: "FixturesTests", dependencies: ["Fixtures"]),
    ],
    swiftLanguageModes: [.v6]
)
