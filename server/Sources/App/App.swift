import Configuration
import Foundation

@main
struct App {
    static func main() async throws {
        // The first source that has a value wins.
        let config = try await ConfigReader(providers: [
            EnvironmentVariablesProvider(),
            EnvironmentVariablesProvider(environmentFilePath: ".env", allowMissing: true),
        ])
        let arguments = CommandLine.arguments.dropFirst()
        if arguments.first == "invite" {
            do {
                print(try await makeInvite(Array(arguments.dropFirst()), config: config))
                return
            } catch {
                print(error)
                exit(1)
            }
        }
        let app = try await buildApplication(
            config: config, reader: entryReader(from: config), google: google(from: config),
            bot: testBot(from: config)
        )
        try await app.runService()
    }
}
