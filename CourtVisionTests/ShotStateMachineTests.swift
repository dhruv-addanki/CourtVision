import CoreGraphics
import XCTest
@testable import CourtVision

final class ShotStateMachineTests: XCTestCase {
    func testCleanMakeProducesSingleMakeAndCooldownDedupes() {
        let machine = ShotStateMachine()
        let calibration = CourtCalibration()
        var emittedEvent: ShotEvent?

        for index in cleanMakePath().indices {
            let decision = machine.process(
                track: track(points: Array(cleanMakePath().prefix(index + 1))),
                calibration: calibration,
                timestamp: Double(index) * 0.1
            )
            emittedEvent = decision.event ?? emittedEvent
        }

        XCTAssertEqual(emittedEvent?.result, .make)

        let cooldownDecision = machine.process(
            track: track(points: cleanMakePath()),
            calibration: calibration,
            timestamp: 0.85
        )
        XCTAssertNil(cooldownDecision.event)
        XCTAssertEqual(cooldownDecision.state, .cooldown)
    }

    func testCleanMissProducesMiss() {
        let machine = ShotStateMachine()
        let calibration = CourtCalibration()
        var emittedEvent: ShotEvent?
        let points = cleanMissPath()

        for index in points.indices {
            let decision = machine.process(
                track: track(points: Array(points.prefix(index + 1))),
                calibration: calibration,
                timestamp: Double(index) * 0.1
            )
            emittedEvent = decision.event ?? emittedEvent
        }

        XCTAssertEqual(emittedEvent?.result, .miss)
    }

    func testAirballTrajectoryAwayFromRimDoesNotCountAttempt() {
        let machine = ShotStateMachine()
        let calibration = CourtCalibration()
        var lastDecision: ShotDecision?
        let points = airballPath()

        for index in points.indices {
            lastDecision = machine.process(
                track: track(points: Array(points.prefix(index + 1))),
                calibration: calibration,
                timestamp: Double(index) * 0.1
            )
        }

        XCTAssertNil(lastDecision?.event)
    }

    func testShotZoneUsesCandidateOriginInsteadOfRimCrossing() {
        let machine = ShotStateMachine()
        let calibration = CourtCalibration()
        let points = midrangeMakePath()
        var emittedEvent: ShotEvent?

        for index in points.indices {
            let decision = machine.process(
                track: track(points: Array(points.prefix(index + 1))),
                calibration: calibration,
                timestamp: Double(index) * 0.1
            )
            emittedEvent = decision.event ?? emittedEvent
        }

        XCTAssertEqual(emittedEvent?.result, .make)
        XCTAssertEqual(emittedEvent?.shotZone, .midrange)
    }

    private func cleanMakePath() -> [CGPoint] {
        [
            CGPoint(x: 0.45, y: 0.72),
            CGPoint(x: 0.47, y: 0.58),
            CGPoint(x: 0.49, y: 0.42),
            CGPoint(x: 0.50, y: 0.25),
            CGPoint(x: 0.50, y: 0.28),
            CGPoint(x: 0.50, y: 0.31),
            CGPoint(x: 0.50, y: 0.36)
        ]
    }

    private func cleanMissPath() -> [CGPoint] {
        [
            CGPoint(x: 0.42, y: 0.72),
            CGPoint(x: 0.45, y: 0.58),
            CGPoint(x: 0.48, y: 0.42),
            CGPoint(x: 0.52, y: 0.26),
            CGPoint(x: 0.62, y: 0.31),
            CGPoint(x: 0.68, y: 0.42),
            CGPoint(x: 0.74, y: 0.56)
        ]
    }

    private func midrangeMakePath() -> [CGPoint] {
        [
            CGPoint(x: 0.43, y: 0.86),
            CGPoint(x: 0.46, y: 0.72),
            CGPoint(x: 0.49, y: 0.58),
            CGPoint(x: 0.50, y: 0.25),
            CGPoint(x: 0.50, y: 0.31),
            CGPoint(x: 0.50, y: 0.38)
        ]
    }

    private func airballPath() -> [CGPoint] {
        [
            CGPoint(x: 0.12, y: 0.72),
            CGPoint(x: 0.14, y: 0.58),
            CGPoint(x: 0.16, y: 0.44),
            CGPoint(x: 0.18, y: 0.32),
            CGPoint(x: 0.19, y: 0.42),
            CGPoint(x: 0.20, y: 0.58)
        ]
    }

    private func track(points: [CGPoint]) -> BallTrack {
        var track = BallTrack()
        for (index, point) in points.enumerated() {
            track.append(
                TrackedBallObservation(
                    center: point,
                    radius: 0.025,
                    timestamp: Double(index) * 0.1,
                    confidence: 0.85
                )
            )
        }
        return track
    }
}
