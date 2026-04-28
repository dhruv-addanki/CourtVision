import CoreGraphics
import Foundation

/// Describes the calibrated court geometry using normalized screen coordinates.
struct CourtCalibration: Codable, Equatable {
    var rim: CalibrationCircle
    var backboard: CalibrationRectangle
    var referenceLine: CalibrationLine?
    var freeThrowLine: CalibrationLine?
    var threePointLine: CalibrationLine?
    var videoFrameSize: CGSize?
    var previewFrameSize: CGSize?

    init(
        rim: CalibrationCircle = CalibrationCircle(center: CGPoint(x: 0.5, y: 0.3), radius: 0.08),
        backboard: CalibrationRectangle = CalibrationRectangle(origin: CGPoint(x: 0.35, y: 0.18), size: CGSize(width: 0.3, height: 0.08)),
        referenceLine: CalibrationLine? = CalibrationLine(start: CGPoint(x: 0.2, y: 0.7), end: CGPoint(x: 0.8, y: 0.7)),
        freeThrowLine: CalibrationLine? = nil,
        threePointLine: CalibrationLine? = nil,
        videoFrameSize: CGSize? = nil,
        previewFrameSize: CGSize? = nil
    ) {
        self.rim = rim
        self.backboard = backboard
        self.referenceLine = referenceLine
        self.freeThrowLine = freeThrowLine
        self.threePointLine = threePointLine
        self.videoFrameSize = videoFrameSize
        self.previewFrameSize = previewFrameSize
    }

    var isValid: Bool {
        quality.isSessionReady
    }

    var quality: CalibrationQuality {
        CalibrationQualityEvaluator.evaluate(self)
    }
}

struct CalibrationCircle: Codable, Equatable {
    var center: CGPoint
    /// Normalized radius relative to the minimum of width/height.
    var radius: CGFloat
}

struct CalibrationRectangle: Codable, Equatable {
    var origin: CGPoint
    var size: CGSize
}

struct CalibrationLine: Codable, Equatable {
    var start: CGPoint
    var end: CGPoint

    var length: CGFloat {
        hypot(end.x - start.x, end.y - start.y)
    }
}

enum CalibrationIssue: String, Codable, Equatable, Identifiable {
    case rimTooSmall
    case rimOffscreen
    case backboardTooSmall
    case backboardOffscreen
    case rimBackboardMismatch
    case missingCourtReference
    case courtReferenceTooShort

    var id: String { rawValue }

    var message: String {
        switch self {
        case .rimTooSmall:
            return "Rim outline is too small."
        case .rimOffscreen:
            return "Rim outline must stay inside the frame."
        case .backboardTooSmall:
            return "Backboard box is too small."
        case .backboardOffscreen:
            return "Backboard box must stay inside the frame."
        case .rimBackboardMismatch:
            return "Rim should sit just below the backboard."
        case .missingCourtReference:
            return "Add a floor/court reference line."
        case .courtReferenceTooShort:
            return "Court reference line is too short."
        }
    }
}

struct CalibrationQuality: Codable, Equatable {
    var score: Double
    var issues: [CalibrationIssue]

    var isSessionReady: Bool {
        score >= 0.72 && issues.isEmpty
    }

    var displayPercentage: Int {
        Int((score * 100).rounded())
    }
}

enum CalibrationQualityEvaluator {
    static func evaluate(_ calibration: CourtCalibration) -> CalibrationQuality {
        var issues: [CalibrationIssue] = []
        var score = 1.0

        if calibration.rim.radius < 0.025 {
            issues.append(.rimTooSmall)
            score -= 0.25
        }

        if !contains(circle: calibration.rim) {
            issues.append(.rimOffscreen)
            score -= 0.3
        }

        if calibration.backboard.size.width < 0.08 || calibration.backboard.size.height < 0.03 {
            issues.append(.backboardTooSmall)
            score -= 0.2
        }

        if !contains(rectangle: calibration.backboard) {
            issues.append(.backboardOffscreen)
            score -= 0.25
        }

        let backboardBottom = calibration.backboard.origin.y + calibration.backboard.size.height
        let rimIsBelowBoard = calibration.rim.center.y > backboardBottom - calibration.rim.radius
        let rimIsNearBoard = calibration.rim.center.y < backboardBottom + calibration.rim.radius * 3.2
        let rimX = calibration.rim.center.x
        let boardMinX = calibration.backboard.origin.x - calibration.rim.radius * 1.5
        let boardMaxX = calibration.backboard.origin.x + calibration.backboard.size.width + calibration.rim.radius * 1.5
        if !(rimIsBelowBoard && rimIsNearBoard && rimX >= boardMinX && rimX <= boardMaxX) {
            issues.append(.rimBackboardMismatch)
            score -= 0.2
        }

        guard let line = calibration.referenceLine else {
            issues.append(.missingCourtReference)
            return CalibrationQuality(score: max(0, score - 0.2), issues: issues)
        }

        if line.length < 0.18 {
            issues.append(.courtReferenceTooShort)
            score -= 0.15
        }

        return CalibrationQuality(score: min(max(score, 0), 1), issues: issues)
    }

    private static func contains(circle: CalibrationCircle) -> Bool {
        circle.center.x - circle.radius >= 0 &&
        circle.center.x + circle.radius <= 1 &&
        circle.center.y - circle.radius >= 0 &&
        circle.center.y + circle.radius <= 1
    }

    private static func contains(rectangle: CalibrationRectangle) -> Bool {
        rectangle.origin.x >= 0 &&
        rectangle.origin.y >= 0 &&
        rectangle.origin.x + rectangle.size.width <= 1 &&
        rectangle.origin.y + rectangle.size.height <= 1
    }
}
