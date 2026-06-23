import CoreGraphics
import Foundation

final class ShotStateMachine {
    private(set) var state: ShotTrackingState = .idle

    private var candidate: ShotCandidate?
    private var cooldownUntil: TimeInterval = 0

    private let minObservationsToStart = 3
    private let upwardVelocityThreshold: CGFloat = -0.12
    private let descentVelocityThreshold: CGFloat = 0.08
    private let candidateTimeout: TimeInterval = 2.8
    private let cooldownDuration: TimeInterval = 1.15

    func reset() {
        state = .idle
        candidate = nil
        cooldownUntil = 0
    }

    func process(track: BallTrack?, calibration: CourtCalibration, timestamp: TimeInterval) -> ShotDecision {
        if timestamp < cooldownUntil {
            state = .cooldown
            return ShotDecision(event: nil, state: state, reason: "Cooling down after shot event.", confidence: 1, frameTimestamp: timestamp)
        }

        guard let track, let latest = track.latest else {
            return handleMissingTrack(calibration: calibration, timestamp: timestamp)
        }

        updateCandidate(with: track, latest: latest, calibration: calibration, timestamp: timestamp)

        guard var candidate else {
            state = track.observations.isEmpty ? .idle : .ballTracked
            return ShotDecision(event: nil, state: state, reason: "Ball tracked; no shot candidate yet.", confidence: latest.confidence, frameTimestamp: timestamp)
        }

        let rim = calibration.rim
        let rimDistance = distance(latest.center, rim.center)
        let approachThreshold = max(rim.radius * 3.0, 0.16)
        if rimDistance < candidate.closestRimDistance {
            candidate.closestRimDistance = rimDistance
        }
        if rimDistance <= approachThreshold {
            candidate.hasApproachedRim = true
            state = .rimApproach
        }
        candidate.peakY = min(candidate.peakY, latest.center.y)
        candidate.observations.append(latest)
        self.candidate = candidate

        if let make = makeDecisionIfCrossedRim(candidate: candidate, calibration: calibration, timestamp: timestamp) {
            finishShot(at: timestamp)
            return make
        }

        if let miss = missDecisionIfPastWindow(candidate: candidate, track: track, calibration: calibration, timestamp: timestamp) {
            finishShot(at: timestamp)
            return miss
        }

        if timestamp - candidate.startedAt > candidateTimeout {
            self.candidate = nil
            state = .idle
            return ShotDecision(event: nil, state: state, reason: "Shot candidate expired without rim approach.", confidence: 0.3, frameTimestamp: timestamp)
        }

        state = candidate.hasApproachedRim ? .decisionWindow : .shotCandidate
        return ShotDecision(event: nil, state: state, reason: "Evaluating candidate trajectory.", confidence: latest.confidence, frameTimestamp: timestamp)
    }

    private func updateCandidate(
        with track: BallTrack,
        latest: TrackedBallObservation,
        calibration: CourtCalibration,
        timestamp: TimeInterval
    ) {
        guard candidate == nil else { return }
        guard track.observations.count >= minObservationsToStart else { return }

        let rim = calibration.rim
        let velocity = track.longerTermVelocity
        let horizontalDistance = abs(latest.center.x - rim.center.x)
        let belowOrNearRim = latest.center.y > rim.center.y - rim.radius * 2.0
        let withinRimLane = horizontalDistance <= max(0.34, rim.radius * 4.0)
        let isMovingUp = velocity.dy <= upwardVelocityThreshold

        if isMovingUp && belowOrNearRim && withinRimLane {
            candidate = ShotCandidate(startedAt: timestamp, firstObservation: latest)
            state = .shotCandidate
        }
    }

    private func makeDecisionIfCrossedRim(
        candidate: ShotCandidate,
        calibration: CourtCalibration,
        timestamp: TimeInterval
    ) -> ShotDecision? {
        guard candidate.hasApproachedRim,
              let previous = candidate.observations.dropLast().last,
              let latest = candidate.observations.last else {
            return nil
        }

        let rim = calibration.rim
        let crossedDownward = previous.center.y < rim.center.y && latest.center.y >= rim.center.y
        let insideCylinder = abs(latest.center.x - rim.center.x) <= rim.radius * 1.25
        guard crossedDownward && insideCylinder else { return nil }

        let confidence = confidenceForShot(candidate: candidate, latestConfidence: latest.confidence, rimDistance: distance(latest.center, rim.center))
        let shotOrigin = candidate.observations.first?.center ?? latest.center
        let event = ShotEvent(
            result: .make,
            distanceClass: distanceClass(for: shotOrigin, calibration: calibration),
            source: .computerVision,
            confidence: confidence,
            frameTimestamp: timestamp,
            shotZone: shotZone(for: shotOrigin, calibration: calibration),
            evidenceTraceID: candidate.id,
            lowConfidenceReason: confidence < 0.55 ? "Make crossed rim with limited visual confidence." : nil
        )
        return ShotDecision(event: event, state: .decisionWindow, reason: "Ball crossed downward through calibrated rim cylinder.", confidence: confidence, frameTimestamp: timestamp)
    }

    private func missDecisionIfPastWindow(
        candidate: ShotCandidate,
        track: BallTrack,
        calibration: CourtCalibration,
        timestamp: TimeInterval
    ) -> ShotDecision? {
        guard candidate.hasApproachedRim, let latest = track.latest else { return nil }

        let rim = calibration.rim
        let velocity = track.recentVelocity
        let hasDescended = velocity.dy >= descentVelocityThreshold
        let belowRimWindow = latest.center.y > rim.center.y + rim.radius * 2.5
        let exitedHorizontally = abs(latest.center.x - rim.center.x) > max(rim.radius * 3.0, 0.18)
        let timedOutNearRim = timestamp - candidate.startedAt > 1.8

        guard hasDescended && (belowRimWindow || exitedHorizontally || timedOutNearRim) else { return nil }

        let confidence = confidenceForShot(candidate: candidate, latestConfidence: latest.confidence, rimDistance: candidate.closestRimDistance)
        let shotOrigin = candidate.observations.first?.center ?? latest.center
        let event = ShotEvent(
            result: .miss,
            distanceClass: distanceClass(for: shotOrigin, calibration: calibration),
            source: .computerVision,
            confidence: confidence,
            frameTimestamp: timestamp,
            shotZone: shotZone(for: shotOrigin, calibration: calibration),
            evidenceTraceID: candidate.id,
            lowConfidenceReason: confidence < 0.55 ? "Miss inferred from rim approach and exit path." : nil
        )
        return ShotDecision(event: event, state: .decisionWindow, reason: "Candidate approached rim and exited without make crossing.", confidence: confidence, frameTimestamp: timestamp)
    }

    private func handleMissingTrack(calibration: CourtCalibration, timestamp: TimeInterval) -> ShotDecision {
        guard let candidate else {
            state = .idle
            return ShotDecision(event: nil, state: state, reason: "No ball track.", confidence: 0, frameTimestamp: timestamp)
        }

        if candidate.hasApproachedRim && timestamp - candidate.startedAt > 1.5 {
            let confidence = max(0.35, 1.0 - Double(candidate.closestRimDistance))
            let event = ShotEvent(
                result: .miss,
                distanceClass: .unknown,
                source: .computerVision,
                confidence: confidence,
                frameTimestamp: timestamp,
                evidenceTraceID: candidate.id,
                lowConfidenceReason: "Ball disappeared after rim approach."
            )
            finishShot(at: timestamp)
            return ShotDecision(event: event, state: .decisionWindow, reason: "Track disappeared after rim approach.", confidence: confidence, frameTimestamp: timestamp)
        }

        if timestamp - candidate.startedAt > candidateTimeout {
            self.candidate = nil
        }
        state = .idle
        return ShotDecision(event: nil, state: state, reason: "Waiting for ball track to recover.", confidence: 0.2, frameTimestamp: timestamp)
    }

    private func finishShot(at timestamp: TimeInterval) {
        candidate = nil
        cooldownUntil = timestamp + cooldownDuration
        state = .cooldown
    }

    private func confidenceForShot(
        candidate: ShotCandidate,
        latestConfidence: Double,
        rimDistance: CGFloat
    ) -> Double {
        let pathScore = min(Double(candidate.observations.count) / 10.0, 1)
        let rimScore = max(0, 1 - Double(rimDistance / 0.24))
        return min(max((latestConfidence * 0.45) + (pathScore * 0.3) + (rimScore * 0.25), 0), 1)
    }

    private func distanceClass(for point: CGPoint, calibration: CourtCalibration) -> DistanceClass {
        if let freeThrowLine = calibration.freeThrowLine, distanceToLine(point, freeThrowLine) < 0.07 {
            return .freeThrow
        }

        if let threePointLine = calibration.threePointLine, point.y > max(threePointLine.start.y, threePointLine.end.y) {
            return .threePoint
        }

        return .twoPoint
    }

    private func shotZone(for point: CGPoint, calibration: CourtCalibration) -> ShotZone {
        switch distanceClass(for: point, calibration: calibration) {
        case .freeThrow:
            return .freeThrow
        case .threePoint:
            return .three
        case .twoPoint:
            return distance(point, calibration.rim.center) < 0.24 ? .paint : .midrange
        case .unknown:
            return .unknown
        }
    }

    private func distance(_ lhs: CGPoint, _ rhs: CGPoint) -> CGFloat {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }

    private func distanceToLine(_ point: CGPoint, _ line: CalibrationLine) -> CGFloat {
        let numerator = abs(
            (line.end.y - line.start.y) * point.x -
            (line.end.x - line.start.x) * point.y +
            line.end.x * line.start.y -
            line.end.y * line.start.x
        )
        let denominator = max(line.length, 0.001)
        return numerator / denominator
    }
}
