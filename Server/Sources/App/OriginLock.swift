import Hummingbird

struct OriginLock: RouterMiddleware {
    static let header = HTTPFields.Element.Name("X-Origin-Secret")!

    static let openPath = "/health"

    let secret: String

    func handle(
        _ request: Request,
        context: BasicRequestContext,
        next: (Request, BasicRequestContext) async throws -> Response
    ) async throws -> Response {
        guard request.uri.path != Self.openPath else {
            return try await next(request, context)
        }

        let presented = request.headers[Self.header] ?? ""

        guard constantTimeEquals(presented, secret) else {
            throw HTTPError(.forbidden)
        }

        return try await next(request, context)
    }
}

func constantTimeEquals(_ presented: String, _ expected: String) -> Bool {
    let presented = Array(presented.utf8)
    let expected = Array(expected.utf8)

    var difference = presented.count ^ expected.count

    for index in expected.indices {
        let candidate = index < presented.count ? presented[index] : 0

        difference |= Int(candidate ^ expected[index])
    }

    return difference == 0
}
