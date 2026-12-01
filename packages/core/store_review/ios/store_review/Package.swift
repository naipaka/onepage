// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "store_review",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "store-review", targets: ["store_review"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "store_review_objc_gen",
            publicHeadersPath: "."
        ),
        .target(
            name: "store_review",
            dependencies: [
                "store_review_objc_gen",
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ]
        ),
    ]
)
