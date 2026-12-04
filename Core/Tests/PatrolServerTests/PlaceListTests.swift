import ConditionsPlugin
import DomainTypes
import Foundation
import XCTest

@testable import PatrolServer

final class PlaceListTests: XCTestCase {
    private var suiteName: String!
    private var userDefaults: UserDefaults!
    private var store: PlaceListStore!

    override func setUp() {
        super.setUp()

        suiteName = "ink.codes.Patrol.PlaceListTests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
        store = PlaceListStore(userDefaults: userDefaults)
    }

    override func tearDown() {
        userDefaults.removePersistentDomain(forName: suiteName)
        store = nil
        userDefaults = nil
        suiteName = nil

        super.tearDown()
    }

    private let fetched = PlaceList([
        Place(pluginID: "ink.codes.Patrol.source.portus", key: "9999", name: "New Buoy")
    ])!

    private func makeRefresher(
        now: Date = Date(timeIntervalSinceReferenceDate: 1_000_000),
        fetch: @escaping @Sendable () async throws -> PlaceList
    ) -> PlaceListRefresher {
        PlaceListRefresher(store: store, fetch: fetch, now: { now })
    }

    func testTheBundledListIsAValidPlaceList() {
        XCTAssertEqual(PlaceList.bundled.places, PatrolServer.bundledPlaces)
    }

    func testAnEmptyListIsRejectedSoTheAppAlwaysHasAPlace() {
        XCTAssertNil(PlaceList([]))
    }

    func testAListWithDuplicateIDsIsRejected() {
        let place = Place(pluginID: "ink.codes.Patrol.source.portus", key: "1", name: "One")

        XCTAssertNil(PlaceList([place, place]))
    }

    func testAListWithAPlaceFromAnUnknownSourceIsRejected() {
        XCTAssertNil(PlaceList([Place(pluginID: "elsewhere", key: "1", name: "One")]))
    }

    func testDecodesThePlacesTheServerLists() throws {
        let data = try WireFormat.makeEncoder().encode(fetched.places)

        let list = try PatrolServer.decodePlaceList(data, mimeType: "application/json")

        XCTAssertEqual(list, fetched)
    }

    func testDecodingAnInvalidListFails() throws {
        let data = try WireFormat.makeEncoder().encode([Place]())

        XCTAssertThrowsError(try PatrolServer.decodePlaceList(data, mimeType: "application/json")) {
            XCTAssertEqual($0 as? ConditionsFault, .decoding)
        }
    }

    func testDecodingAnotherMediaTypeFails() {
        XCTAssertThrowsError(try PatrolServer.decodePlaceList(Data(), mimeType: "text/html")) {
            XCTAssertEqual($0 as? ConditionsFault, .unexpectedMediaType("text/html"))
        }
    }

    func testStartsFromTheBundledListWhenNothingWasFetched() {
        XCTAssertEqual(store.current(), .bundled)
        XCTAssertEqual(store.plugins().flatMap(\.places), PatrolServer.bundledPlaces)
    }

    func testStartsFromTheBundledListWhenTheStoredListIsCorrupt() {
        userDefaults.set(Data("nonsense".utf8), forKey: PlaceListStore.placesKey)

        XCTAssertEqual(store.current(), .bundled)
    }

    func testARefreshStoresAndReturnsAChangedList() async {
        let list = fetched

        let changed = await makeRefresher { list }.refreshIfDue()

        XCTAssertEqual(changed, fetched)
        XCTAssertEqual(store.current(), fetched)
    }

    func testPluginsFollowTheStoredListWithoutARestart() async {
        let list = fetched

        _ = store.plugins()

        _ = await makeRefresher { list }.refreshIfDue()

        XCTAssertEqual(store.plugins().flatMap(\.places), fetched.places)
    }

    func testAnUnchangedListIsNotReportedAsAChange() async {
        let changed = await makeRefresher { .bundled }.refreshIfDue()

        XCTAssertNil(changed)
        XCTAssertNotNil(store.lastFetched())
    }

    func testAFailedFetchKeepsTheCurrentList() async {
        let changed = await makeRefresher { throw ConditionsFault.unavailable("HTTP 500") }
            .refreshIfDue()

        XCTAssertNil(changed)
        XCTAssertEqual(store.current(), .bundled)
        XCTAssertNil(store.lastFetched())
    }

    func testDoesNotFetchAgainWithinTheInterval() async {
        let start = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let list = fetched
        let fetches = FetchCounter()

        _ = await makeRefresher(now: start) { list }.refreshIfDue()

        let later = start.addingTimeInterval(PlaceListRefresher.interval - 1)

        _ = await makeRefresher(now: later) {
            fetches.increment()
            return list
        }.refreshIfDue()

        XCTAssertEqual(fetches.count, 0)
    }

    func testFetchesAgainOnceTheIntervalHasPassed() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000_000)

        store.save(fetched, fetched: start)

        let refresher = makeRefresher { .bundled }

        XCTAssertTrue(refresher.isDue(at: start.addingTimeInterval(PlaceListRefresher.interval)))
    }

    func testFetchesAgainWhenTheClockWentBackwards() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000_000)

        store.save(fetched, fetched: start)

        let refresher = makeRefresher { .bundled }

        XCTAssertTrue(refresher.isDue(at: start.addingTimeInterval(-60)))
    }
}

private final class FetchCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func increment() {
        lock.lock()
        value += 1
        lock.unlock()
    }

    var count: Int {
        lock.lock()

        defer {
            lock.unlock()
        }

        return value
    }
}
