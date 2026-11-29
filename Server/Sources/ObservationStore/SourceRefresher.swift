import Foundation
import Observations

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct RefreshSchedule: Sendable {
    public let adapter: any SourceAdapter
    public let interval: Duration

    public init(adapter: any SourceAdapter, interval: Duration) {
        self.adapter = adapter
        self.interval = interval
    }
}

public enum RefreshOutcome: Equatable, Sendable {
    case success(Date, observations: Int)
    case failure(Date, String)
}

public actor SourceRefresher {
    private let schedules: [RefreshSchedule]

    private let cache: ObservationCache

    private let session: URLSession

    private let now: @Sendable () -> Date

    private let sleep: @Sendable (Duration) async throws -> Void

    private let onOutcome: @Sendable (SourceID, RefreshOutcome) -> Void

    private var recorded: [SourceID: RefreshOutcome] = [:]

    public init(
        schedules: [RefreshSchedule],
        cache: ObservationCache,
        session: URLSession,
        now: @escaping @Sendable () -> Date = { Date() },
        sleep: @escaping @Sendable (Duration) async throws -> Void = {
            try await Task.sleep(for: $0)
        },
        onOutcome: @escaping @Sendable (SourceID, RefreshOutcome) -> Void = { _, _ in }
    ) {
        self.schedules = schedules
        self.cache = cache
        self.session = session
        self.now = now
        self.sleep = sleep
        self.onOutcome = onOutcome
    }

    public func outcomes() -> [SourceID: RefreshOutcome] {
        recorded
    }

    public func refresh(_ adapter: any SourceAdapter) async {
        do {
            let stations = try await adapter.stations(using: session)
            let observations = try await adapter.observations(using: session)

            try await cache.store(observations)
            try await cache.replaceStations(of: adapter.id, with: stations)

            record(.success(now(), observations: observations.count), of: adapter.id)
        } catch {
            record(.failure(now(), String(describing: error)), of: adapter.id)
        }
    }

    private func record(_ outcome: RefreshOutcome, of source: SourceID) {
        recorded[source] = outcome

        onOutcome(source, outcome)
    }

    public func run() async {
        await withTaskGroup(of: Void.self) { group in
            for schedule in schedules {
                group.addTask { await self.keepRefreshing(schedule) }
            }
        }
    }

    private func keepRefreshing(_ schedule: RefreshSchedule) async {
        while !Task.isCancelled {
            await refresh(schedule.adapter)

            do {
                try await sleep(schedule.interval)
            } catch {
                return
            }
        }
    }
}
