import Cache
import ConditionsPlugin
import DomainTypes
import Foundation
import XCTest

@testable import Conditions

final class PlaceRegistryTests: XCTestCase {
    private var suiteName: String!
    private var userDefaults: UserDefaults!

    override func setUp() {
        super.setUp()

        suiteName = "ink.codes.Patrol.PlaceRegistryTests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        userDefaults.removePersistentDomain(forName: suiteName)
        userDefaults = nil
        suiteName = nil

        super.tearDown()
    }

    private func makeRegistry(plugin: StubPlugin) -> (PlaceRegistry, Cache) {
        makeRegistry(plugins: [plugin])
    }

    private func makeRegistry(plugins: [StubPlugin]) -> (PlaceRegistry, Cache) {
        let cache = Cache(userDefaults: userDefaults)
        let registry = PlaceRegistry(plugins: plugins, cache: cache)

        return (registry, cache)
    }

    func testFallsBackToTheFirstInstalledPlaceWhenNothingSelected() async throws {
        let plugin = makePlugin()
        let (registry, _) = makeRegistry(plugin: plugin)

        let place = try await registry.selectedPlace()

        XCTAssertEqual(place, makePlace())
    }

    func testFallingBackToTheFirstInstalledPlacePersistsIt() async throws {
        let plugin = makePlugin()
        let (registry, cache) = makeRegistry(plugin: plugin)

        _ = try await registry.selectedPlace()

        let selected = await cache.selectedPlaceID()

        XCTAssertEqual(selected, makePlace().id)
    }

    func testUsesTheSelectedPlace() async throws {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let plugin = makePlugin(places: [makePlace(), second])
        let (registry, cache) = makeRegistry(plugin: plugin)

        await cache.setSelectedPlace(second)

        let place = try await registry.selectedPlace()

        XCTAssertEqual(place, second)
    }

    func testAvailablePlacesReturnsAllConfiguredPluginsPlaces() async throws {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let plugin = makePlugin(places: [makePlace(), second])
        let (registry, _) = makeRegistry(plugin: plugin)

        let places = registry.availablePlaces()

        XCTAssertEqual(places, [makePlace(), second])
    }

    func testRegionForPlaceComesFromThePluginThatOwnsIt() {
        let first = makePlugin(
            id: "test.first",
            places: [Place(pluginID: "test.first", key: "testville", name: "Testville")],
            region: GeoRegion(latitude: 1, longitude: 1, radius: 1)
        )
        let second = makePlugin(
            id: "test.second",
            places: [Place(pluginID: "test.second", key: "elsewhere", name: "Elsewhere")],
            region: GeoRegion(latitude: 2, longitude: 2, radius: 2)
        )
        let (registry, _) = makeRegistry(plugins: [first, second])

        let region = registry.region(for: second.places[0])

        XCTAssertEqual(region, second.region)
    }

    func testRegionForPlaceIsNilWhenItsPluginHasNone() {
        let plugin = makePlugin(region: nil)
        let (registry, _) = makeRegistry(plugin: plugin)

        let region = registry.region(for: plugin.places[0])

        XCTAssertNil(region)
    }

    func testRegionForPlaceIsNilWhenItsPluginIsGone() {
        let (registry, _) = makeRegistry(plugin: makePlugin())
        let orphan = Place(pluginID: "test.removed", key: "x", name: "X")

        let region = registry.region(for: orphan)

        XCTAssertNil(region)
    }

    func testIncludedPlacesDefaultsToAllWhenNothingStored() async throws {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let plugin = makePlugin(places: [makePlace(), second])
        let (registry, _) = makeRegistry(plugin: plugin)

        let places = await registry.includedPlaces()

        XCTAssertEqual(places, [makePlace(), second])
    }

    func testIncludedPlacesReturnsStoredSubsetInStoredOrder() async {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let third = makePlace(key: "thirdville", name: "Thirdville")
        let plugin = makePlugin(places: [makePlace(), second, third])
        let (registry, _) = makeRegistry(plugin: plugin)

        await registry.setIncludedPlaceIDs([third.id, makePlace().id])

        let places = await registry.includedPlaces()

        XCTAssertEqual(places, [third, makePlace()])
    }

    func testIncludedPlacesDropsIDsForPlacesThatNoLongerExist() async {
        let plugin = makePlugin()
        let (registry, _) = makeRegistry(plugin: plugin)

        await registry.setIncludedPlaceIDs([
            makePlace().id, PlaceID(plugin: "gone.plugin", key: "nowhere"),
        ])

        let places = await registry.includedPlaces()

        XCTAssertEqual(places, [makePlace()])
    }

    func testSetIncludedPlaceIDsPersistsThroughCache() async {
        let plugin = makePlugin()
        let (registry, cache) = makeRegistry(plugin: plugin)

        await registry.setIncludedPlaceIDs([makePlace().id])

        let stored = await cache.includedPlaceIDs()

        XCTAssertEqual(stored, [makePlace().id])
    }

    func testSelectPlacePersistsIt() async {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let plugin = makePlugin(places: [makePlace(), second])
        let (registry, cache) = makeRegistry(plugin: plugin)

        await registry.selectPlace(second)

        let selected = await cache.selectedPlaceID()

        XCTAssertEqual(selected, second.id)
    }

    func testSelectPlaceThenSelectedPlaceReturnsIt() async throws {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let plugin = makePlugin(places: [makePlace(), second])
        let (registry, _) = makeRegistry(plugin: plugin)

        await registry.selectPlace(second)

        let place = try await registry.selectedPlace()

        XCTAssertEqual(place, second)
    }

    func testSelectPlaceReturnsTrueWhenSelectionChanges() async {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let plugin = makePlugin(places: [makePlace(), second])
        let (registry, _) = makeRegistry(plugin: plugin)

        let selectionChanged = await registry.selectPlace(second)

        XCTAssertTrue(selectionChanged)
    }

    func testSelectPlaceReturnsFalseWhenReselectingTheSamePlace() async {
        let plugin = makePlugin()
        let (registry, cache) = makeRegistry(plugin: plugin)

        await cache.setSelectedPlace(makePlace())

        let selectionChanged = await registry.selectPlace(makePlace())

        XCTAssertFalse(selectionChanged)
    }

    func testSetIncludedPlaceIDsReselectsWhenSelectedPlaceIsDropped() async {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let third = makePlace(key: "thirdville", name: "Thirdville")
        let plugin = makePlugin(places: [makePlace(), second, third])
        let (registry, cache) = makeRegistry(plugin: plugin)

        await cache.setSelectedPlace(second)

        let selectionChanged = await registry.setIncludedPlaceIDs([third.id, makePlace().id])

        XCTAssertTrue(selectionChanged)

        let selected = await cache.selectedPlaceID()
        XCTAssertEqual(selected, third.id)
    }

    func testSetIncludedPlaceIDsLeavesSelectionWhenStillIncluded() async {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let plugin = makePlugin(places: [makePlace(), second])
        let (registry, cache) = makeRegistry(plugin: plugin)

        await cache.setSelectedPlace(second)

        let selectionChanged = await registry.setIncludedPlaceIDs([second.id, makePlace().id])

        XCTAssertFalse(selectionChanged)

        let selected = await cache.selectedPlaceID()
        XCTAssertEqual(selected, second.id)
    }

    func testSetIncludedPlaceIDsReturnsFalseWhenNothingWasSelected() async {
        let second = makePlace(key: "elsewhere", name: "Elsewhere")
        let plugin = makePlugin(places: [makePlace(), second])
        let (registry, cache) = makeRegistry(plugin: plugin)

        let selectionChanged = await registry.setIncludedPlaceIDs([second.id])

        XCTAssertFalse(selectionChanged)

        let selected = await cache.selectedPlaceID()
        XCTAssertNil(selected)
    }

    func testSelectedPlaceFallsBackToTheFirstPlaceWithoutOverwritingTheStoredChoice() async throws {
        let plugin = makePlugin()
        let (registry, cache) = makeRegistry(plugin: plugin)
        let retired = Place(pluginID: "test.removed", key: "x", name: "X")

        await cache.setSelectedPlace(retired)

        let place = try await registry.selectedPlace()
        let selected = await cache.selectedPlaceID()

        XCTAssertEqual(place, makePlace())
        XCTAssertEqual(selected, retired.id)
    }

    func testSelectedPlaceReturnsTheStoredChoiceWhenItsPlaceComesBack() async throws {
        let returning = Place(pluginID: "test.returning", key: "x", name: "X")
        let current = PluginBox(makePlugin())
        let registry = PlaceRegistry(
            plugins: { [current.value] }, cache: Cache(userDefaults: userDefaults))

        await registry.selectPlace(returning)

        let whileRetired = try await registry.selectedPlace()

        current.value = makePlugin(id: "test.returning", places: [returning])

        let afterReturning = try await registry.selectedPlace()

        XCTAssertEqual(whileRetired, makePlace())
        XCTAssertEqual(afterReturning, returning)
    }

    func testSelectedPlaceThrowsWhenThereAreNoPlaces() async {
        let (registry, _) = makeRegistry(plugins: [])

        do {
            _ = try await registry.selectedPlace()
            XCTFail("expected no place selected")
        } catch {
            XCTAssertEqual(error as? ConditionsFault, .noPlaceSelected)
        }
    }

    func testAvailablePlacesFollowThePluginsAsTheyChange() {
        let second = makePlugin(
            id: "test.second",
            places: [Place(pluginID: "test.second", key: "elsewhere", name: "Elsewhere")]
        )
        let current = PluginBox(makePlugin())
        let registry = PlaceRegistry(
            plugins: { [current.value] }, cache: Cache(userDefaults: userDefaults))

        current.value = second

        XCTAssertEqual(registry.availablePlaces(), second.places)
    }
}

private final class PluginBox: @unchecked Sendable {
    private let lock = NSLock()
    private var plugin: StubPlugin

    init(_ plugin: StubPlugin) {
        self.plugin = plugin
    }

    var value: StubPlugin {
        get {
            lock.lock()

            defer {
                lock.unlock()
            }

            return plugin
        }
        set {
            lock.lock()
            plugin = newValue
            lock.unlock()
        }
    }
}
