// swift-tools-version: 6.2
import PackageDescription
let package = Package(
    name: "mrecord", platforms: [.macOS(.v15)],
    dependencies: [.package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0")],
    targets: [
        .target(name: "Core"),
        .executableTarget(name: "Bildfang", dependencies: ["Core"]),
        .executableTarget(name: "mrecord", dependencies: ["Core", .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .testTarget(name: "CoreTests", dependencies: ["Core"])
    ])
