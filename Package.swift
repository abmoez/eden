// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ProjectEden",
    platforms: [.macOS("14.2")],
    products: [
        .library(name: "EdenCore", targets: ["EdenCore"]),
        .executable(name: "ProjectEden", targets: ["ProjectEden"])
    ],
    targets: [
        .target(
            name: "EdenCore",
            path: "Sources/EdenCore"
        ),
        .executableTarget(
            name: "ProjectEden",
            dependencies: ["EdenCore"],
            path: "Sources/ProjectEden"
        ),
        .testTarget(
            name: "ProjectEdenTests",
            dependencies: ["EdenCore"],
            path: "Tests"
        )
    ]
)
