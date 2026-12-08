// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "super_editor_spellcheck",
    platforms: [.macOS("10.15")],
    products: [
        .library(name: "super-editor-spellcheck", targets: ["super_editor_spellcheck"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "super_editor_spellcheck",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ]
        )
    ]
)
