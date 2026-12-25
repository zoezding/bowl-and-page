// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "libs",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.28.0"),
        .package(url: "https://github.com/hummingbird-project/hummingbird-postgres.git", from: "1.1.0"),
        .package(url: "https://github.com/hummingbird-project/postgres-migrations.git", from: "1.0.0"),
        .package(url: "https://github.com/hummingbird-project/swift-jobs.git", from: "1.4.0"),
        .package(url: "https://github.com/hummingbird-project/swift-jobs-postgres.git", from: "1.5.0"),
        .package(url: "https://github.com/vapor/postgres-nio.git", from: "1.33.0"),
        .package(url: "https://github.com/vapor/jwt-kit.git", from: "5.9.0"),
        .package(url: "https://github.com/apple/swift-configuration.git", from: "1.6.0", traits: [.defaults, "CommandLineArguments"]),
        .package(url: "https://github.com/apple/swift-openapi-generator.git", from: "1.14.0"),
        .package(url: "https://github.com/apple/swift-openapi-runtime.git", from: "1.9.0"),
        .package(url: "https://github.com/hummingbird-project/swift-openapi-hummingbird.git", from: "2.1.0"),
        .package(url: "https://github.com/swift-server/async-http-client.git", from: "1.37.0"),
        .package(url: "https://github.com/open-policy-agent/swift-opa.git", exact: "0.0.13", traits: []),
    ],
    targets: [
        .target(
            name: "Api",
            dependencies: [
                .product(name: "OpenAPIRuntime", package: "swift-openapi-runtime"),
                .product(name: "OpenAPIHummingbird", package: "swift-openapi-hummingbird"),
            ],
            plugins: [.plugin(name: "OpenAPIGenerator", package: "swift-openapi-generator")]
        ),
        .executableTarget(
            name: "Libs",
            dependencies: [
                "Api",
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "HummingbirdPostgres", package: "hummingbird-postgres"),
                .product(name: "PostgresMigrations", package: "postgres-migrations"),
                .product(name: "Jobs", package: "swift-jobs"),
                .product(name: "JobsPostgres", package: "swift-jobs-postgres"),
                .product(name: "PostgresNIO", package: "postgres-nio"),
                .product(name: "JWTKit", package: "jwt-kit"),
                .product(name: "Configuration", package: "swift-configuration"),
                .product(name: "AsyncHTTPClient", package: "async-http-client"),
                .product(name: "SwiftOPA", package: "swift-opa"),
            ]
        ),
    ]
)
