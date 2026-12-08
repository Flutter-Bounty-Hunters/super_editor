// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "super_keyboard",
    platforms: [.iOS("12.0")],
    products: [
        .library(name: "super-keyboard", targets: ["super_keyboard"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "super_keyboard",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [.process("PrivacyInfo.xcprivacy")],
            linkerSettings: [.linkedFramework("GameController")]
        )
    ]
)
