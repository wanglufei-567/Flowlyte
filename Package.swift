// swift-tools-version:5.4

import PackageDescription

let package = Package(
    name: "Flowlyte",
    platforms: [
        .macOS(.v11)
    ],
    products: [
        .executable(name: "Flowlyte", targets: ["Flowlyte"])
    ],
    targets: [
        .executableTarget(
            name: "Flowlyte",
            path: "Sources/Flowlyte",
            exclude: ["Info.plist"],
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .unsafeFlags(["-parse-as-library"])
            ]
        )
    ]
)
