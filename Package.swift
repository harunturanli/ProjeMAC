// swift-tools-version: 6.0
// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (c) 2027 Harun Turanlı / TrnL Software
import PackageDescription

let package = Package(
    name: "ProjeMAC",
    defaultLocalization: "tr",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "ProjeMACCore", targets: ["ProjeMACCore"]),
        .executable(name: "ProjeMAC", targets: ["ProjeMAC"])
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.0.0")
    ],
    targets: [
        .target(
            name: "ProjeMACCore",
            dependencies: [
                .product(name: "GRDB", package: "GRDB.swift")
            ],
            path: "Core"
        ),
        .executableTarget(
            name: "ProjeMAC",
            dependencies: [
                "ProjeMACCore"
            ],
            path: "Sources/ProjeMAC",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "ProjeMACTests",
            dependencies: [
                "ProjeMACCore",
                "ProjeMAC",
                .product(name: "GRDB", package: "GRDB.swift")
            ],
            path: "Tests"
        )
    ]
)
