import DMI
import Foundation
import Hummingbird
import Logging
import MarineInstitute
import ObservationStore
import Observations
import Portus
import ServiceLifecycle
import ValkeyStore

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum RefreshInterval {
    public static let portus = Duration.seconds(15 * 60)

    public static let marineInstitute = Duration.seconds(10 * 60)

    public static let dmi = Duration.seconds(30 * 60)
}

public func buildProductionApplication(
    configuration: ServerConfiguration,
    session: URLSession = .shared
) -> some ApplicationProtocol {
    let store: any KeyValueStore
    var services: [any Service] = []

    switch configuration.storage {
    case .memory:
        store = InMemoryKeyValueStore()
    case .redis(let url):
        let valkey = ValkeyKeyValueStore(url: url)

        store = valkey
        services.append(ValkeyService(store: valkey))
    }

    let logger = Logger(label: "Refresh")
    let cache = ObservationCache(store: store)
    let portus = Portus()
    let marineInstitute = MarineInstitute()
    let dmi = DMI()

    let refresher = SourceRefresher(
        schedules: [
            RefreshSchedule(adapter: portus, interval: RefreshInterval.portus),
            RefreshSchedule(adapter: marineInstitute, interval: RefreshInterval.marineInstitute),
            RefreshSchedule(adapter: dmi, interval: RefreshInterval.dmi),
        ],
        cache: cache,
        session: session,
        onOutcome: { source, outcome in
            switch outcome {
            case .success(_, let observations):
                logger.info("refreshed \(source.rawValue): \(observations) observations")
            case .failure(_, let reason):
                logger.error("refresh of \(source.rawValue) failed: \(reason)")
            }
        }
    )

    services.append(RefreshService(refresher: refresher))

    return buildApplication(
        cache: cache,
        sources: [portus.id, marineInstitute.id, dmi.id],
        configuration: .init(address: .hostname(configuration.host, port: configuration.port)),
        originSecret: configuration.originSecret,
        services: services
    )
}
