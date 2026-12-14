// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TMNetworking",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "TMNetworking", targets: ["TMNetworking"]),
    ],
    dependencies: [
        .package(path: "../TMCache"),
        .package(path: "../TMLocalization"),
    ],
    targets: [
        .target(name: "TMNetworking", dependencies: ["TMCache", "TMLocalization"]),
        .testTarget(name: "TMNetworkingTests", dependencies: ["TMNetworking"]),
    ],
    swiftLanguageModes: [.v6]
)
