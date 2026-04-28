import AVFoundation
import CoreImage
import CoreML
import Foundation
import Vision

/// On-device detector. Uses a bundled Core ML object detector when available and falls back to
/// a lightweight color heuristic for orange basketballs so live sessions can exercise the real
/// tracking/state-machine path before a trained model ships.
final class VisionShotDetector {
    private let ciContext = CIContext(options: [.cacheIntermediates: false])
    private let colorSpace = CGColorSpaceCreateDeviceRGB()
    private let coreMLRequest: VNCoreMLRequest?

    init(modelName: String = "BasketballDetector") {
        self.coreMLRequest = Self.makeCoreMLRequest(modelName: modelName)
    }

    func detectObjects(in sampleBuffer: CMSampleBuffer, metadata: VideoFrameMetadata) -> [DetectionObservation] {
        if let coreMLRequest {
            let observations = runCoreMLRequest(coreMLRequest, sampleBuffer: sampleBuffer, metadata: metadata)
            if !observations.isEmpty {
                return observations
            }
        }

        return detectOrangeBall(in: sampleBuffer, metadata: metadata)
    }

    private static func makeCoreMLRequest(modelName: String) -> VNCoreMLRequest? {
        guard let url = Bundle.main.url(forResource: modelName, withExtension: "mlmodelc") else {
            Logging.log("No bundled \(modelName).mlmodelc found; using heuristic ball detector.", level: .info)
            return nil
        }

        do {
            let model = try MLModel(contentsOf: url)
            let visionModel = try VNCoreMLModel(for: model)
            let request = VNCoreMLRequest(model: visionModel)
            request.imageCropAndScaleOption = .scaleFill
            return request
        } catch {
            Logging.log("Failed to load Core ML detector: \(error)", level: .warning)
            return nil
        }
    }

    private func runCoreMLRequest(
        _ request: VNCoreMLRequest,
        sampleBuffer: CMSampleBuffer,
        metadata: VideoFrameMetadata
    ) -> [DetectionObservation] {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return [] }

        do {
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right, options: [:])
            try handler.perform([request])
            return (request.results as? [VNRecognizedObjectObservation] ?? [])
                .compactMap { observation in
                    guard let label = observation.labels.first else { return nil }
                    return DetectionObservation(
                        label: detectionLabel(from: label.identifier),
                        boundingBox: topLeftNormalizedRect(fromVisionRect: observation.boundingBox),
                        confidence: Double(min(observation.confidence, label.confidence)),
                        frameTimestamp: metadata.timestamp,
                        source: .coreML
                    )
                }
        } catch {
            Logging.log("Core ML detection failed: \(error)", level: .warning)
            return []
        }
    }

    private func detectOrangeBall(in sampleBuffer: CMSampleBuffer, metadata: VideoFrameMetadata) -> [DetectionObservation] {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return [] }

        let sourceWidth = CVPixelBufferGetWidth(pixelBuffer)
        let sourceHeight = CVPixelBufferGetHeight(pixelBuffer)
        guard sourceWidth > 0, sourceHeight > 0 else { return [] }

        let targetWidth = min(192, sourceWidth)
        let scale = CGFloat(targetWidth) / CGFloat(sourceWidth)
        let targetHeight = max(1, Int(CGFloat(sourceHeight) * scale))

        let image = CIImage(cvPixelBuffer: pixelBuffer)
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        var bitmap = [UInt8](repeating: 0, count: targetWidth * targetHeight * 4)

        ciContext.render(
            image,
            toBitmap: &bitmap,
            rowBytes: targetWidth * 4,
            bounds: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight),
            format: .RGBA8,
            colorSpace: colorSpace
        )

        var minX = targetWidth
        var minY = targetHeight
        var maxX = 0
        var maxY = 0
        var pixelCount = 0

        for y in 0..<targetHeight {
            for x in 0..<targetWidth {
                let index = (y * targetWidth + x) * 4
                let red = Int(bitmap[index])
                let green = Int(bitmap[index + 1])
                let blue = Int(bitmap[index + 2])
                if isLikelyBasketballPixel(red: red, green: green, blue: blue) {
                    minX = min(minX, x)
                    minY = min(minY, y)
                    maxX = max(maxX, x)
                    maxY = max(maxY, y)
                    pixelCount += 1
                }
            }
        }

        guard pixelCount >= 10, maxX > minX, maxY > minY else { return [] }

        let width = CGFloat(maxX - minX + 1) / CGFloat(targetWidth)
        let height = CGFloat(maxY - minY + 1) / CGFloat(targetHeight)
        let area = width * height
        guard area > 0.0002, area < 0.08, abs(width - height) < max(width, height) * 0.65 else {
            return []
        }

        let confidence = min(0.82, max(0.25, Double(pixelCount) / 180.0))
        let rect = CGRect(
            x: CGFloat(minX) / CGFloat(targetWidth),
            y: CGFloat(minY) / CGFloat(targetHeight),
            width: width,
            height: height
        )
        return [
            DetectionObservation(
                label: .basketball,
                boundingBox: rect,
                confidence: confidence,
                frameTimestamp: metadata.timestamp,
                source: .colorHeuristic
            )
        ]
    }

    private func isLikelyBasketballPixel(red: Int, green: Int, blue: Int) -> Bool {
        red >= 120 &&
        green >= 45 &&
        green <= 175 &&
        blue <= 130 &&
        red > green + 25 &&
        green > blue + 15
    }

    private func detectionLabel(from identifier: String) -> DetectionLabel {
        let lowercased = identifier.lowercased()
        if lowercased.contains("ball") || lowercased.contains("basketball") {
            return .basketball
        }
        if lowercased.contains("rim") || lowercased.contains("hoop") {
            return .rim
        }
        if lowercased.contains("person") || lowercased.contains("player") {
            return .player
        }
        return .unknown
    }

    private func topLeftNormalizedRect(fromVisionRect rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: 1 - rect.maxY, width: rect.width, height: rect.height)
    }
}
