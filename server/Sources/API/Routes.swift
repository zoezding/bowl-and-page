import OpenAPIHummingbird
package import OpenAPIRuntime

extension APIProtocol {
    /// Adds every address of `openapi.yaml`.
    package func addRoutes(to router: some ServerTransport) throws {
        try registerHandlers(
            on: router,
            configuration: Configuration(jsonEncodingOptions: .sortedKeys),
            middlewares: [QuietErrors()]
        )
    }
}
