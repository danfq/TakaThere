// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TakaThere",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "TakaThere",
            path: "Sources/TakaThere"
        ),
        .testTarget(
            name: "TakaThereTests",
            dependencies: ["TakaThere"],
            path: "tests"
        ),
    ]
)
