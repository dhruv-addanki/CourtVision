import AVFoundation
import Foundation

final class ShootaroundCVPipeline: CVPipeline {
    var onShotEvent: ((ShotEvent) -> Void)?
    var onDebugSnapshot: ((CVDebugSnapshot) -> Void)?

    private let detector: VisionShotDetector
    private let tracker: BallTracker
    private let stateMachine: ShotStateMachine
    private let minimumInferenceInterval: TimeInterval

    private var isActive = false
    private var lastInferenceTimestamp: TimeInterval = -.greatestFiniteMagnitude
    private var latestDetections: [DetectionObservation] = []

    init(
        detector: VisionShotDetector = VisionShotDetector(),
        tracker: BallTracker = BallTracker(),
        stateMachine: ShotStateMachine = ShotStateMachine(),
        inferenceFramesPerSecond: Double = 12
    ) {
        self.detector = detector
        self.tracker = tracker
        self.stateMachine = stateMachine
        self.minimumInferenceInterval = 1 / max(inferenceFramesPerSecond, 1)
    }

    func startSession(calibration: CourtCalibration) {
        _ = calibration
        isActive = true
        latestDetections = []
        lastInferenceTimestamp = -.greatestFiniteMagnitude
        tracker.reset()
        stateMachine.reset()
    }

    func stopSession() {
        isActive = false
        latestDetections = []
        tracker.reset()
        stateMachine.reset()
    }

    func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, calibration: CourtCalibration) {
        guard isActive, let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
        let metadata = VideoFrameMetadata(
            timestamp: timestamp,
            frameSize: CGSize(width: CVPixelBufferGetWidth(imageBuffer), height: CVPixelBufferGetHeight(imageBuffer))
        )

        if timestamp - lastInferenceTimestamp >= minimumInferenceInterval {
            latestDetections = detector.detectObjects(in: sampleBuffer, metadata: metadata)
            lastInferenceTimestamp = timestamp
        }

        let track = tracker.update(with: latestDetections, timestamp: timestamp)
        let decision = stateMachine.process(track: track, calibration: calibration, timestamp: timestamp)
        let snapshot = CVDebugSnapshot(
            timestamp: timestamp,
            detections: latestDetections,
            ballTrack: track,
            decision: decision,
            calibrationQuality: calibration.quality
        )

        DispatchQueue.main.async { [weak self] in
            self?.onDebugSnapshot?(snapshot)
            if let event = decision.event {
                self?.onShotEvent?(event)
            }
        }
    }
}
