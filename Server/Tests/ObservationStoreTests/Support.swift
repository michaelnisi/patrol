import Foundation
import Observations
import Synchronization

@testable import ObservationStore

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

final class TestClock: Sendable {
    private let current: Mutex<Date>

    init(_ start: Date) {
        current = Mutex(start)
    }

    var now: Date {
        current.withLock { $0 }
    }

    func advance(by interval: TimeInterval) {
        current.withLock { $0 = $0.addingTimeInterval(interval) }
    }
}

final class Counter: Sendable {
    private let count = Mutex(0)

    var value: Int {
        count.withLock { $0 }
    }

    @discardableResult
    func increment() -> Int {
        count.withLock {
            $0 += 1

            return $0
        }
    }
}

actor SlowKeyValueStore: KeyValueStore {
    private let base: InMemoryKeyValueStore

    init(now: @escaping @Sendable () -> Date) {
        base = InMemoryKeyValueStore(now: now)
    }

    func value(for key: String) async throws -> Data? {
        for _ in 0..<10 {
            await Task.yield()
        }

        return try await base.value(for: key)
    }

    func set(_ value: Data, for key: String, expiresIn lifetime: Duration) async throws {
        try await base.set(value, for: key, expiresIn: lifetime)
    }
}

enum Sample {
    static let source: SourceID = "test.source"

    static let otherSource: SourceID = "test.other"

    static let start = Date(timeIntervalSince1970: 1_700_000_000)

    static func id(_ key: String, source: SourceID = Sample.source) -> StationID {
        StationID(source: source, key: key)
    }

    static func station(_ key: String, source: SourceID = Sample.source, depth: Double? = nil)
        -> Station
    {
        Station(
            id: id(key, source: source),
            name: "Buoy \(key)",
            latitude: 43.75,
            longitude: -6.18,
            depth: depth
        )
    }

    static func wave(
        _ key: String = "a",
        at date: Date = Sample.start,
        height: Double? = nil,
        maxHeight: Double? = nil,
        period: Double? = nil,
        direction: Double? = nil
    ) -> WaveObservation {
        WaveObservation(
            station: id(key),
            date: date,
            significantHeight: height,
            maxHeight: maxHeight,
            period: period,
            direction: direction
        )
    }

    static func wind(
        _ key: String = "a",
        at date: Date = Sample.start,
        speed: Double? = nil,
        gust: Double? = nil,
        direction: Double? = nil
    ) -> WindObservation {
        WindObservation(
            station: id(key), date: date, speed: speed, gust: gust, direction: direction)
    }

    static func cache(clock: TestClock, store: InMemoryKeyValueStore? = nil) -> ObservationCache {
        ObservationCache(
            store: store ?? InMemoryKeyValueStore(now: { clock.now }),
            now: { clock.now }
        )
    }
}
