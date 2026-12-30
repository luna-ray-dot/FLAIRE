// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Reports",
    targets: [
        .target(name: "Reports"),
        .executableTarget(name: "report", dependencies: ["Reports"]),
        .testTarget(name: "ReportsTests", dependencies: ["Reports"]),
    ]
)
