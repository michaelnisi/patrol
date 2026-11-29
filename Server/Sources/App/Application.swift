import Hummingbird
import ObservationStore
import Observations
import ServiceLifecycle

public func buildApplication(
    cache: ObservationCache,
    sources: [SourceID],
    configuration: ApplicationConfiguration = .init(address: .hostname("127.0.0.1", port: 8080)),
    services: [any Service] = []
) -> some ApplicationProtocol {
    let router = Router()

    router.get("health") { _, _ in
        HTTPResponse.Status.ok
    }

    Routes(cache: cache, sources: sources).add(to: router)

    return Application(router: router, configuration: configuration, services: services)
}
