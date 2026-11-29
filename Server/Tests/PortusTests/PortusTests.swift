import Foundation
import Observations
import Testing

@testable import Portus

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

private typealias Reply = (status: Int, data: Data)

private class StubProtocol: URLProtocol, @unchecked Sendable {
    class var replies: [String: Reply] {
        [:]
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let reply = Self.replies[request.url!.path] ?? (404, Data())
        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: reply.status,
            httpVersion: nil,
            headerFields: ["Content-Type": "application/json"]
        )!

        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private final class HealthyStub: StubProtocol, @unchecked Sendable {
    override class var replies: [String: Reply] {
        [
            "/portussvr/api/estaciones/rt/WAVE": (200, Fixture.stationList),
            "/portussvr/api/lastData/station/2242": (200, Fixture.reading),
            "/portussvr/api/lastData/station/2136": (200, Fixture.reading),
        ]
    }
}

private final class FailingStub: StubProtocol, @unchecked Sendable {
    override class var replies: [String: Reply] {
        [
            "/portussvr/api/estaciones/rt/WAVE": (200, Fixture.stationList),
            "/portussvr/api/lastData/station/2242": (200, Fixture.reading),
            "/portussvr/api/lastData/station/2136": (503, Data()),
        ]
    }
}

private final class UnavailableStub: StubProtocol, @unchecked Sendable {
    override class var replies: [String: Reply] {
        [
            "/portussvr/api/estaciones/rt/WAVE": (200, Fixture.stationList),
            "/portussvr/api/lastData/station/2242": (503, Data()),
            "/portussvr/api/lastData/station/2136": (503, Data()),
        ]
    }
}

@Suite("Portus")
struct PortusTests {
    private let adapter = Portus()

    private let json = "application/json"

    private let station = StationID(source: Portus.sourceID, key: "2242")

    private func waves(in observations: [Observation]) -> [WaveObservation] {
        observations.compactMap {
            guard case .wave(let wave) = $0 else {
                return nil
            }

            return wave
        }
    }

    private func session(_ stub: StubProtocol.Type) -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [stub]

        return URLSession(configuration: configuration)
    }

    @Test("each offshore buoy is fetched and the readings come back in station order")
    func fetchesEveryStation() async throws {
        let observations = try await adapter.observations(using: session(HealthyStub.self))

        #expect(observations.map(\.station.key) == ["2242", "2242", "2136", "2136"])
    }

    @Test("one failing station does not keep the others from being returned")
    func failingStationLeavesOthers() async throws {
        let observations = try await adapter.observations(using: session(FailingStub.self))

        #expect(observations.map(\.station.key) == ["2242", "2242"])
    }

    @Test("when every station fails the refresh fails")
    func everyStationFailing() async {
        await #expect(throws: SourceFault.httpStatus(503)) {
            try await adapter.observations(using: session(UnavailableStub.self))
        }
    }

    @Test("the station list keeps only available offshore buoys")
    func keepsAvailableOffshoreBuoys() throws {
        let stations = try adapter.stations(from: Fixture.stationList, mimeType: json)

        #expect(stations.map(\.id.key) == ["2242", "2136"])
        #expect(Set(stations.map(\.id.source)) == [Portus.sourceID])
    }

    @Test("a listed station carries its name, position and depth")
    func carriesStationMetadata() throws {
        let stations = try adapter.stations(from: Fixture.stationList, mimeType: json)

        let capePenas = try #require(stations.first)

        #expect(capePenas.name == "Cabo de Peñas Buoy")
        #expect(capePenas.latitude == 43.75)
        #expect(capePenas.longitude == -6.18)
        #expect(capePenas.depth == 615)
    }

    @Test("a missing depth stays absent instead of becoming zero")
    func missingDepthStaysNil() throws {
        let stations = try adapter.stations(from: Fixture.stationList, mimeType: json)

        let bilbao = try #require(stations.last)

        #expect(bilbao.depth == nil)
    }

    @Test("coordinates are rounded, because the list widens 32-bit floats")
    func roundsCoordinates() throws {
        let data = Data(
            """
            [{"longitud":-1.8889000415802002,"latitud":43.362850189208984,"id":1,
              "red":{"tipoRed":"REDEXT"},"nombre":"A","altitudProfundidad":1.0,"disponible":true}]
            """.utf8)

        let station = try #require(try adapter.stations(from: data, mimeType: json).first)

        #expect(station.latitude == 43.36285)
        #expect(station.longitude == -1.8889)
    }

    @Test("a station list entry without a name fails loudly")
    func listWithoutNameFails() {
        #expect(throws: SourceFault.decoding) {
            try adapter.stations(from: Fixture.stationListWithoutName, mimeType: json)
        }
    }

    @Test("a station list in another media type is rejected")
    func listMediaType() {
        #expect(throws: SourceFault.unexpectedMediaType("text/html")) {
            try adapter.stations(from: Fixture.stationList, mimeType: "text/html")
        }
    }

    @Test("the station list is one GET, never one request per station")
    func stationListRequest() throws {
        let request = try adapter.stationListRequest()

        #expect(request.httpMethod == "GET")
        #expect(
            request.url?.absoluteString
                == "https://portus.puertos.es/portussvr/api/estaciones/rt/WAVE?locale=en")
    }

    @Test("newest readings are one POST per station asking for wave and wind together")
    func readingRequest() throws {
        let request = try adapter.request(for: station)

        #expect(request.httpMethod == "POST")
        #expect(
            request.url?.absoluteString
                == "https://portus.puertos.es/portussvr/api/lastData/station/2242?locale=en")
        #expect(request.httpBody == Data(#"["WAVE","WIND"]"#.utf8))
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test("values arrive as strings and are divided by their factor")
    func scalesByFactor() throws {
        let observations = try adapter.observations(
            from: Fixture.reading, mimeType: json, station: station)

        let wave = try #require(waves(in: observations).first)

        #expect(wave.significantHeight == 3.4)
        #expect(wave.period == 13.28)
        #expect(wave.direction == 311)
    }

    @Test("a null maximum height stays absent instead of becoming zero")
    func nullStaysNil() throws {
        let observations = try adapter.observations(
            from: Fixture.reading, mimeType: json, station: station)

        let wave = try #require(waves(in: observations).first)

        #expect(wave.maxHeight == nil)
    }

    @Test("a time without a zone is read as UTC")
    func readsTimeAsUTC() throws {
        let observations = try adapter.observations(
            from: Fixture.reading, mimeType: json, station: station)

        let wave = try #require(waves(in: observations).first)

        #expect(wave.date == Date(timeIntervalSince1970: 1_795_874_400))
    }

    @Test("an observation carries the station it was requested for")
    func carriesRequestedStation() throws {
        let observations = try adapter.observations(
            from: Fixture.reading, mimeType: json, station: station)

        #expect(observations.map(\.station) == [station, station])
    }

    @Test("a buoy that does not report a maximum height at all still yields its other values")
    func absentMaximumHeightColumnStaysNil() throws {
        let observations = try adapter.observations(
            from: Fixture.readingWithoutMaximumHeightColumn, mimeType: json, station: station)

        let wave = try #require(waves(in: observations).first)

        #expect(wave.maxHeight == nil)
        #expect(wave.significantHeight == 0.7)
        #expect(wave.period == 3.52)
        #expect(wave.direction == 119)
    }

    private func winds(in observations: [Observation]) -> [WindObservation] {
        observations.compactMap {
            guard case .wind(let wind) = $0 else {
                return nil
            }

            return wind
        }
    }

    @Test("wind speed is divided by its factor and the direction stays degrees from true north")
    func windScalesByFactor() throws {
        let observations = try adapter.observations(
            from: Fixture.reading, mimeType: json, station: station)

        let wind = try #require(winds(in: observations).first)

        #expect(wind.speed == 4.45)
        #expect(wind.direction == 250)
    }

    @Test("the source has no gust column, so the gust stays absent")
    func gustStaysNil() throws {
        let observations = try adapter.observations(
            from: Fixture.reading, mimeType: json, station: station)

        let wind = try #require(winds(in: observations).first)

        #expect(wind.gust == nil)
    }

    @Test("wind carries the requested station and the time of the shared reading")
    func windStationAndDate() throws {
        let observations = try adapter.observations(
            from: Fixture.reading, mimeType: json, station: station)

        let wind = try #require(winds(in: observations).first)
        let wave = try #require(waves(in: observations).first)

        #expect(wind.station == station)
        #expect(wind.date == wave.date)
    }

    @Test("a calm reading stays zero instead of reading as absent")
    func calmStaysZero() throws {
        let observations = try adapter.observations(
            from: Fixture.readingWithCalmWind, mimeType: json, station: station)

        let wind = try #require(winds(in: observations).first)

        #expect(wind.speed == 0)
        #expect(wind.direction == 349)
    }

    @Test("a buoy without wind columns still yields its waves and no wind")
    func buoyWithoutWindSensor() throws {
        let observations = try adapter.observations(
            from: Fixture.readingWithoutWindColumns, mimeType: json, station: station)

        #expect(waves(in: observations).count == 1)
        #expect(winds(in: observations).isEmpty)
    }

    @Test("a buoy reporting only half of its wind still yields its waves, and no wind")
    func halfAWindReportKeepsTheWaves() throws {
        let observations = try adapter.observations(
            from: Fixture.readingWithOnlyWindSpeed, mimeType: json, station: station)

        #expect(waves(in: observations).count == 1)
        #expect(winds(in: observations).isEmpty)
    }

    @Test("a wind value that is not a number never costs a buoy its waves")
    func unreadableWindKeepsTheWaves() throws {
        let observations = try adapter.observations(
            from: Fixture.readingWithUnreadableWind, mimeType: json, station: station)

        #expect(waves(in: observations).count == 1)
        #expect(winds(in: observations).isEmpty)
    }

    @Test("a reading whose wind was not measured yields no wind observation")
    func unmeasuredWindYieldsNothing() throws {
        let observations = try adapter.observations(
            from: Fixture.readingWithUnmeasuredWind, mimeType: json, station: station)

        #expect(waves(in: observations).count == 1)
        #expect(winds(in: observations).isEmpty)
    }

    @Test("a reading without any values yields no observation")
    func emptyReadingYieldsNothing() throws {
        let observations = try adapter.observations(
            from: Fixture.readingWithoutValues, mimeType: json, station: station)

        #expect(observations.isEmpty)
    }

    @Test("a missing column throws, so a changed response is never taken for an absent value")
    func missingColumnThrows() {
        #expect(throws: SourceFault.missingColumn("tp")) {
            try adapter.observations(
                from: Fixture.readingWithoutPeakPeriod, mimeType: json, station: station)
        }
    }

    @Test("a value that is not a number fails loudly")
    func textValueThrows() {
        #expect(throws: SourceFault.decoding) {
            try adapter.observations(
                from: Fixture.readingWithTextValue, mimeType: json, station: station)
        }
    }

    @Test("an unreadable time fails loudly")
    func unreadableTimeThrows() {
        #expect(throws: SourceFault.decoding) {
            try adapter.observations(
                from: Fixture.readingWithUnreadableTime, mimeType: json, station: station)
        }
    }

    @Test("a reading in another media type is rejected")
    func readingMediaType() {
        #expect(throws: SourceFault.unexpectedMediaType("text/html")) {
            try adapter.observations(
                from: Fixture.reading, mimeType: "text/html", station: station)
        }
    }
}
