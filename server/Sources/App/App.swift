import Configuration

@main
struct App {
    static func main() async throws {
        // The first source that has a value wins.
        let config = try await ConfigReader(providers: [
            EnvironmentVariablesProvider(),
            EnvironmentVariablesProvider(environmentFilePath: ".env", allowMissing: true),
        ])
        let app = try await buildApplication(config: config)
        try await app.runService()
    }
}
