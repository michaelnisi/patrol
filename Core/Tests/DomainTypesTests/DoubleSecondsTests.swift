import Foundation
import XCTest

@testable import DomainTypes

#if canImport(Darwin)
final class DoubleSecondsTests: XCTestCase {
    func testPeriodShowsAsTheClosestWholeNumberOfSeconds() {
        XCTAssertEqual((5.04).seconds(), (5.0).seconds())
        XCTAssertEqual((13.3).seconds(width: .wide), (13.0).seconds(width: .wide))
    }

    func testPeriodHalfwayBetweenTwoSecondsRoundsUp() {
        XCTAssertEqual((5.5).seconds(), (6.0).seconds())
    }

    func testPeriodJustBelowHalfRoundsDown() {
        XCTAssertEqual((5.49).seconds(), (5.0).seconds())
    }

    func testPresentOptionalPeriodShowsAsTheClosestWholeNumberOfSeconds() {
        let period: Double? = 5.04

        XCTAssertEqual(period.seconds(), (5.0).seconds())
    }
}
#endif
