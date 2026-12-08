// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "super_editor_clipboard",
    platforms: [.iOS("13.0")],
    products: [
        .library(name: "super-editor-clipboard", targets: ["super_editor_clipboard"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "super_editor_clipboard",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [.process("PrivacyInfo.xcprivacy")]
        )
    ]
)
