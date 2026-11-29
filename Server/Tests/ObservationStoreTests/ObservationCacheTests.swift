import Foundation
import Observations
import Testing

@testable import ObservationStore

@Suite("ObservationCache")
struct ObservationCacheTests {
    private let clock = TestClock(Sample.start)

    private var cache: ObservationCache {
        Sample.cache(clock: clock)
    }

    private func prepared(_ stations: [Station] = [Sample.station("a")]) async throws
        -> ObservationCache
    {
        let cache = Sample.cache(clock: clock)

        try await cache.replaceStations(of: Sample.source, with: stations)

        return cache
    }

    private func wave(in cache: ObservationCache, at key: String = "a") async throws
        -> WaveObservation?
    {
        try await cache.reading(at: Sample.id(key))?.wave
    }

    @Test("a newer observation replaces an older one")
    func newerReplaces() async throws {
        let cache = try await prepared()
        let later = Sample.start.addingTimeInterval(3600)

        try await cache.store([.wave(Sample.wave(height: 1))])
        try await cache.store([.wave(Sample.wave(at: later, height: 2))])

        #expect(try await wave(in: cache)?.significantHeight == 2)
    }

    @Test("an older observation never replaces a newer one")
    func olderIgnored() async throws {
        let cache = try await prepared()
        let earlier = Sample.start.addingTimeInterval(-3600)

        try await cache.store([.wave(Sample.wave(height: 2))])
        try await cache.store([.wave(Sample.wave(at: earlier, height: 1))])

        #expect(try await wave(in: cache)?.significantHeight == 2)
    }

    @Test("at the same moment an absent measurement never overwrites a present one")
    func absentNeverOverwritesPresent() async throws {
        let cache = try await prepared()

        try await cache.store([.wave(Sample.wave(height: 2, period: 9))])
        try await cache.store([.wave(Sample.wave(height: nil, period: nil))])

        let stored = try await wave(in: cache)

        #expect(stored?.significantHeight == 2)
        #expect(stored?.period == 9)
    }

    @Test("at the same moment a present measurement fills an absent one")
    func presentFillsAbsent() async throws {
        let cache = try await prepared()

        try await cache.store([.wave(Sample.wave(height: 2))])
        try await cache.store([.wave(Sample.wave(period: 9))])

        let stored = try await wave(in: cache)

        #expect(stored?.significantHeight == 2)
        #expect(stored?.period == 9)
    }

    @Test("a newer observation without a measurement means the source did not report it")
    func newerAbsentReplaces() async throws {
        let cache = try await prepared()
        let later = Sample.start.addingTimeInterval(3600)

        try await cache.store([.wave(Sample.wave(height: 2, maxHeight: 3))])
        try await cache.store([.wave(Sample.wave(at: later, height: 2.5, maxHeight: nil))])

        let stored = try await wave(in: cache)

        #expect(stored?.significantHeight == 2.5)
        #expect(stored?.maxHeight == nil)
    }

    @Test("several rows for one station in one batch keep the newest")
    func batchKeepsNewest() async throws {
        let cache = try await prepared()
        let later = Sample.start.addingTimeInterval(3600)

        try await cache.store([
            .wave(Sample.wave(at: later, height: 2)),
            .wave(Sample.wave(height: 1)),
        ])

        #expect(try await wave(in: cache)?.significantHeight == 2)
    }

    @Test("wave and wind are kept side by side per station")
    func waveAndWind() async throws {
        let cache = try await prepared()

        try await cache.store([.wave(Sample.wave(height: 2)), .wind(Sample.wind(speed: 7))])

        let reading = try await cache.reading(at: Sample.id("a"))

        #expect(reading?.wave?.significantHeight == 2)
        #expect(reading?.wind?.speed == 7)
    }

    @Test("wave and wind age independently, and a station outlives its observations")
    func independentAging() async throws {
        let cache = try await prepared()
        let hour: TimeInterval = 3600

        try await cache.store([.wave(Sample.wave(height: 2))])
        clock.advance(by: 5 * hour)
        try await cache.store([.wind(Sample.wind(at: clock.now, speed: 7))])
        clock.advance(by: 2 * hour)

        let reading = try await cache.reading(at: Sample.id("a"))

        #expect(reading?.station.id == Sample.id("a"))
        #expect(reading?.wave == nil)
        #expect(reading?.wind?.speed == 7)
    }

    @Test("an observation older than the maximum age is dropped even when its key is fresh")
    func oldObservationDroppedDespiteFreshKey() async throws {
        let cache = try await prepared()
        let fourDaysAgo = Sample.start.addingTimeInterval(-4 * 24 * 3600)

        try await cache.store([.wave(Sample.wave(at: fourDaysAgo, height: 2))])

        #expect(try await wave(in: cache) == nil)
    }

    @Test("a station carries its name, position and depth")
    func stationMetadata() async throws {
        let cache = try await prepared([Sample.station("a", depth: 615)])

        let station = try await cache.reading(at: Sample.id("a"))?.station

        #expect(station?.name == "Buoy a")
        #expect(station?.latitude == 43.75)
        #expect(station?.depth == 615)
    }

    @Test("a station the source no longer lists is gone, and other sources are untouched")
    func retiredStation() async throws {
        let cache = try await prepared([Sample.station("a"), Sample.station("b")])

        try await cache.replaceStations(
            of: Sample.otherSource, with: [Sample.station("x", source: Sample.otherSource)])
        try await cache.store([.wave(Sample.wave("b", height: 2))])
        try await cache.replaceStations(of: Sample.source, with: [Sample.station("a")])

        let readings = try await cache.readings(of: [Sample.source, Sample.otherSource])

        #expect(readings.map(\.station.id.key) == ["a", "x"])
        #expect(try await cache.reading(at: Sample.id("b")) == nil)
    }

    @Test(
        "a date keeps its fractional seconds, so the same reading is recognized as the same moment")
    func fractionalSecondsSurvive() async throws {
        let cache = try await prepared()
        let moment = Sample.start.addingTimeInterval(0.5)

        try await cache.store([.wave(Sample.wave(at: moment, height: 2, period: 9))])
        try await cache.store([.wave(Sample.wave(at: moment, height: nil, period: nil))])

        let stored = try await wave(in: cache)

        #expect(stored?.date == moment)
        #expect(stored?.significantHeight == 2)
        #expect(stored?.period == 9)
    }

    @Test("overlapping stores for one station both land")
    func overlappingStores() async throws {
        let cache = ObservationCache(
            store: SlowKeyValueStore(now: { clock.now }), now: { clock.now })

        try await cache.replaceStations(of: Sample.source, with: [Sample.station("a")])

        async let height: Void = cache.store([.wave(Sample.wave(height: 2))])
        async let period: Void = cache.store([.wave(Sample.wave(period: 9))])

        try await height
        try await period

        let stored = try await wave(in: cache)

        #expect(stored?.significantHeight == 2)
        #expect(stored?.period == 9)
    }

    @Test("a batch read returns the requested stations in request order and skips unlisted ones")
    func batchRead() async throws {
        let cache = try await prepared([Sample.station("a"), Sample.station("b")])

        try await cache.store([
            .wave(Sample.wave("a", height: 1)), .wave(Sample.wave("b", height: 2)),
        ])

        let readings = try await cache.readings(at: [
            Sample.id("b"), Sample.id("ghost"), Sample.id("a"),
        ])

        #expect(readings.map(\.station.id.key) == ["b", "a"])
        #expect(readings.first?.wave?.significantHeight == 2)
    }

    @Test("a batch read asks each source for its station list once")
    func batchReadAcrossSources() async throws {
        let cache = try await prepared([Sample.station("a")])

        try await cache.replaceStations(
            of: Sample.otherSource, with: [Sample.station("x", source: Sample.otherSource)])

        let readings = try await cache.readings(at: [
            Sample.id("a"), Sample.id("x", source: Sample.otherSource), Sample.id("a"),
        ])

        #expect(readings.map(\.station.id.key) == ["a", "x", "a"])
    }

    @Test("a batch read drops stale observations like a single read")
    func batchReadDropsStale() async throws {
        let cache = try await prepared()
        let fourDaysAgo = Sample.start.addingTimeInterval(-4 * 24 * 3600)

        try await cache.store([.wave(Sample.wave(at: fourDaysAgo, height: 2))])

        let readings = try await cache.readings(at: [Sample.id("a")])

        #expect(readings.first?.wave == nil)
        #expect(readings.first?.station.id == Sample.id("a"))
    }

    @Test("an observation for a station nobody lists is not served")
    func unlistedStation() async throws {
        let cache = try await prepared()

        try await cache.store([.wave(Sample.wave("ghost", height: 2))])

        #expect(try await cache.reading(at: Sample.id("ghost")) == nil)
    }

    @Test("the stored documents and their keys are pinned, behind a versioned prefix")
    func storedDocuments() async throws {
        let store = InMemoryKeyValueStore(now: { clock.now })
        let cache = Sample.cache(clock: clock, store: store)

        try await cache.replaceStations(
            of: Sample.source, with: [Sample.station("a", depth: 615)])
        try await cache.store([
            .wave(Sample.wave(height: 3.4, period: 13.28)),
            .wind(Sample.wind(speed: 7)),
        ])

        let stations = try await store.value(for: "patrol:v2:stations/test.source")
        let observations = try await store.value(
            for: "patrol:v2:observations/test.source/a")

        #expect(
            stations.flatMap { String(decoding: $0, as: UTF8.self) }
                == #"[{"depth":615,"id":{"key":"a","source":"test.source"},"latitude":43.75,"longitude":-6.18,"name":"Buoy a"}]"#
        )
        #expect(
            observations.flatMap { String(decoding: $0, as: UTF8.self) }
                == #"{"wave":{"date":721692800,"period":13.28,"significantHeight":3.4,"station":{"key":"a","source":"test.source"}},"wind":{"date":721692800,"speed":7,"station":{"key":"a","source":"test.source"}}}"#
        )
    }
}
