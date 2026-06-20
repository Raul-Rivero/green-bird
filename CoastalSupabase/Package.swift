// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "CoastalSupabase",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "CoastalSupabase", targets: ["CoastalSupabase"])],
    dependencies: [
        .package(name: "CoastalCore", path: "../CoastalCore"),
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.0.0")
    ],
    targets: [
        .target(name: "CoastalSupabase", dependencies: [
            .product(name: "CoastalCore", package: "CoastalCore"),
            .product(name: "Supabase", package: "supabase-swift")
        ]),
        .testTarget(name: "CoastalSupabaseTests", dependencies: [
            "CoastalSupabase",
            .product(name: "CoastalCore", package: "CoastalCore")
        ])
    ]
)
