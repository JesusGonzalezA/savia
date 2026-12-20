// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Adapters",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "Adapters",
            targets: ["Adapters"]
        ),
    ],
    dependencies: [
        .package(path: "../Domain"),
    ],
    targets: [
        .target(
            name: "Adapters",
            dependencies: ["Domain"]
        ),
        .testTarget(
            name: "AdaptersTests",
            dependencies: ["Adapters", "Domain"]
        ),
    ]
)
