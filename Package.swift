// swift-tools-version: 6.4

import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "witnesses",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "Witnesses",
            targets: ["Witnesses"]
        ),
        .library(
            name: "Witnesses Macros",
            targets: ["Witnesses Macros"]
        ),
        .library(
            name: "Witnesses Test Support",
            targets: ["Witnesses Test Support"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/text", branch: "main"),
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9899", branch: "main"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(
            url: "https://github.com/rule-codes/witness",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/source",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/optic",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/finite",
            branch: "main",
            traits: ["Tagged"]
        ),
        .package(
            url: "https://github.com/rule-codes/ownership",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/dependency",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/either",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/async",
            branch: "main"
        ),
    ],
    targets: [
        .target(
            name: "Witnesses",
            dependencies: [
                .target(name: "Witnesses Macros"),
                .product(name: "Witness", package: "witness"),
                .product(name: "Source", package: "source"),
                .product(name: "Ownership", package: "ownership"),
                .product(name: "Dependency", package: "dependency"),
                .product(name: "Either", package: "either"),
                .product(name: "Async Lifecycle", package: "async"),
                .product(name: "Environment", package: "environment"),
                .product(name: "ISO 9899", package: "iso-9899"),
            ]
        ),
        .target(
            name: "Witnesses Macros",
            dependencies: [
                .target(name: "Witnesses Macros Implementation"),
                .product(name: "Either", package: "either"),
                .product(name: "Witness", package: "witness"),
                .product(name: "Optic", package: "optic"),
                .product(name: "Finite", package: "finite"),
            ]
        ),
        .macro(
            name: "Witnesses Macros Implementation",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "Witnesses Test Support",
            dependencies: [
                .target(name: "Witnesses")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Witnesses Tests",
            dependencies: [
                .product(name: "Text", package: "text"),
                .target(name: "Witnesses"),
                .product(name: "Either", package: "either"),
                .product(name: "Async Lifecycle", package: "async"),
            ],
            swiftSettings: [

                .unsafeFlags(["-Onone"], .when(configuration: .release))
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    let ecosystem: [SwiftSetting] = [
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableExperimentalFeature("Lifetimes"),
        .enableUpcomingFeature("InferIsolatedConformances"),
    ]

    let package: [SwiftSetting] = []

    target.swiftSettings = (target.swiftSettings ?? []) + ecosystem + package
}
