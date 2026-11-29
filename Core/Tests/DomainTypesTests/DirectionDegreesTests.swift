import XCTest

@testable import DomainTypes

final class DirectionDegreesTests: XCTestCase {
    private func cardinal(_ bearing: Double) -> Direction.Cardinal {
        Direction(degreesFromNorth: bearing).cardinal
    }

    func testCardinalsAreDeclaredInCompassOrderStartingAtNorth() {
        let bearings = Direction.Cardinal.allCases.indices.map { Double($0) * 22.5 }

        XCTAssertEqual(bearings.map(cardinal), Direction.Cardinal.allCases)
        XCTAssertEqual(cardinal(0), .north)
        XCTAssertEqual(cardinal(90), .east)
        XCTAssertEqual(cardinal(180), .south)
        XCTAssertEqual(cardinal(270), .west)
    }

    func testBearingFromTrueNorthRoundsToTheNearestPoint() {
        XCTAssertEqual(cardinal(311), .northWest)
        XCTAssertEqual(cardinal(303), .westNorthWest)
        XCTAssertEqual(cardinal(10), .north)
        XCTAssertEqual(cardinal(12), .northNorthEast)
    }

    func testHalfwayBetweenTwoPointsRoundsUp() {
        XCTAssertEqual(cardinal(11.25), .northNorthEast)
        XCTAssertEqual(cardinal(33.75), .northEast)
    }

    func testJustBeforeNorthRoundsBackToNorth() {
        XCTAssertEqual(cardinal(348.75), .north)
        XCTAssertEqual(cardinal(359.9), .north)
    }

    func testFullTurnIsNorth() {
        XCTAssertEqual(cardinal(360), .north)
    }

    func testBearingsOutsideTheCircleWrapAround() {
        XCTAssertEqual(cardinal(450), .east)
        XCTAssertEqual(cardinal(-90), .west)
        XCTAssertEqual(cardinal(-0.5), .north)
    }

    func testTheRotationFollowsTheCardinalNotTheBearing() {
        XCTAssertEqual(Direction(degreesFromNorth: 0).degrees, 180)
        XCTAssertEqual(Direction(degreesFromNorth: 180).degrees, 0)
    }
}
