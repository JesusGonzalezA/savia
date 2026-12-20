// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Features",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "Features",
            targets: ["Features"]
        ),
    ],
    dependencies: [
        .package(path: "../Domain"),
        .package(path: "../DesignSystem"),
        .package(path: "../Adapters"),
    ],
    targets: [
        .target(
            name: "Features",
            dependencies: ["Domain", "DesignSystem", "Adapters"]
        ),
    ]
)
