// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "TakaThere",
    platforms: [.macOS(.v26)],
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
