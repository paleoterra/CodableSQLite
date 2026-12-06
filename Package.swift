// swift-tools-version:6.0

import PackageDescription

let package = Package(
    name: "CodableSQLite",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9),
        .visionOS(.v1)
    ],
    products: [
        .library(
            name: "CodableSQLite",
            targets: ["CodableSQLite"])
    ],
    targets: [
        .target(
            name: "CodableSQLite",
            resources: [
                .copy("Resources/PrivacyInfo.xcprivacy")
            ]),
        .testTarget(
            name: "CodableSQLiteTests",
            dependencies: ["CodableSQLite"])
    ],
    swiftLanguageModes: [.v6]
)
