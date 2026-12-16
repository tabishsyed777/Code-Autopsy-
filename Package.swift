// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CodeAutopsy",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "CodeAutopsyCore", targets: ["CodeAutopsyCore"]),
        .executable(name: "CodeAutopsy", targets: ["CodeAutopsyApp"]),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "CodeAutopsyCore",
            dependencies: [],
            path: "Sources/CodeAutopsyCore"
        ),
        .executableTarget(
            name: "CodeAutopsyApp",
            dependencies: ["CodeAutopsyCore"],
            path: "Sources/CodeAutopsyApp"
        ),
        .testTarget(
            name: "CodeAutopsyCoreTests",
            dependencies: ["CodeAutopsyCore"],
            path: "Tests/CodeAutopsyCoreTests"
        ),
        .testTarget(
            name: "CodeAutopsyUITests",
            dependencies: ["CodeAutopsyCore", "CodeAutopsyApp"],
            path: "Tests/CodeAutopsyUITests"
        ),
    ]
)
