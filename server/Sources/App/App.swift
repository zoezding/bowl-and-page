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
        do {
            switch arguments.first {
            case "invite":
                return print(try await makeInvite(Array(arguments.dropFirst()), config: config))
            case "undecided":
                return print(try await undecidedFoods(config: config))
            default: break
            }
        } catch {
            print(error)
            exit(1)
        }
        let app = try await buildApplication(
            config: config, reader: entryReader(from: config), writer: summaryWriter(from: config),
            google: google(from: config), bot: testBot(from: config), friendsBot: friendsBot(from: config),
            resend: resend(from: config)
        )
        try await app.runService()
    }
}
