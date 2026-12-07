// swift-tools-version: 6.0
import PackageDescription

// Apple-only adapters (HealthKit, SwiftData, WatchConnectivity) and the SwiftUI design system.
let package = Package(
    name: "SteadyPlatform",
    platforms: [.iOS(.v17), .watchOS(.v10)],
    products: [
        .library(name: "SteadyPlatform", targets: ["SteadyPlatform"]),
        .library(name: "SteadyDesign", targets: ["SteadyDesign"]),
    ],
    dependencies: [
        .package(path: "../SteadyCore"),
    ],
    targets: [
        .target(
            name: "SteadyPlatform",
            dependencies: [.product(name: "SteadyCore", package: "SteadyCore")]
        ),
        .target(
            name: "SteadyDesign",
            dependencies: [.product(name: "SteadyCore", package: "SteadyCore")]
        ),
    ]
)
