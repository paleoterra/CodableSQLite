// swift-tools-version:5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.
// Requires Swift 5.9+ for proper async/await and actor support

import PackageDescription

let swiftSettings: [SwiftSetting] = [
    // Enable Swift 6 language mode for strict concurrency checking when available
    .enableUpcomingFeature("StrictConcurrency"),
    .enableExperimentalFeature("StrictConcurrency", .when(configuration: .debug))
]

let package = Package(
    name: "CodableSQLite",
    platforms: [
        .macOS(.v11),
        .iOS(.v14)
    ],
    products: [
        .library(
            name: "CodableSQLite",
            targets: ["CodableSQLite"])
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "CodableSQLite",
            dependencies: [],
            swiftSettings: swiftSettings),
        .testTarget(
            name: "CodableSQLiteTests",
            dependencies: ["CodableSQLite"],
            swiftSettings: swiftSettings)
    ]
)
