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
        // Package.resolved holds this at 2.28.1. From 2.29 on it needs Xcode 27 to build on a Mac.
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.28.0"),
        // Don't add traits here. In Swift 6.4.4 they make `swift run` hang about one time in four:
        // https://github.com/swiftlang/swift-package-manager/issues/10955
        .package(url: "https://github.com/apple/swift-configuration.git", from: "1.6.0"),
        .package(url: "https://github.com/vapor/postgres-nio.git", from: "1.33.0"),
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
