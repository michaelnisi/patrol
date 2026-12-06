import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct PlaceListRefresher: Sendable {
    public static let interval: TimeInterval = 24 * 60 * 60

    let store: PlaceListStore
    let fetch: @Sendable () async throws -> PlaceList
    let now: @Sendable () -> Date

    public init(
        store: PlaceListStore = .shared,
        fetch: @escaping @Sendable () async throws -> PlaceList,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.store = store
        self.fetch = fetch
        self.now = now
    }

    public static func live(
        store: PlaceListStore = .shared,
        session: URLSession = .shared,
        baseURL: URL = PatrolServer.defaultBaseURL
    ) -> PlaceListRefresher {
        PlaceListRefresher(store: store) {
            try await PatrolServer.placeList(using: session, baseURL: baseURL)
        }
    }

    public func refreshIfDue() async -> PlaceList? {
        let date = now()

        guard isDue(at: date) else {
            return nil
        }

        guard let fetched = try? await fetch() else {
            return nil
        }

        let previous = store.current()

        store.save(fetched, fetched: date)

        return fetched == previous ? nil : fetched
    }

    func isDue(at date: Date) -> Bool {
        guard let last = store.lastFetched() else {
            return true
        }

        let elapsed = date.timeIntervalSinceReferenceDate - last.timeIntervalSinceReferenceDate

        return elapsed < 0 || elapsed >= Self.interval
    }
}
