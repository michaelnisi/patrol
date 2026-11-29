import ConditionsPlugin
import DomainTypes
import Foundation
import XCTest

@testable import PatrolServer

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

private final class StubProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var reply: (status: Int, mimeType: String, body: Data)?

    nonisolated(unsafe) static var requested: URL?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        Self.requested = request.url

        let reply = Self.reply ?? (404, "text/plain", Data())
        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: reply.status,
            httpVersion: nil,
            headerFields: ["Content-Type": reply.mimeType]
        )!

        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class PatrolServerTests: XCTestCase {
    private let source: PluginID = "ink.codes.Patrol.source.portus"

    private let json = "application/json"

    private var place: Place {
        Place(pluginID: source, key: "2242", name: "Cabo de Peñas Buoy")
    }

    private var plugin: PatrolServer {
        PatrolServer(
            id: source, places: [place],
            baseURL: URL(string: "https://server.example")!)
    }

    private func entry(for place: Place) -> SurfEntry {
        SurfEntry(
            date: Date(timeIntervalSince1970: 1_700_000_000),
            place: place,
            status: .ok,
            wave: .init(
                max: nil, middle: 3.4, period: 13.28, direction: .init(cardinal: .northWest)),
            wind: nil,
            tide: nil,
            light: nil
        )
    }

    private func body(entries: [SurfEntry], unavailable: [PlaceID] = []) throws -> Data {
        try WireFormat.makeEncoder().encode(
            ConditionsResponse(entries: entries, unavailable: unavailable))
    }

    private var session: URLSession {
        let configuration = URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [StubProtocol.self]

        return URLSession(configuration: configuration)
    }

    override func setUp() {
        super.setUp()

        StubProtocol.reply = nil
        StubProtocol.requested = nil
    }

    func testTheRequestAsksForOnePlaceByItsURL() throws {
        let request = try plugin.deferredRequest(for: place)

        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(
            request.url?.absoluteString,
            "https://server.example/conditions?place=patrol://place/ink.codes.Patrol.source.portus/2242"
        )
        XCTAssertEqual(request.value(forHTTPHeaderField: "Accept"), "application/json")
    }

    func testTheDefaultBaseURLIsTheCloudflareHostname() throws {
        let request = try PatrolServer(id: source, places: [place]).deferredRequest(for: place)

        XCTAssertEqual(request.url?.host, "patrol.michaelnisi.com")
        XCTAssertEqual(request.url?.scheme, "https")
    }

    func testAPlaceOfAnotherPluginIsUnknown() {
        let foreign = Place(pluginID: "someone.else", key: "2242", name: "Elsewhere")

        XCTAssertThrowsError(try plugin.deferredRequest(for: foreign)) {
            XCTAssertEqual($0 as? ConditionsFault, .unknownPlace(foreign.id))
        }
    }

    func testTheEntryForThePlaceComesBack() async throws {
        let data = try body(entries: [entry(for: place)])

        let decoded = try await plugin.decodeDeferred(data, mimeType: json, for: place)

        XCTAssertEqual(decoded, entry(for: place))
    }

    func testAPlaceWithoutAReadingIsUnavailable() async throws {
        let data = try body(entries: [], unavailable: [place.id])

        do {
            _ = try await plugin.decodeDeferred(data, mimeType: json, for: place)
            XCTFail("expected a fault")
        } catch {
            XCTAssertEqual(
                error as? ConditionsFault, .unavailable("no recent reading for \(place.name)"))
        }
    }

    func testAnEntryForAnotherPlaceIsAMismatch() async throws {
        let other = Place(pluginID: source, key: "2136", name: "Bilbao")
        let data = try body(entries: [entry(for: other)])

        do {
            _ = try await plugin.decodeDeferred(data, mimeType: json, for: place)
            XCTFail("expected a fault")
        } catch {
            XCTAssertEqual(
                error as? ConditionsFault, .placeMismatch(expected: place.id, actual: other.id))
        }
    }

    func testAnotherMediaTypeIsRejected() async throws {
        let data = try body(entries: [entry(for: place)])

        do {
            _ = try await plugin.decodeDeferred(data, mimeType: "text/html", for: place)
            XCTFail("expected a fault")
        } catch {
            XCTAssertEqual(error as? ConditionsFault, .unexpectedMediaType("text/html"))
        }
    }

    func testUnreadableJSONIsADecodingFault() async {
        do {
            _ = try await plugin.decodeDeferred(Data("{}".utf8), mimeType: json, for: place)
            XCTFail("expected a fault")
        } catch {
            XCTAssertEqual(error as? ConditionsFault, .decoding)
        }
    }

    func testFetchingGoesThroughTheSessionAndDecodesTheEntry() async throws {
        StubProtocol.reply = (200, json, try body(entries: [entry(for: place)]))

        let decoded = try await plugin.conditions(for: place, using: session)

        XCTAssertEqual(decoded, entry(for: place))
        XCTAssertEqual(StubProtocol.requested?.host, "server.example")
        XCTAssertEqual(StubProtocol.requested?.path, "/conditions")
    }

    func testAServerErrorIsUnavailableInsteadOfBeingParsed() async {
        StubProtocol.reply = (500, "text/plain", Data("oops".utf8))

        do {
            _ = try await plugin.conditions(for: place, using: session)
            XCTFail("expected a fault")
        } catch {
            XCTAssertEqual(error as? ConditionsFault, .unavailable("HTTP 500"))
        }
    }

    func testAnUnavailableAnswerThroughTheSessionIsUnavailable() async throws {
        StubProtocol.reply = (200, json, try body(entries: [], unavailable: [place.id]))

        do {
            _ = try await plugin.conditions(for: place, using: session)
            XCTFail("expected a fault")
        } catch {
            XCTAssertEqual(
                error as? ConditionsFault, .unavailable("no recent reading for \(place.name)"))
        }
    }
}
