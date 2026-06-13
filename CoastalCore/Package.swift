// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "CoastalCore",
    platforms: [.macOS(.v12), .iOS(.v16)],
    products: [
        .library(name: "CoastalCore", targets: ["CoastalCore"])
    ],
    targets: [
        .target(
            name: "CoastalCore",
            resources: [.process("Resources")]
        ),
        // Tests run as a spec executable (`swift run CoastalCoreSpecs`) because
        // XCTest is unavailable under Command Line Tools (no Xcode platform SDK).
        // The assertions mirror what XCTest cases would check; they can move to
        // an XCTest target verbatim once Xcode is installed.
        .executableTarget(
            name: "CoastalCoreSpecs",
            dependencies: ["CoastalCore"]
        ),
        .testTarget(
            name: "CoastalCoreTests",
            dependencies: ["CoastalCore"]
        )
    ]
)
