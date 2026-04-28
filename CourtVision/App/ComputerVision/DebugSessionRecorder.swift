import AVFoundation
import Foundation

struct DebugSessionManifest: Codable {
    let id: UUID
    let startedAt: Date
    var endedAt: Date?
    let calibration: CourtCalibration
    var frames: [DebugFrameRecord]
    var decisions: [ShotDecision]
    var manualLabels: [DebugManualLabel]
}

struct DebugFrameRecord: Codable {
    let timestamp: TimeInterval
    let frameSize: CGSize
}

struct DebugManualLabel: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    let result: ShotResult
}

final class DebugSessionRecorder {
    private var writer: AVAssetWriter?
    private var input: AVAssetWriterInput?
    private var manifest: DebugSessionManifest?
    private var outputDirectory: URL?
    private var hasStartedWriting = false

    var currentDirectory: URL? {
        outputDirectory
    }

    func start(calibration: CourtCalibration) {
        #if DEBUG
        let id = UUID()
        outputDirectory = makeOutputDirectory(sessionID: id)
        guard let outputDirectory else { return }

        do {
            try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
            let videoURL = outputDirectory.appendingPathComponent("session.mov")
            writer = try AVAssetWriter(outputURL: videoURL, fileType: .mov)
            manifest = DebugSessionManifest(
                id: id,
                startedAt: Date(),
                calibration: calibration,
                frames: [],
                decisions: [],
                manualLabels: []
            )
            hasStartedWriting = false
        } catch {
            Logging.log("Unable to start debug recorder: \(error)", level: .warning)
            reset()
        }
        #endif
    }

    func append(sampleBuffer: CMSampleBuffer) {
        #if DEBUG
        guard let writer, let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        let frameSize = CGSize(width: CVPixelBufferGetWidth(imageBuffer), height: CVPixelBufferGetHeight(imageBuffer))
        manifest?.frames.append(DebugFrameRecord(timestamp: timestamp.seconds, frameSize: frameSize))

        if input == nil {
            configureInput(for: frameSize)
        }

        guard let input else { return }

        if !hasStartedWriting {
            writer.startWriting()
            writer.startSession(atSourceTime: timestamp)
            hasStartedWriting = true
        }

        if input.isReadyForMoreMediaData {
            input.append(sampleBuffer)
        }
        #endif
    }

    func append(snapshot: CVDebugSnapshot) {
        #if DEBUG
        manifest?.decisions.append(snapshot.decision)
        #endif
    }

    func appendManualLabel(result: ShotResult) {
        #if DEBUG
        manifest?.manualLabels.append(DebugManualLabel(id: UUID(), timestamp: Date(), result: result))
        #endif
    }

    func stop() -> URL? {
        #if DEBUG
        manifest?.endedAt = Date()
        let directory = outputDirectory
        writeManifest()

        let finishingWriter = writer
        input?.markAsFinished()
        finishingWriter?.finishWriting { [directory, finishingWriter] in
            if let error = finishingWriter?.error {
                Logging.log("Debug recorder finished with error: \(error)", level: .warning)
            } else if let directory {
                Logging.log("Debug recorder exported: \(directory.path)", level: .info)
            }
        }
        reset(keepDirectory: true)
        return directory
        #else
        return nil
        #endif
    }

    private func configureInput(for frameSize: CGSize) {
        guard let writer else { return }
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(frameSize.width),
            AVVideoHeightKey: Int(frameSize.height)
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        input.expectsMediaDataInRealTime = true

        if writer.canAdd(input) {
            writer.add(input)
            self.input = input
        }
    }

    private func writeManifest() {
        guard let outputDirectory, let manifest else { return }
        do {
            let data = try JSONEncoder.courtVisionDebug.encode(manifest)
            try data.write(to: outputDirectory.appendingPathComponent("manifest.json"), options: [.atomic])
        } catch {
            Logging.log("Unable to write debug manifest: \(error)", level: .warning)
        }
    }

    private func makeOutputDirectory(sessionID: UUID) -> URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        return base
            .appendingPathComponent("CourtVisionDebugClips", isDirectory: true)
            .appendingPathComponent(sessionID.uuidString, isDirectory: true)
    }

    private func reset(keepDirectory: Bool = false) {
        writer = nil
        input = nil
        manifest = nil
        hasStartedWriting = false
        if !keepDirectory {
            outputDirectory = nil
        }
    }
}

private extension JSONEncoder {
    static var courtVisionDebug: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}
