import ConditionsPlugin
import DomainTypes
import XCTest

@testable import PatrolServer

final class BundledPlacesTests: XCTestCase {
    private let places = PatrolServer.bundledPlaces

    func testTheBundledListIsNotEmpty() {
        XCTAssertFalse(places.isEmpty)
    }

    func testEveryPlaceHasAUniqueID() {
        XCTAssertEqual(Set(places.map(\.id)).count, places.count)
    }

    func testEveryPlaceBelongsToASourceOfTheServer() {
        for place in places {
            XCTAssertTrue(
                place.pluginID.rawValue.hasPrefix("ink.codes.Patrol.source."), "\(place.id)")
            XCTAssertFalse(place.key.isEmpty)
            XCTAssertFalse(place.name.isEmpty)
        }
    }

    func testPluginsPartitionTheListByTheirSource() {
        let plugins = PatrolServer.plugins()

        XCTAssertEqual(plugins.flatMap(\.places), places)
        XCTAssertEqual(Set(plugins.map(\.id)).count, plugins.count)

        for plugin in plugins {
            XCTAssertFalse(plugin.places.isEmpty)
            XCTAssertTrue(plugin.places.allSatisfy { $0.pluginID == plugin.id })
        }
    }

    func testEveryPlaceIsOwnedByExactlyOnePlugin() {
        let plugins = PatrolServer.plugins()

        for place in places {
            XCTAssertEqual(plugins.filter { $0.owns(place) }.count, 1, "\(place.id)")
        }
    }

    func testPluginsKeepTheOrderOfTheList() {
        let first = places.first?.pluginID

        XCTAssertEqual(PatrolServer.plugins().first?.id, first)
    }

    func testEveryPlaceHasACoordinateToShowOnAMap() {
        for place in places {
            XCTAssertNotNil(place.coordinate, "\(place.id)")
        }
    }

    func testTheServerPluginHasNoRegion() {
        XCTAssertTrue(PatrolServer.plugins().allSatisfy { $0.region == nil })
    }
}
