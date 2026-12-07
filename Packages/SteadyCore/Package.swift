// swift-tools-version: 6.0
import PackageDescription

// Pure Swift domain. Foundation only: builds and tests on Linux.
let package = Package(
    name: "SteadyCore",
    platforms: [.iOS(.v17), .watchOS(.v10), .macOS(.v14)],
    products: [
        .library(name: "SteadyCore", targets: ["SteadyCore"]),
    ],
    targets: [
        .target(name: "SteadyCore"),
        .testTarget(name: "SteadyCoreTests", dependencies: ["SteadyCore"]),
    ]
)
