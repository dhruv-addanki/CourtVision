import CoreGraphics
import XCTest
@testable import CourtVision

final class CoordinateTransformTests: XCTestCase {
    func testAspectFillCenterMapsToBufferCenter() {
        let transform = PreviewToBufferTransform(
            previewSize: CGSize(width: 100, height: 200),
            bufferSize: CGSize(width: 100, height: 100)
        )

        let point = transform.normalizedBufferPoint(fromNormalizedPreviewPoint: CGPoint(x: 0.5, y: 0.5))

        XCTAssertEqual(point.x, 0.5, accuracy: 0.001)
        XCTAssertEqual(point.y, 0.5, accuracy: 0.001)
    }

    func testAspectFillAccountsForHorizontalCrop() {
        let transform = PreviewToBufferTransform(
            previewSize: CGSize(width: 100, height: 200),
            bufferSize: CGSize(width: 100, height: 100)
        )

        let leftMiddle = transform.normalizedBufferPoint(fromNormalizedPreviewPoint: CGPoint(x: 0, y: 0.5))
        let rightMiddle = transform.normalizedBufferPoint(fromNormalizedPreviewPoint: CGPoint(x: 1, y: 0.5))

        XCTAssertEqual(leftMiddle.x, 0.25, accuracy: 0.001)
        XCTAssertEqual(rightMiddle.x, 0.75, accuracy: 0.001)
        XCTAssertEqual(leftMiddle.y, 0.5, accuracy: 0.001)
    }
}
