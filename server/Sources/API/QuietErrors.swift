import HTTPTypes
import Logging
package import OpenAPIRuntime

/// Answers with the status of an error, and keeps the error itself to itself.
///
/// The generated code puts the whole request into its errors, with the words someone wrote,
/// and Hummingbird would write that to the log. Never log `error` here, only its type.
package struct QuietErrors: ServerMiddleware {
    package init() {}

    package func intercept(
        _ request: HTTPRequest,
        body: HTTPBody?,
        metadata: ServerRequestMetadata,
        operationID: String,
        next: @Sendable (HTTPRequest, HTTPBody?, ServerRequestMetadata) async throws -> (HTTPResponse, HTTPBody?)
    ) async throws -> (HTTPResponse, HTTPBody?) {
        do {
            return try await next(request, body, metadata)
        } catch {
            let known = error as? ServerError
            let status = known?.httpStatus ?? .internalServerError
            if status.kind == .serverError {
                // Hummingbird's logger for this request, which knows its number.
                Logger.current.error(
                    "Failed to answer",
                    metadata: [
                        "operation": "\(operationID)",
                        "error": "\(type(of: known?.underlyingError ?? error))",
                    ]
                )
            }
            return (HTTPResponse(status: status), nil)
        }
    }
}
