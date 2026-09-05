// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "StoreAssetsBundleGenerator",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "store-assets", targets: ["store-assets"])
    ],
    targets: [
        .target(
            name: "IconGeneratorKit",
            path: "StoreAssetsBundleGenerator",
            exclude: [
                "Assets.xcassets",
                "ContentView.swift",
                "IconSelectView.swift",
                "StoreAssetsBundleGeneratorApp.swift"
            ],
            sources: ["IconGenerator.swift"]
        ),
        .executableTarget(
            name: "store-assets",
            dependencies: ["IconGeneratorKit"],
            path: "Sources/store-assets"
        )
    ]
)
