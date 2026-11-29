import Foundation
import Observations
import Synchronization
import Testing

@testable import ObservationStore

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

private struct StubAdapter: SourceAdapter {
    let id: SourceID
    let stationList: [Station]
    let observationList: Result<[Observation], SourceFault>
    let refreshes = Counter()

    func stations(using session: URLSession) async throws -> [Station] {
        stationList
    }

    func observations(using session: URLSession) async throws -> [Observation] {
        refreshes.increment()

        return try observationList.get()
    }
}

private struct RejectingObservationsStore: KeyValueStore {
    struct Rejected: Error {}

    let base: InMemoryKeyValueStore

    func value(for key: String) async throws -> Data? {
        try await base.value(for: key)
    }

    func set(_ value: Data, for key: String, expiresIn lifetime: Duration) async throws {
        guard !key.contains("observations/") else {
            throw Rejected()
        }

        try await base.set(value, for: key, expiresIn: lifetime)
    }
}

@Suite("SourceRefresher")
struct SourceRefresherTests {
    private let clock = TestClock(Sample.start)

    private let session = URLSession(configuration: .ephemeral)

    private func healthy(_ source: SourceID = Sample.source, key: String = "a") -> StubAdapter {
        StubAdapter(
            id: source,
            stationList: [Sample.station(key, source: source)],
            observationList: .success([
                .wave(
                    WaveObservation(
                        station: Sample.id(key, source: source), date: Sample.start,
                        significantHeight: 2, maxHeight: nil, period: 9, direction: nil))
            ])
        )
    }

    private func failing(_ source: SourceID) -> StubAdapter {
        StubAdapter(
            id: source,
            stationList: [Sample.station("z", source: source)],
            observationList: .failure(.httpStatus(503))
        )
    }

    private func refresher(
        _ adapters: [StubAdapter],
        cache: ObservationCache,
        sleep: @escaping @Sendable (Duration) async throws -> Void = { _ in }
    ) -> SourceRefresher {
        SourceRefresher(
            schedules: adapters.enumerated().map {
                RefreshSchedule(adapter: $1, interval: .seconds(($0 + 1) * 60))
            },
            cache: cache,
            session: session,
            now: { clock.now },
            sleep: sleep
        )
    }

    @Test("a refresh stores the stations and observations and records the success")
    func refreshStores() async throws {
        let cache = Sample.cache(clock: clock)
        let adapter = healthy()
        let refresher = refresher([adapter], cache: cache)

        await refresher.refresh(adapter)

        let reading = try await cache.reading(at: Sample.id("a"))

        #expect(reading?.wave?.significantHeight == 2)
        #expect(
            await refresher.outcomes()[Sample.source] == .success(Sample.start, observations: 1))
    }

    @Test("a failing source keeps what was cached and records the failure")
    func failingKeepsCache() async throws {
        let cache = Sample.cache(clock: clock)
        let refresher = refresher([healthy(), failing(Sample.source)], cache: cache)

        await refresher.refresh(healthy())
        await refresher.refresh(failing(Sample.source))

        let reading = try await cache.reading(at: Sample.id("a"))

        #expect(reading?.wave?.significantHeight == 2)
        #expect(
            await refresher.outcomes()[Sample.source]
                == .failure(Sample.start, String(describing: SourceFault.httpStatus(503))))
    }

    @Test("stations are not replaced when the observations cannot be fetched")
    func stationsKeptWhenObservationsFail() async throws {
        let cache = Sample.cache(clock: clock)
        let refresher = refresher([healthy()], cache: cache)

        await refresher.refresh(healthy())
        await refresher.refresh(failing(Sample.source))

        let stations = try await cache.stations(of: Sample.source).map(\.id.key)

        #expect(stations == ["a"])
    }

    @Test("stations are not replaced when the observations cannot be stored")
    func stationsKeptWhenObservationsCannotBeStored() async throws {
        let base = InMemoryKeyValueStore(now: { clock.now })
        let cache = Sample.cache(clock: clock, store: base)

        try await cache.replaceStations(of: Sample.source, with: [Sample.station("old")])

        let rejecting = ObservationCache(
            store: RejectingObservationsStore(base: base), now: { clock.now })
        let adapter = healthy()

        await refresher([adapter], cache: rejecting).refresh(adapter)

        #expect(try await cache.stations(of: Sample.source) == [Sample.station("old")])
    }

    @Test("running refreshes at once, keeps going after a failure and stops when cancelled")
    func runLoop() async throws {
        let cache = Sample.cache(clock: clock)
        let good = healthy(Sample.source)
        let bad = failing(Sample.otherSource)
        let sleeps = Mutex<[Duration: Int]>([:])
        let refresher = refresher(
            [good, bad], cache: cache,
            sleep: { interval in
                let count = sleeps.withLock {
                    $0[interval, default: 0] += 1

                    return $0[interval] ?? 0
                }

                if count >= 3 {
                    throw CancellationError()
                }
            })

        await refresher.run()

        #expect(good.refreshes.value == 3)
        #expect(bad.refreshes.value == 3)
        #expect(try await cache.reading(at: Sample.id("a"))?.wave != nil)
        #expect(await refresher.outcomes()[Sample.otherSource] != nil)
    }
}

@Suite("SourceRefresher outcomes")
struct SourceRefresherOutcomeTests {
    private let clock = TestClock(Sample.start)

    private let session = URLSession(configuration: .ephemeral)

    private func refresher(
        cache: ObservationCache,
        onOutcome: @escaping @Sendable (SourceID, RefreshOutcome) -> Void
    ) -> SourceRefresher {
        SourceRefresher(
            schedules: [], cache: cache, session: session, now: { clock.now },
            onOutcome: onOutcome)
    }

    @Test("every refresh reports its outcome, a success with the number of observations")
    func reportsSuccess() async {
        let reported = Mutex<[RefreshOutcome]>([])
        let adapter = StubAdapter(
            id: Sample.source,
            stationList: [Sample.station("a")],
            observationList: .success([.wave(Sample.wave(height: 2))])
        )
        let refresher = refresher(cache: Sample.cache(clock: clock)) { source, outcome in
            reported.withLock { $0.append(outcome) }
        }

        await refresher.refresh(adapter)

        #expect(reported.withLock { $0 } == [.success(Sample.start, observations: 1)])
    }

    @Test("a failing refresh reports the failure with its reason")
    func reportsFailure() async {
        let reported = Mutex<[RefreshOutcome]>([])
        let adapter = StubAdapter(
            id: Sample.source,
            stationList: [Sample.station("a")],
            observationList: .failure(.httpStatus(503))
        )
        let refresher = refresher(cache: Sample.cache(clock: clock)) { source, outcome in
            reported.withLock { $0.append(outcome) }
        }

        await refresher.refresh(adapter)

        #expect(
            reported.withLock { $0 }
                == [.failure(Sample.start, String(describing: SourceFault.httpStatus(503)))])
    }
}
