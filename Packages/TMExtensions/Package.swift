// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TMExtensions",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "TMExtensions", targets: ["TMExtensions"]),
    ],
    targets: [
        .target(name: "TMExtensions"),
        .testTarget(name: "TMExtensionsTests", dependencies: ["TMExtensions"]),
    ],
    swiftLanguageModes: [.v6]
)
