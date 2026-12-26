#if canImport(Darwin)
import DomainTypes
import XCTest

final class PlaceMatchingTests: XCTestCase {
    private func makePlace(name: String) -> Place {
        Place(pluginID: "test.stub", key: "key", name: name)
    }

    func testMatchesPartOfTheNameIgnoringCaseAndAccents() {
        XCTAssertTrue(makePlace(name: "Golfo de Cádiz Buoy").matches("cadiz"))
    }

    func testMatchesNordicLettersTypedInEnglish() {
        XCTAssertTrue(makePlace(name: "Klitmøller").matches("Klitmoller"))
        XCTAssertTrue(makePlace(name: "Vorupør").matches("Vorupor"))
    }

    func testMatchesWordsThatAreNotNextToEachOther() {
        XCTAssertTrue(makePlace(name: "Santander- IEO Buoy").matches("Santander buoy"))
    }

    func testDoesNotMatchWhenOneWordIsMissing() {
        XCTAssertFalse(makePlace(name: "Valencia Buoy").matches("Valencia harbour"))
    }

    func testAnEmptyQueryMatchesNothing() {
        XCTAssertFalse(makePlace(name: "Hanstholm").matches(" "))
    }
}
#endif
