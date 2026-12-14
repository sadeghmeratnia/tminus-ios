// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TMCoordinator",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "TMCoordinator", targets: ["TMCoordinator"]),
    ],
    targets: [
        .target(name: "TMCoordinator"),
    ],
    swiftLanguageModes: [.v6]
)
