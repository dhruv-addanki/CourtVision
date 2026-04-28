import Foundation

/// Stores calibration geometry while the user adjusts overlays.
@MainActor
final class CalibrationViewModel: ObservableObject {
    @Published var calibration: CourtCalibration
    @Published var selectedTool: CalibrationTool = .rim

    init(calibration: CourtCalibration = CourtCalibration()) {
        self.calibration = calibration
    }

    var isValid: Bool {
        calibration.isValid
    }

    var quality: CalibrationQuality {
        calibration.quality
    }

    var stepIndex: Int {
        CalibrationTool.allCases.firstIndex(of: selectedTool).map { $0 + 1 } ?? 1
    }

    var stepCount: Int {
        CalibrationTool.allCases.count
    }

    var guidanceTitle: String {
        switch selectedTool {
        case .rim:
            return "Step 1: Fit the rim"
        case .backboard:
            return "Step 2: Fit the backboard"
        case .line:
            return "Step 3: Mark the floor line"
        }
    }

    var guidanceMessage: String {
        switch selectedTool {
        case .rim:
            return "Place the circle directly over the visible rim. Accuracy here drives make/miss decisions."
        case .backboard:
            return "Resize the rectangle around the backboard so the rim sits just below it."
        case .line:
            return "Drag the reference line across a stable floor or court line below the hoop."
        }
    }

    func reset() {
        calibration = CourtCalibration()
    }

    func advanceStep() {
        switch selectedTool {
        case .rim:
            selectedTool = .backboard
        case .backboard:
            selectedTool = .line
        case .line:
            selectedTool = .line
        }
    }
}

enum CalibrationTool: String, CaseIterable, Identifiable {
    case rim
    case backboard
    case line

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rim:
            return "Rim"
        case .backboard:
            return "Backboard"
        case .line:
            return "Line"
        }
    }
}
