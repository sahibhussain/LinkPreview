// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "LinkPreview",
    platforms: [
        .macOS(.v10_15),
        .iOS(.v13),
        .tvOS(.v13),
        .watchOS(.v6)
    ],
    products: [
        .library(
            name: "LinkPreview",
            targets: ["LinkPreview"],
        )
    ],
    dependencies: [
        .package(url: "https://github.com/scinfu/SwiftSoup.git", exact: "2.11.2")
    ],
    targets: [
        .target(
            name: "LinkPreview",
            dependencies: ["SwiftSoup"]
        ),
        .testTarget(
            name: "LinkPreviewTests",
            dependencies: ["LinkPreview"],
            resources: [.copy("Fixtures")]
        ),

    ]
)
