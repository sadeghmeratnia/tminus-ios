// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TMLocalization",
    defaultLocalization: "en",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "TMLocalization", targets: ["TMLocalization"]),
    ],
    targets: [
        .target(name: "TMLocalization", resources: [.process("Resources")]),
    ],
    swiftLanguageModes: [.v6]
)
