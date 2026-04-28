import CoreGraphics
import XCTest
@testable import CourtVision

final class CalibrationQualityTests: XCTestCase {
    func testDefaultCalibrationIsSessionReady() {
        let calibration = CourtCalibration()

        XCTAssertTrue(calibration.isValid)
        XCTAssertTrue(calibration.quality.isSessionReady)
        XCTAssertEqual(calibration.quality.issues, [])
    }

    func testRejectsInvalidRimAndMissingReferenceLine() {
        let calibration = CourtCalibration(
            rim: CalibrationCircle(center: CGPoint(x: -0.1, y: 0.2), radius: 0.005),
            backboard: CalibrationRectangle(origin: CGPoint(x: 0.35, y: 0.18), size: CGSize(width: 0.3, height: 0.08)),
            referenceLine: nil
        )

        XCTAssertFalse(calibration.isValid)
        XCTAssertTrue(calibration.quality.issues.contains(.rimTooSmall))
        XCTAssertTrue(calibration.quality.issues.contains(.rimOffscreen))
        XCTAssertTrue(calibration.quality.issues.contains(.missingCourtReference))
    }
}
