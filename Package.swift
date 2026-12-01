// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NotchTask",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "NotchTask",
            targets: ["NotchTask"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "NotchTask",
            dependencies: [],
            path: "Sources/NotchTask"
        )
    ]
)
