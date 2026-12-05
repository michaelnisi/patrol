import Foundation
import Observations
import Testing

@testable import DMI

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
        let components = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!
        let coords = components.queryItems?.first { $0.name == "coords" }?.value ?? ""
        let reply = Self.replies[coords] ?? (404, Data())
        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: reply.status,
            httpVersion: nil,
            headerFields: ["Content-Type": "application/geo+json"]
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
            "POINT(8.58 57.15)": (200, Fixture.reading),
            "POINT(8.46 57.05)": (200, Fixture.reading),
            "POINT(8.33 56.96)": (200, Fixture.reading),
            "POINT(8.29 56.93)": (200, Fixture.reading),
        ]
    }
}

private final class FailingStub: StubProtocol, @unchecked Sendable {
    override class var replies: [String: Reply] {
        [
            "POINT(8.58 57.15)": (200, Fixture.reading),
            "POINT(8.46 57.05)": (503, Data()),
            "POINT(8.33 56.96)": (200, Fixture.reading),
            "POINT(8.29 56.93)": (200, Fixture.reading),
        ]
    }
}

private final class UnavailableStub: StubProtocol, @unchecked Sendable {
    override class var replies: [String: Reply] {
        [:]
    }
}

@Suite("DMI")
struct DMITests {
    private let station = StationID(source: DMI.sourceID, key: "klitmoller")

    private let validTime = Date(timeIntervalSince1970: 1_796_454_000)

    private let adapter = DMI(now: { Date(timeIntervalSince1970: 1_796_455_234) })

    private func session(_ stub: StubProtocol.Type) -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [stub]

        return URLSession(configuration: configuration)
    }

    private func observations(from data: Data, mimeType: String? = "application/geo+json") throws
        -> [Observation]
    {
        try adapter.observations(from: data, mimeType: mimeType, station: station)
    }

    private func wave(in observations: [Observation]) -> WaveObservation? {
        observations.compactMap { (observation) -> WaveObservation? in
            guard case .wave(let wave) = observation else {
                return nil
            }

            return wave
        }.first
    }

    private func wind(in observations: [Observation]) -> WindObservation? {
        observations.compactMap { (observation) -> WindObservation? in
            guard case .wind(let wind) = observation else {
                return nil
            }

            return wind
        }.first
    }

    @Test
    func offersTheFourSpots() async throws {
        let stations = try await adapter.stations(using: session(UnavailableStub.self))

        #expect(
            stations.map(\.id.key) == ["hanstholm", "klitmoller", "vorupor", "stenbjerg"])
        #expect(stations.map(\.name) == ["Hanstholm", "Klitmøller", "Vorupør", "Stenbjerg"])
        #expect(stations.allSatisfy { $0.id.source == DMI.sourceID })
    }

    @Test
    func fetchesEverySpot() async throws {
        let observations = try await adapter.observations(using: session(HealthyStub.self))

        #expect(observations.count == 8)
        #expect(Set(observations.map(\.station.key)).count == 4)
    }

    @Test
    func failingSpotLeavesOthers() async throws {
        let observations = try await adapter.observations(using: session(FailingStub.self))

        #expect(observations.count == 6)
        #expect(!observations.map(\.station.key).contains("klitmoller"))
    }

    @Test
    func everySpotFailing() async {
        await #expect(throws: SourceFault.httpStatus(404)) {
            try await adapter.observations(using: session(UnavailableStub.self))
        }
    }

    @Test
    func requestAsksForTheCurrentHourAtTheSpot() throws {
        let request = try adapter.request(for: DMI.Spot.klitmoller.station)
        let components = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!
        let query = Dictionary(
            uniqueKeysWithValues: components.queryItems!.map { ($0.name, $0.value!) })

        #expect(components.host == "opendataapi.dmi.dk")
        #expect(components.path == "/v1/forecastedr/collections/wam_dw/position")
        #expect(query["coords"] == "POINT(8.46 57.05)")
        #expect(query["crs"] == "crs84")
        #expect(query["datetime"] == "2026-12-05T07:00:00Z")
        #expect(query["f"] == "GeoJSON")
        #expect(
            query["parameter-name"]
                == "significant-wave-height,dominant-wave-period,mean-wave-dir,wind-speed,wind-dir"
        )
    }

    @Test
    func waveIsInSIUnits() throws {
        let wave = try #require(wave(in: try observations(from: Fixture.reading)))

        #expect(wave.significantHeight == 0.89453524)
        #expect(wave.period == 5.038603)
        #expect(wave.direction == 272.0091)
        #expect(wave.maxHeight == nil)
    }

    @Test
    func windIsInSIUnits() throws {
        let wind = try #require(wind(in: try observations(from: Fixture.reading)))

        #expect(wind.speed == 5.28373)
        #expect(wind.direction == 200.09665)
        #expect(wind.gust == nil)
    }

    @Test
    func datesObservationsByValidTime() throws {
        let observations = try observations(from: Fixture.reading)

        #expect(observations.map(\.date) == [validTime, validTime])
    }

    @Test
    func carriesRequestedStation() throws {
        let observations = try observations(from: Fixture.reading)

        #expect(observations.allSatisfy { $0.station == station })
    }

    @Test
    func acceptsPlainJSON() throws {
        #expect(try observations(from: Fixture.reading, mimeType: "application/json").count == 2)
    }

    @Test
    func nullWindKeepsTheWaves() throws {
        let observations = try observations(from: Fixture.readingWithNullWind)

        #expect(wave(in: observations) != nil)
        #expect(wind(in: observations) == nil)
    }

    @Test
    func nullWavesKeepTheWind() throws {
        let observations = try observations(from: Fixture.readingWithNullWaves)

        #expect(wave(in: observations) == nil)
        #expect(wind(in: observations) != nil)
    }

    @Test
    func missingParameterThrows() {
        #expect(throws: SourceFault.missingColumn("dominant-wave-period")) {
            try observations(from: Fixture.readingWithoutPeriod)
        }
    }

    @Test
    func textValueThrows() {
        #expect(throws: SourceFault.decoding) {
            try observations(from: Fixture.readingWithTextValue)
        }
    }

    @Test
    func missingValidTimeThrows() {
        #expect(throws: SourceFault.decoding) {
            try observations(from: Fixture.readingWithoutStep)
        }
    }

    @Test
    func noFeaturesThrows() {
        #expect(throws: SourceFault.decoding) {
            try observations(from: Fixture.noFeatures)
        }
    }

    @Test
    func unexpectedMediaTypeThrows() {
        #expect(throws: SourceFault.unexpectedMediaType("text/html")) {
            try observations(from: Fixture.reading, mimeType: "text/html")
        }
    }
}
