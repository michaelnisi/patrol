import Foundation
import XCTest

@testable import DomainTypes

final class WireFormatTests: XCTestCase {
    private let place = Place(pluginID: "test.source", key: "2242", name: "Cabo de Peñas")

    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    private var entry: SurfEntry {
        SurfEntry(
            date: date,
            place: place,
            status: .ok,
            wave: .init(
                max: nil, middle: 3.4, period: 13.28, direction: .init(cardinal: .northWest)),
            wind: nil,
            tide: nil,
            light: nil
        )
    }

    func testResponseSurvivesARoundTripWithTheSharedCoders() throws {
        let response = ConditionsResponse(
            entries: [entry],
            unavailable: [PlaceID(plugin: "test.source", key: "gone")]
        )

        let data = try WireFormat.makeEncoder().encode(response)
        let decoded = try WireFormat.makeDecoder().decode(ConditionsResponse.self, from: data)

        XCTAssertEqual(decoded, response)
    }

    func testDatesTravelAsISO8601() throws {
        let data = try WireFormat.makeEncoder().encode(entry)
        let json = String(decoding: data, as: UTF8.self)

        XCTAssertTrue(json.contains(#""date":"2023-11-14T22:13:20Z""#))
    }

    func testTheEncodedFormIsStableBecauseKeysAreSorted() throws {
        let response = ConditionsResponse(
            entries: [], unavailable: [PlaceID(plugin: "test.source", key: "gone")])

        let data = try WireFormat.makeEncoder().encode(response)

        XCTAssertEqual(
            String(decoding: data, as: UTF8.self),
            #"{"entries":[],"unavailable":[{"key":"gone","plugin":"test.source"}]}"#
        )
    }
}
