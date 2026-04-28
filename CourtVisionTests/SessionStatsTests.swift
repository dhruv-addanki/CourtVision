import XCTest
@testable import CourtVision

final class SessionStatsTests: XCTestCase {
    func testStatsAggregateExpandedShotEvents() {
        var stats = SessionStats()

        stats.record(event: ShotEvent(result: .make, distanceClass: .threePoint, source: .computerVision, confidence: 0.8))
        stats.record(event: ShotEvent(result: .miss, distanceClass: .freeThrow, source: .manual, confidence: 1))

        XCTAssertEqual(stats.totalAttempts, 2)
        XCTAssertEqual(stats.totalMakes, 1)
        XCTAssertEqual(stats.threePointAttempts, 1)
        XCTAssertEqual(stats.threePointMakes, 1)
        XCTAssertEqual(stats.freeThrowAttempts, 1)
        XCTAssertEqual(stats.freeThrowMakes, 0)
        XCTAssertEqual(stats.fieldGoalPercentage, 0.5, accuracy: 0.001)
    }
}
