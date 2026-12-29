// swift-tools-version:5.9
import PackageDescription

// Tests for the parts of the app that don't need macOS. The sources are links to the app's own files.
// Run with: swift test --package-path Tests
let package = Package(
    name: "NotchCore",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "NotchCore"),
        .testTarget(name: "NotchCoreTests", dependencies: ["NotchCore"]),
    ]
)
