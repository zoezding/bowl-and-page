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
        .package(url: "https://github.com/apple/swift-openapi-generator.git", from: "1.14.0"),
        .package(url: "https://github.com/apple/swift-openapi-runtime.git", from: "1.13.0"),
        .package(url: "https://github.com/hummingbird-project/swift-openapi-hummingbird.git", from: "2.1.0"),
        // Don't add traits here. In Swift 6.4.4 they make `swift run` hang about one time in four:
        // https://github.com/swiftlang/swift-package-manager/issues/10955
        .package(url: "https://github.com/apple/swift-configuration.git", from: "1.6.0"),
        .package(url: "https://github.com/hummingbird-project/postgres-migrations.git", from: "1.2.0"),
        .package(url: "https://github.com/vapor/postgres-nio.git", from: "1.33.0"),
        .package(url: "https://github.com/apple/swift-crypto.git", from: "5.4.0"),
        .package(url: "https://github.com/apple/swift-nio-ssl.git", from: "2.39.0"),
        .package(url: "https://github.com/swift-server/swift-service-lifecycle.git", from: "2.13.0"),
        .package(url: "https://github.com/vapor/jwt-kit.git", from: "5.9.0"),
        // Not at 1.0 yet, so any new version may break us. Run the badge tests before raising it.
        .package(url: "https://github.com/open-policy-agent/swift-opa.git", exact: "0.0.13", traits: []),
    ],
    targets: [
        // Made from openapi.yaml at every build.
        .target(
            name: "API",
            dependencies: [
                .product(name: "OpenAPIHummingbird", package: "swift-openapi-hummingbird"),
                .product(name: "OpenAPIRuntime", package: "swift-openapi-runtime"),
            ],
            plugins: [
                .plugin(name: "OpenAPIGenerator", package: "swift-openapi-generator"),
            ]
        ),
        .executableTarget(
            name: "App",
            dependencies: [
                "API",
                "BadgeRules",
                "EntryReader",
                .product(name: "AsyncHTTPClient", package: "async-http-client"),
                .product(name: "Configuration", package: "swift-configuration"),
                .product(name: "Crypto", package: "swift-crypto"),
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "JWTKit", package: "jwt-kit"),
                .product(name: "NIOSSL", package: "swift-nio-ssl"),
                .product(name: "PostgresMigrations", package: "postgres-migrations"),
                .product(name: "PostgresNIO", package: "postgres-nio"),
                .product(name: "ServiceLifecycle", package: "swift-service-lifecycle"),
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
            dependencies: ["BadgeRules", "EntryReader"]
        ),
        .testTarget(
            name: "AppTests",
            dependencies: [
                "API",
                "App",
                "BadgeRules",
                "EntryReader",
                .product(name: "Configuration", package: "swift-configuration"),
                .product(name: "CryptoExtras", package: "swift-crypto"),
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "HummingbirdTesting", package: "hummingbird"),
                .product(name: "JWTKit", package: "jwt-kit"),
                .product(name: "PostgresNIO", package: "postgres-nio"),
                .product(name: "ServiceLifecycle", package: "swift-service-lifecycle"),
            ]
        ),
        .target(
            name: "EntryReader",
            dependencies: [
                .product(name: "AsyncHTTPClient", package: "async-http-client"),
                .product(name: "Crypto", package: "swift-crypto"),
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
