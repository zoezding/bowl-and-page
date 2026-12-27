import Hummingbird

/// One line for each request: its method, the shape of the address, the status and how long it took.
/// The logger adds the number of the request.
///
/// Hummingbird's own writes the whole address, with invite codes and Google's one-time codes in it.
/// The shape, such as `/invite/{code}`, is the one we gave the route ourselves. So pages are all
/// `/**`, and files are `FileMiddleware`.
struct RequestLog<Context: RequestContext>: RouterMiddleware {
    func handle(
        _ request: Request,
        context: Context,
        next: (Request, Context) async throws -> Response
    ) async throws -> Response {
        let start = ContinuousClock.now
        func write(_ status: HTTPResponse.Status) {
            context.logger.info(
                "Request",
                metadata: [
                    "method": "\(request.method.rawValue)",
                    "address": "\(context.endpointPath ?? "unknown")",
                    "status": "\(status.code)",
                    "milliseconds": "\(Int((ContinuousClock.now - start) / .milliseconds(1)))",
                ]
            )
        }
        do {
            let response = try await next(request, context)
            write(response.status)
            return response
        } catch {
            let status = (error as? any HTTPResponseError)?.status ?? .internalServerError
            write(status)
            // Those of `openapi.yaml` never get here, see `QuietErrors`. Like there, only its type.
            if status.kind == .serverError {
                context.logger.error(
                    "Failed to answer",
                    metadata: [
                        "address": "\(context.endpointPath ?? "unknown")", "error": "\(type(of: error))",
                    ]
                )
            }
            throw error
        }
    }
}
