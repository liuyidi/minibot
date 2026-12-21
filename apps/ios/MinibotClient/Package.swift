// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MinibotClient",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "MinibotClient", targets: ["MinibotClient"]),
    ],
    targets: [
        .target(name: "MinibotClient"),
        .testTarget(
            name: "MinibotClientTests",
            dependencies: ["MinibotClient"]
        ),
    ]
)
