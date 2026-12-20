import DomainTypes
import Foundation
import ObservationStore
import Observations
import Testing

@testable import Composition

@Suite("Composition")
struct CompositionTests {
    private let source: SourceID = "ink.codes.Patrol.source.portus"

    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    private var id: StationID {
        StationID(source: source, key: "2242")
    }

    private var station: Station {
        Station(
            id: id, name: "Cabo de Peñas Buoy", latitude: 43.75, longitude: -6.18, depth: 615)
    }

    private func wave(
        at date: Date? = nil,
        height: Double? = 3.4,
        maxHeight: Double? = 5.2,
        period: Double? = 13.28,
        direction: Double? = 311
    ) -> WaveObservation {
        WaveObservation(
            station: id,
            date: date ?? self.date,
            significantHeight: height,
            maxHeight: maxHeight,
            period: period,
            direction: direction
        )
    }

    private func wind(
        at date: Date? = nil,
        speed: Double? = 7,
        gust: Double? = 12,
        direction: Double? = 225
    ) -> WindObservation {
        WindObservation(
            station: id, date: date ?? self.date, speed: speed, gust: gust, direction: direction)
    }

    private func reading(wave: WaveObservation?, wind: WindObservation?) -> StationReading {
        StationReading(station: station, wave: wave, wind: wind)
    }

    @Test("a wave and a wind observation map field for field in the units they arrive in")
    func completeReading() throws {
        let entry = try #require(SurfEntry(reading: reading(wave: wave(), wind: wind())))

        #expect(entry.wave.middle == 3.4)
        #expect(entry.wave.max == 5.2)
        #expect(entry.wave.period == 13.28)
        #expect(entry.wind?.speed.gust == 12)
        #expect(entry.status == .ok)
        #expect(entry.tide == nil)
        #expect(entry.light == nil)
    }

    @Test("a place carries the coordinate of its station")
    func placeCoordinate() {
        let place = Place(station: station)

        #expect(place.coordinate == Coordinate(latitude: 43.75, longitude: -6.18))
    }

    @Test("a bearing from true north becomes the point the wave comes from")
    func directionRounding() throws {
        let entry = try #require(SurfEntry(reading: reading(wave: wave(), wind: wind())))

        #expect(entry.wave.direction?.cardinal == .northWest)
        #expect(entry.wind?.direction?.cardinal == .southWest)
    }

    @Test("an observation carries one wind speed, which fills both the mean and the current")
    func windSpeedFillsBoth() throws {
        let entry = try #require(SurfEntry(reading: reading(wave: wave(), wind: wind())))

        #expect(entry.wind?.speed.middle == 7)
        #expect(entry.wind?.speed.current == 7)
    }

    @Test("a buoy without wind yields an entry without wind")
    func wavesOnly() throws {
        let entry = try #require(SurfEntry(reading: reading(wave: wave(), wind: nil)))

        #expect(entry.wind == nil)
    }

    @Test("a measurement the buoy did not report stays absent instead of becoming zero")
    func absentStaysNil() throws {
        let partial = wave(maxHeight: nil, direction: nil)

        let entry = try #require(SurfEntry(reading: reading(wave: partial, wind: nil)))

        #expect(entry.wave.max == nil)
        #expect(entry.wave.direction == nil)
        #expect(entry.wave.middle == 3.4)
    }

    @Test("the place is the station: its name, its source as the plugin, and the same id")
    func placeIsTheStation() throws {
        let entry = try #require(SurfEntry(reading: reading(wave: wave(), wind: nil)))

        #expect(entry.place.name == "Cabo de Peñas Buoy")
        #expect(entry.place.pluginID.rawValue == source.rawValue)
        #expect(entry.place.key == "2242")
        #expect(entry.place.id.description == id.description)
    }

    @Test("a station without any observation yields no entry")
    func nothingObserved() {
        #expect(SurfEntry(reading: reading(wave: nil, wind: nil)) == nil)
    }

    @Test("an observation without any measurement counts as absent")
    func emptyObservationIsAbsent() {
        let empty = wave(height: nil, maxHeight: nil, period: nil, direction: nil)
        let calm = wind(speed: nil, gust: nil, direction: nil)

        #expect(SurfEntry(reading: reading(wave: empty, wind: calm)) == nil)
    }

    @Test("wind alone yields an entry whose wave says nothing was reported")
    func windOnly() throws {
        let entry = try #require(SurfEntry(reading: reading(wave: nil, wind: wind())))

        #expect(entry.wave.middle == nil)
        #expect(entry.wave.max == nil)
        #expect(entry.wave.period == nil)
        #expect(entry.wave.direction == nil)
        #expect(entry.wind?.speed.current == 7)
    }

    @Test("an empty wave next to real wind leaves the wave empty instead of dropping the entry")
    func emptyWaveNextToWind() throws {
        let empty = wave(height: nil, maxHeight: nil, period: nil, direction: nil)

        let entry = try #require(SurfEntry(reading: reading(wave: empty, wind: wind())))

        #expect(entry.wave.middle == nil)
        #expect(entry.wind?.direction?.cardinal == .southWest)
    }

    @Test("the entry is dated by the oldest observation it uses")
    func oldestDate() throws {
        let earlier = date.addingTimeInterval(-3600)

        let entry = try #require(
            SurfEntry(reading: reading(wave: wave(at: earlier), wind: wind())))

        #expect(entry.date == earlier)
    }

    @Test("a composed entry survives the Codable round trip the endpoint uses")
    func codableRoundTrip() throws {
        let entry = try #require(SurfEntry(reading: reading(wave: wave(), wind: nil)))

        let decoded = try JSONDecoder().decode(SurfEntry.self, from: JSONEncoder().encode(entry))

        #expect(decoded == entry)
    }
}
