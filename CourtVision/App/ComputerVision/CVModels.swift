import CoreGraphics
import Foundation

enum DetectionLabel: String, Codable {
    case basketball
    case rim
    case player
    case unknown
}

enum DetectionSource: String, Codable {
    case coreML
    case colorHeuristic
    case replay
    case synthetic
}

struct VideoFrameMetadata: Codable, Equatable {
    let timestamp: TimeInterval
    let frameSize: CGSize

    init(timestamp: TimeInterval, frameSize: CGSize) {
        self.timestamp = timestamp
        self.frameSize = frameSize
    }
}

struct DetectionObservation: Identifiable, Codable, Equatable {
    let id: UUID
    let label: DetectionLabel
    let boundingBox: CGRect
    let confidence: Double
    let frameTimestamp: TimeInterval
    let source: DetectionSource

    init(
        id: UUID = UUID(),
        label: DetectionLabel,
        boundingBox: CGRect,
        confidence: Double,
        frameTimestamp: TimeInterval,
        source: DetectionSource
    ) {
        self.id = id
        self.label = label
        self.boundingBox = boundingBox
        self.confidence = min(max(confidence, 0), 1)
        self.frameTimestamp = frameTimestamp
        self.source = source
    }

    var center: CGPoint {
        CGPoint(x: boundingBox.midX, y: boundingBox.midY)
    }

    var estimatedRadius: CGFloat {
        min(boundingBox.width, boundingBox.height) / 2
    }
}

struct TrackedBallObservation: Codable, Equatable {
    let center: CGPoint
    let radius: CGFloat
    let timestamp: TimeInterval
    let confidence: Double
}

struct BallTrack: Identifiable, Codable, Equatable {
    let id: UUID
    private(set) var observations: [TrackedBallObservation]
    private let maxObservationCount: Int

    init(
        id: UUID = UUID(),
        observations: [TrackedBallObservation] = [],
        maxObservationCount: Int = 24
    ) {
        self.id = id
        self.observations = observations
        self.maxObservationCount = maxObservationCount
    }

    var latest: TrackedBallObservation? {
        observations.last
    }

    var first: TrackedBallObservation? {
        observations.first
    }

    var recentVelocity: CGVector {
        guard observations.count >= 2,
              let first = observations.dropLast().last,
              let last = observations.last else {
            return .zero
        }
        let dt = max(last.timestamp - first.timestamp, 0.001)
        return CGVector(
            dx: (last.center.x - first.center.x) / dt,
            dy: (last.center.y - first.center.y) / dt
        )
    }

    var longerTermVelocity: CGVector {
        guard let first = observations.first, let last = observations.last else { return .zero }
        let dt = max(last.timestamp - first.timestamp, 0.001)
        return CGVector(
            dx: (last.center.x - first.center.x) / dt,
            dy: (last.center.y - first.center.y) / dt
        )
    }

    mutating func append(_ observation: TrackedBallObservation) {
        observations.append(observation)
        if observations.count > maxObservationCount {
            observations.removeFirst(observations.count - maxObservationCount)
        }
    }
}

struct ShotCandidate: Identifiable, Codable, Equatable {
    let id: UUID
    let startedAt: TimeInterval
    var observations: [TrackedBallObservation]
    var hasApproachedRim: Bool
    var closestRimDistance: CGFloat
    var peakY: CGFloat

    init(id: UUID = UUID(), startedAt: TimeInterval, firstObservation: TrackedBallObservation) {
        self.id = id
        self.startedAt = startedAt
        self.observations = [firstObservation]
        self.hasApproachedRim = false
        self.closestRimDistance = .greatestFiniteMagnitude
        self.peakY = firstObservation.center.y
    }
}

enum ShotTrackingState: String, Codable {
    case idle
    case ballTracked
    case shotCandidate
    case rimApproach
    case decisionWindow
    case cooldown
}

struct ShotDecision: Identifiable, Codable, Equatable {
    let id: UUID
    let event: ShotEvent?
    let state: ShotTrackingState
    let reason: String
    let confidence: Double
    let frameTimestamp: TimeInterval

    init(
        id: UUID = UUID(),
        event: ShotEvent?,
        state: ShotTrackingState,
        reason: String,
        confidence: Double,
        frameTimestamp: TimeInterval
    ) {
        self.id = id
        self.event = event
        self.state = state
        self.reason = reason
        self.confidence = min(max(confidence, 0), 1)
        self.frameTimestamp = frameTimestamp
    }
}

struct CVDebugSnapshot: Codable, Equatable {
    let timestamp: TimeInterval
    let detections: [DetectionObservation]
    let ballTrack: BallTrack?
    let decision: ShotDecision
    let calibrationQuality: CalibrationQuality
}
