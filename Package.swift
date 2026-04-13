// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "mother-swift",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "MotherCore", targets: ["MotherCore"]),
        .executable(name: "MotherMacApp", targets: ["MotherMacApp"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-testing.git", from: "0.6.0")
    ],
    targets: [
        .target(
            name: "MotherCore"
        ),
        .executableTarget(
            name: "MotherMacApp",
            dependencies: ["MotherCore"],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "MotherCoreTests",
            dependencies: [
                "MotherCore",
                .product(name: "Testing", package: "swift-testing")
            ]
        )
    ]
)
