// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LalitaCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "LalitaCore", targets: ["LalitaCore"]),
    ],
    targets: [
        .target(name: "LalitaCore"),
        .testTarget(name: "LalitaCoreTests", dependencies: ["LalitaCore"]),
    ]
)
