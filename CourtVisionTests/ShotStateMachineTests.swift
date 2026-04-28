import CoreGraphics
import XCTest
@testable import CourtVision

final class ShotStateMachineTests: XCTestCase {
    func testCleanMakeProducesSingleMakeAndCooldownDedupes() {
        let machine = ShotStateMachine()
        let calibration = CourtCalibration()
        var decision: ShotDecision?

        for (index, point) in cleanMakePath().enumerated() {
            decision = machine.process(
                track: track(points: Array(cleanMakePath().prefix(index + 1))),
                calibration: calibration,
                timestamp: Double(index) * 0.1
            )
        }

        XCTAssertEqual(decision?.event?.result, .make)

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
        var decision: ShotDecision?
        let points = cleanMissPath()

        for index in points.indices {
            decision = machine.process(
                track: track(points: Array(points.prefix(index + 1))),
                calibration: calibration,
                timestamp: Double(index) * 0.1
            )
        }

        XCTAssertEqual(decision?.event?.result, .miss)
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
            CGPoint(x: 0.59, y: 0.31),
            CGPoint(x: 0.68, y: 0.42),
            CGPoint(x: 0.74, y: 0.56)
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
