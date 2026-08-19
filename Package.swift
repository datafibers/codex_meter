// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CodexMeter",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "CodexMeterCore", targets: ["CodexMeterCore"])
    ],
    targets: [
        .target(name: "CodexMeterCore"),
        .testTarget(
            name: "CodexMeterCoreTests",
            dependencies: ["CodexMeterCore"]
        )
    ]
)
