// swift-tools-version: 5.9
import PackageDescription
import Foundation

let packageDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let hasLocalThemes = FileManager.default.fileExists(
    atPath: packageDir.appendingPathComponent("Sources/Taskly/LocalThemes").path
)

let targetSwiftSettings: [SwiftSetting] = hasLocalThemes ? [.define("LOCAL_THEMES")] : []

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
            path: "Sources/Taskly",
            swiftSettings: targetSwiftSettings
        )
    ]
)
