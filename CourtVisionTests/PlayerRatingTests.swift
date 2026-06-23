import XCTest
@testable import CourtVision

final class PlayerRatingTests: XCTestCase {
    func testEmptyHistoryStartsAtSixty() {
        let rating = TrackedPlayerRatingCalculator.calculate(from: [])

        XCTAssertEqual(rating.overall, 60)
        XCTAssertEqual(rating.totalAttempts, 0)
        XCTAssertEqual(rating.sessionsUsed, 0)
        XCTAssertTrue(rating.skillRatings.allSatisfy { $0.rating == 60 })
    }

    func testMoreEvidenceRaisesTheValueOfSamePerfectPerformance() {
        let smallSample = TrackedPlayerRatingCalculator.calculate(
            from: [session(zone: .three, makes: 1, attempts: 1)]
        )
        let fullSample = TrackedPlayerRatingCalculator.calculate(
            from: [session(zone: .three, makes: 75, attempts: 75)]
        )

        XCTAssertGreaterThan(fullSample.overall, smallSample.overall)
        XCTAssertEqual(fullSample.totalAttempts, 75)
        XCTAssertLessThanOrEqual(fullSample.overall, 99)
    }

    func testEventsPopulateTheirMatchingShootingAttributes() throws {
        let sessions = [
            session(zone: .paint, makes: 6, attempts: 10),
            session(zone: .midrange, makes: 4, attempts: 10),
            session(zone: .three, makes: 3, attempts: 10),
            session(zone: .freeThrow, makes: 8, attempts: 10)
        ]

        let rating = TrackedPlayerRatingCalculator.calculate(from: sessions)

        XCTAssertEqual(rating.totalAttempts, 40)
        XCTAssertEqual(rating.totalMakes, 21)
        for skill in TrackedShootingSkill.allCases {
            let result = try XCTUnwrap(rating.skillRatings.first { $0.skill == skill })
            XCTAssertEqual(result.attempts, 10)
        }
    }

    func testMockAndReplayEventsNeverAffectTrackedRating() {
        let events = [
            ShotEvent(result: .make, source: .mock, shotZone: .three),
            ShotEvent(result: .make, source: .replay, shotZone: .three)
        ]
        let record = SessionRecord(stats: stats(for: events), events: events)

        let rating = TrackedPlayerRatingCalculator.calculate(from: [record])

        XCTAssertEqual(rating.totalAttempts, 0)
        XCTAssertEqual(rating.overall, 60)
    }

    func testManualBuildUsesAllAttributesAndClampsValues() throws {
        var build = ManualPlayerBuild()

        XCTAssertEqual(build.overall, 60)
        XCTAssertEqual(ManualPlayerAttribute.allCases.count, 22)

        build[.threePointShot] = 120
        build[.closeShot] = 0

        XCTAssertEqual(build[.threePointShot], 99)
        XCTAssertEqual(build[.closeShot], 25)
        XCTAssertTrue((60...99).contains(build.overall))

        let data = try JSONEncoder().encode(build)
        let decoded = try JSONDecoder().decode(ManualPlayerBuild.self, from: data)
        XCTAssertEqual(decoded, build)
    }

    func testDrillTagPreservesEvidenceAndAssignsRatingZone() {
        let traceID = UUID()
        let event = ShotEvent(
            result: .make,
            source: .computerVision,
            confidence: 0.82,
            frameTimestamp: 12.5,
            evidenceTraceID: traceID
        )

        let tagged = event.tagged(as: .three)

        XCTAssertEqual(tagged.id, event.id)
        XCTAssertEqual(tagged.result, .make)
        XCTAssertEqual(tagged.distanceClass, .threePoint)
        XCTAssertEqual(tagged.shotZone, .three)
        XCTAssertEqual(tagged.evidenceTraceID, traceID)
        XCTAssertEqual(tagged.confidence, 0.82)
    }

    private func session(zone: ShotZone, makes: Int, attempts: Int) -> SessionRecord {
        let events = (0..<attempts).map { index in
            ShotEvent(
                result: index < makes ? .make : .miss,
                distanceClass: distanceClass(for: zone),
                source: .computerVision,
                confidence: 0.9,
                shotZone: zone
            )
        }
        return SessionRecord(stats: stats(for: events), events: events)
    }

    private func stats(for events: [ShotEvent]) -> SessionStats {
        var stats = SessionStats()
        events.forEach { stats.record(event: $0) }
        return stats
    }

    private func distanceClass(for zone: ShotZone) -> DistanceClass {
        switch zone {
        case .freeThrow: return .freeThrow
        case .three: return .threePoint
        case .paint, .midrange: return .twoPoint
        case .unknown: return .unknown
        }
    }
}
