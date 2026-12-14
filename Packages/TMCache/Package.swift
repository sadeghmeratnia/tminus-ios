// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TMCache",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "TMCache", targets: ["TMCache"]),
    ],
    targets: [
        .target(name: "TMCache"),
        .testTarget(name: "TMCacheTests", dependencies: ["TMCache"]),
    ],
    swiftLanguageModes: [.v6]
)
