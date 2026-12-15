// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HairpinKit",
    platforms: [
        .watchOS(.v10),
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "HairpinKit",
            targets: ["HairpinKit"]
        ),
    ],
    targets: [
        .target(
            name: "HairpinKit",
            path: "Sources/HairpinKit"
        ),
        .testTarget(
            name: "HairpinKitTests",
            dependencies: ["HairpinKit"],
            path: "Tests/HairpinKitTests"
        ),
    ]
)
