import Foundation
import XCTest

@testable import DomainTypes

final class SurfEntryOptionalTests: XCTestCase {
    private let place = Place(pluginID: "test.stub", key: "2242", name: "Cabo de Peñas")

    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    private func makeEntry(
        wave: SurfEntry.Wave = .init(max: nil, middle: nil, period: nil, direction: nil),
        wind: SurfEntry.Wind? = nil
    ) -> SurfEntry {
        SurfEntry(
            date: date, place: place, status: .ok, wave: wave, wind: wind, tide: nil, light: nil)
    }

    func testEntryWithoutWindOrMeasurementsSurvivesACodableRoundTrip() throws {
        let entry = makeEntry()

        let decoded = try JSONDecoder().decode(SurfEntry.self, from: JSONEncoder().encode(entry))

        XCTAssertEqual(decoded, entry)
        XCTAssertNil(decoded.wind)
    }

    func testPartialWindSurvivesACodableRoundTrip() throws {
        let wind = SurfEntry.Wind(
            speed: .init(gust: nil, middle: nil, current: 6), direction: nil)
        let entry = makeEntry(wind: wind)

        let decoded = try JSONDecoder().decode(SurfEntry.self, from: JSONEncoder().encode(entry))

        XCTAssertEqual(decoded, entry)
    }

    func testEntryCachedBeforeMeasurementsWereOptionalStillDecodes() throws {
        let cached = Data(
            """
            {"date":721692800,"place":{"icon":"mappin.and.ellipse","key":"hanstholm","name":"Hanstholm","pluginID":"test.stub"},"status":{"ok":{}},"wave":{"direction":{"cardinal":{"west":{}},"degrees":90},"max":1.2,"middle":0.8,"period":8},"wind":{"direction":{"cardinal":{"west":{}},"degrees":90},"speed":{"current":10,"gust":12,"middle":9}}}
            """.utf8)

        let entry = try JSONDecoder().decode(SurfEntry.self, from: cached)

        XCTAssertEqual(entry.wave.max, 1.2)
        XCTAssertEqual(entry.wave.direction?.cardinal, .west)
        XCTAssertEqual(entry.wind?.speed.current, 10)
        XCTAssertEqual(entry.wind?.speed.gust, 12)
    }

    func testMissingMeasurementDiffersFromPresentOne() {
        let present = makeEntry(wave: .init(max: 1.2, middle: nil, period: nil, direction: nil))
        let absent = makeEntry()

        XCTAssertNotEqual(present, absent)
        XCTAssertEqual(Set([present, absent]).count, 2)
    }

    func testMissingWindDiffersFromPresentWind() {
        let wind = SurfEntry.Wind(
            speed: .init(gust: nil, middle: nil, current: nil), direction: nil)

        XCTAssertNotEqual(makeEntry(), makeEntry(wind: wind))
    }

    #if canImport(Darwin)
    func testMissingMeasurementsReadAsADash() {
        let height: Double? = nil
        let direction: Direction? = nil

        XCTAssertEqual(height.feet(), "–")
        XCTAssertEqual(height.seconds(), "–")
        XCTAssertEqual(height.knots(), "–")
        XCTAssertEqual(direction.formatted(), "–")
    }

    func testPresentOptionalMeasurementsFormatLikeNonOptionalOnes() {
        let height: Double? = 0.9
        let direction: Direction? = Direction(cardinal: .northWest)

        XCTAssertEqual(height.feet(), (0.9).feet())
        XCTAssertEqual(height.seconds(), (0.9).seconds())
        XCTAssertEqual(direction.formatted(), "NW")
    }

    func testWaveSpeechSkipsWhatIsMissingInsteadOfReadingADash() {
        let wave = SurfEntry.Wave(
            max: nil, middle: 0.9, period: nil, direction: .init(cardinal: .northWest))

        XCTAssertEqual(wave.spoken, "waves are 3 feet from northwest")
    }

    func testWaveSpeechSaysSoWhenNothingWasReported() {
        let wave = SurfEntry.Wave(max: nil, middle: nil, period: nil, direction: nil)

        XCTAssertEqual(wave.spoken, "wave conditions are unavailable")
    }

    func testWindSpeechSkipsWhatIsMissingInsteadOfReadingADash() {
        let wind = SurfEntry.Wind(
            speed: .init(gust: nil, middle: nil, current: nil),
            direction: .init(cardinal: .southWest)
        )

        XCTAssertEqual(wind.spoken, "wind is from southwest")
    }

    func testWindSpeechSaysSoWhenNothingWasReported() {
        let wind = SurfEntry.Wind(
            speed: .init(gust: nil, middle: nil, current: nil), direction: nil)

        XCTAssertEqual(wind.spoken, "wind conditions are unavailable")
    }

    func testSpokenSummaryLeavesOutWindWhenTheSourceHasNone() {
        let wave = SurfEntry.Wave(
            max: 1.2, middle: 0.9, period: 8, direction: .init(cardinal: .northWest))

        XCTAssertEqual(
            makeEntry(wave: wave).spokenSummary,
            "At Cabo de Peñas, waves are 3 feet at 8 seconds from northwest."
        )
    }
    #endif
}
