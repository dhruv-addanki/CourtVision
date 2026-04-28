import Foundation

enum ShotResult: String, Codable, Equatable {
    case make
    case miss
}

enum ShotEventSource: String, Codable, Equatable {
    case manual
    case mock
    case computerVision
    case replay
}

enum ShotZone: String, Codable, Equatable, CaseIterable, Identifiable {
    case unknown
    case freeThrow
    case paint
    case midrange
    case three

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .unknown:
            return "Unknown"
        case .freeThrow:
            return "FT"
        case .paint:
            return "Paint"
        case .midrange:
            return "Mid"
        case .three:
            return "3PT"
        }
    }
}

struct ShotEvent: Identifiable, Codable, Equatable {
    let id: UUID
    let timestamp: Date
    let result: ShotResult
    let distanceClass: DistanceClass
    let source: ShotEventSource
    let confidence: Double
    let frameTimestamp: TimeInterval?
    let shotZone: ShotZone
    let evidenceTraceID: UUID?
    let lowConfidenceReason: String?

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        result: ShotResult,
        distanceClass: DistanceClass = .unknown,
        source: ShotEventSource = .manual,
        confidence: Double = 1,
        frameTimestamp: TimeInterval? = nil,
        shotZone: ShotZone = .unknown,
        evidenceTraceID: UUID? = nil,
        lowConfidenceReason: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.result = result
        self.distanceClass = distanceClass
        self.source = source
        self.confidence = min(max(confidence, 0), 1)
        self.frameTimestamp = frameTimestamp
        self.shotZone = shotZone
        self.evidenceTraceID = evidenceTraceID
        self.lowConfidenceReason = lowConfidenceReason
    }
}
