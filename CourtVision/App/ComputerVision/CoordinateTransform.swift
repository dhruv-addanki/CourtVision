import CoreGraphics
import Foundation

enum PreviewVideoGravity: String, Codable {
    case resizeAspectFill
    case resizeAspectFit
}

struct PreviewToBufferTransform: Codable, Equatable {
    let previewSize: CGSize
    let bufferSize: CGSize
    let gravity: PreviewVideoGravity

    init(previewSize: CGSize, bufferSize: CGSize, gravity: PreviewVideoGravity = .resizeAspectFill) {
        self.previewSize = previewSize
        self.bufferSize = bufferSize
        self.gravity = gravity
    }

    func bufferPoint(fromNormalizedPreviewPoint point: CGPoint) -> CGPoint {
        let previewPoint = CGPoint(x: point.x * previewSize.width, y: point.y * previewSize.height)
        let rendered = renderedVideoRect()
        let bufferX = (previewPoint.x - rendered.origin.x) / rendered.width * bufferSize.width
        let bufferY = (previewPoint.y - rendered.origin.y) / rendered.height * bufferSize.height
        return CGPoint(x: clamp(bufferX, min: 0, max: bufferSize.width), y: clamp(bufferY, min: 0, max: bufferSize.height))
    }

    func normalizedBufferPoint(fromNormalizedPreviewPoint point: CGPoint) -> CGPoint {
        let bufferPoint = bufferPoint(fromNormalizedPreviewPoint: point)
        guard bufferSize.width > 0, bufferSize.height > 0 else { return .zero }
        return CGPoint(x: bufferPoint.x / bufferSize.width, y: bufferPoint.y / bufferSize.height)
    }

    func normalizedBufferRect(fromNormalizedPreviewRect rect: CGRect) -> CGRect {
        let topLeft = normalizedBufferPoint(fromNormalizedPreviewPoint: rect.origin)
        let bottomRight = normalizedBufferPoint(
            fromNormalizedPreviewPoint: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        return CGRect(
            x: min(topLeft.x, bottomRight.x),
            y: min(topLeft.y, bottomRight.y),
            width: abs(bottomRight.x - topLeft.x),
            height: abs(bottomRight.y - topLeft.y)
        )
    }

    func calibrationInBufferSpace(_ calibration: CourtCalibration) -> CourtCalibration {
        var mapped = calibration
        mapped.rim.center = normalizedBufferPoint(fromNormalizedPreviewPoint: calibration.rim.center)
        let radiusScale = min(previewSize.width, previewSize.height) / min(bufferSize.width, bufferSize.height)
        mapped.rim.radius = calibration.rim.radius * radiusScale
        mapped.backboard = rectangleInBufferSpace(calibration.backboard)
        mapped.referenceLine = calibration.referenceLine.map(lineInBufferSpace)
        mapped.freeThrowLine = calibration.freeThrowLine.map(lineInBufferSpace)
        mapped.threePointLine = calibration.threePointLine.map(lineInBufferSpace)
        mapped.videoFrameSize = bufferSize
        mapped.previewFrameSize = previewSize
        return mapped
    }

    private func rectangleInBufferSpace(_ rectangle: CalibrationRectangle) -> CalibrationRectangle {
        let rect = CGRect(origin: rectangle.origin, size: rectangle.size)
        let mapped = normalizedBufferRect(fromNormalizedPreviewRect: rect)
        return CalibrationRectangle(origin: mapped.origin, size: mapped.size)
    }

    private func lineInBufferSpace(_ line: CalibrationLine) -> CalibrationLine {
        CalibrationLine(
            start: normalizedBufferPoint(fromNormalizedPreviewPoint: line.start),
            end: normalizedBufferPoint(fromNormalizedPreviewPoint: line.end)
        )
    }

    private func renderedVideoRect() -> CGRect {
        guard previewSize.width > 0, previewSize.height > 0, bufferSize.width > 0, bufferSize.height > 0 else {
            return CGRect(origin: .zero, size: previewSize)
        }

        let xScale = previewSize.width / bufferSize.width
        let yScale = previewSize.height / bufferSize.height
        let scale = gravity == .resizeAspectFill ? max(xScale, yScale) : min(xScale, yScale)
        let renderedSize = CGSize(width: bufferSize.width * scale, height: bufferSize.height * scale)
        return CGRect(
            x: (previewSize.width - renderedSize.width) / 2,
            y: (previewSize.height - renderedSize.height) / 2,
            width: renderedSize.width,
            height: renderedSize.height
        )
    }

    private func clamp(_ value: CGFloat, min minValue: CGFloat, max maxValue: CGFloat) -> CGFloat {
        min(max(value, minValue), maxValue)
    }
}
