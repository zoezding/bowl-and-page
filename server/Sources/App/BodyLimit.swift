import Hummingbird

/// Reads the body of a request before anyone else does, and answers `413` when it is longer
/// than Hummingbird allows. The generated code would read it all, however long it is.
struct BodyLimit<Context: RequestContext>: RouterMiddleware {
    func handle(
        _ request: Request,
        context: Context,
        next: (Request, Context) async throws -> Response
    ) async throws -> Response {
        var request = request
        _ = try await request.collectBody(upTo: context.maxUploadSize)
        return try await next(request, context)
    }
}
