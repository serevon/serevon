// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "serevon",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "SerevonKit", targets: ["Playback", "Output", "DSP", "Library", "Import"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sbooth/SFBAudioEngine", .upToNextMinor(from: "0.15.0")),
    ],
    targets: [
        .target(name: "SEREVONCore", dependencies: ["Playback"]),
        .executableTarget(name: "SEREVON", dependencies: ["SEREVONCore"]),
        .testTarget(name: "SEREVONTests", dependencies: ["SEREVONCore"]),
        .target(name: "Playback", dependencies: [.product(name: "SFBAudioEngine", package: "SFBAudioEngine")]),
        .testTarget(name: "PlaybackTests", dependencies: ["Playback"]),
        .target(name: "Output"),
        .testTarget(name: "OutputTests", dependencies: ["Output"]),
        .target(name: "DSP"),
        .testTarget(name: "DSPTests", dependencies: ["DSP"]),
        .target(name: "Library"),
        .testTarget(name: "LibraryTests", dependencies: ["Library"]),
        .target(name: "Import"),
        .testTarget(name: "ImportTests", dependencies: ["Import"]),
        .target(name: "Fixtures", dependencies: [.product(name: "SFBAudioEngine", package: "SFBAudioEngine")]),
        .executableTarget(name: "serevon-fixtures", dependencies: ["Fixtures"]),
        .testTarget(name: "FixturesTests", dependencies: ["Fixtures", .product(name: "SFBAudioEngine", package: "SFBAudioEngine")]),
    ],
    swiftLanguageModes: [.v6]
)
