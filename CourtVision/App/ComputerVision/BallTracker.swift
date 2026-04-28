import CoreGraphics
import Foundation

final class BallTracker {
    private var activeTrack = BallTrack()
    private var lastSeenTimestamp: TimeInterval?

    private let staleAfter: TimeInterval = 0.45
    private let maxAssociationDistance: CGFloat = 0.22

    func reset() {
        activeTrack = BallTrack()
        lastSeenTimestamp = nil
    }

    func update(with detections: [DetectionObservation], timestamp: TimeInterval) -> BallTrack? {
        let ballDetections = detections
            .filter { $0.label == .basketball && $0.confidence >= 0.2 }
            .sorted { $0.confidence > $1.confidence }

        guard let detection = bestDetection(from: ballDetections) else {
            if let lastSeenTimestamp, timestamp - lastSeenTimestamp <= staleAfter, !activeTrack.observations.isEmpty {
                return activeTrack
            }
            activeTrack = BallTrack()
            return nil
        }

        let observation = TrackedBallObservation(
            center: detection.center,
            radius: detection.estimatedRadius,
            timestamp: timestamp,
            confidence: detection.confidence
        )

        if let latest = activeTrack.latest {
            let distance = hypot(latest.center.x - observation.center.x, latest.center.y - observation.center.y)
            if distance > maxAssociationDistance {
                activeTrack = BallTrack()
            }
        }

        activeTrack.append(observation)
        lastSeenTimestamp = timestamp
        return activeTrack
    }

    private func bestDetection(from detections: [DetectionObservation]) -> DetectionObservation? {
        guard let latest = activeTrack.latest else {
            return detections.first
        }

        return detections.min { lhs, rhs in
            distance(lhs.center, latest.center) < distance(rhs.center, latest.center)
        } ?? detections.first
    }

    private func distance(_ lhs: CGPoint, _ rhs: CGPoint) -> CGFloat {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }
}
