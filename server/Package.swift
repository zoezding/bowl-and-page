// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "bowl-and-page",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "App", targets: ["App"]),
        .executable(name: "reading-test", targets: ["ReadingTest"]),
    ],
    dependencies: [
        .package(url: "https://github.com/swift-server/async-http-client.git", from: "1.37.0"),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.30.0"),
        .package(
            url: "https://github.com/apple/swift-configuration.git",
            from: "1.6.0",
            traits: [.defaults, "CommandLineArguments"]
        ),
        .package(url: "https://github.com/vapor/postgres-nio.git", from: "1.33.0"),
        // Not at 1.0 yet, so any new version may break us. Run the badge tests before raising it.
        .package(url: "https://github.com/open-policy-agent/swift-opa.git", exact: "0.0.13", traits: []),
    ],
    targets: [
        .executableTarget(
            name: "App",
            dependencies: [
                .product(name: "Configuration", package: "swift-configuration"),
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "PostgresNIO", package: "postgres-nio"),
            ]
        ),
        .target(
            name: "BadgeRules",
            dependencies: [
                .product(name: "SwiftOPA", package: "swift-opa"),
            ]
        ),
        .testTarget(
            name: "BadgeRulesTests",
            dependencies: ["BadgeRules"]
        ),
        .testTarget(
            name: "AppTests",
            dependencies: [
                "App",
                .product(name: "HummingbirdTesting", package: "hummingbird"),
            ]
        ),
        .target(
            name: "EntryReader",
            dependencies: [
                .product(name: "AsyncHTTPClient", package: "async-http-client"),
            ]
        ),
        .testTarget(
            name: "EntryReaderTests",
            dependencies: ["EntryReader"]
        ),
        .executableTarget(
            name: "ReadingTest",
            dependencies: [
                "EntryReader",
                .product(name: "Configuration", package: "swift-configuration"),
            ]
        ),
        .testTarget(
            name: "ReadingTestTests",
            dependencies: ["EntryReader", "ReadingTest"]
        ),
    ]
)
