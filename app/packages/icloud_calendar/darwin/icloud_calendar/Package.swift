// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "icloud_calendar",
    platforms: [
        .iOS("15.0"),
        .macOS("12.0")
    ],
    products: [
        .library(name: "icloud-calendar", targets: ["icloud_calendar"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "icloud_calendar",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            linkerSettings: [
                .linkedFramework("EventKit")
            ]
        )
    ]
)
