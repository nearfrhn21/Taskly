// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Taskly",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "Taskly",
            targets: ["Taskly"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "Taskly",
            dependencies: [],
            path: "Sources/Taskly"
        )
    ]
)
