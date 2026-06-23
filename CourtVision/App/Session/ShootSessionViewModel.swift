import AVFoundation
import Combine
import Foundation

/// Manages the active shootaround session, piping camera frames to CV, handling shot events, and aggregating stats.
@MainActor
final class ShootSessionViewModel: ObservableObject {
    @Published var calibration: CourtCalibration
    @Published var stats = SessionStats()
    @Published var events: [ShotEvent] = []
    @Published var isSessionActive = false
    @Published var pastSessions: [SessionRecord] = []
    @Published var cameraAccessDenied = false
    @Published private(set) var cameraUnavailable = false
    @Published var cvDebugSnapshot: CVDebugSnapshot?
    @Published var lastDebugExportURL: URL?
    @Published var selectedShotZone: ShotZone = .unknown

    private let cameraService: CameraService
    private let cvPipeline: CVPipeline
    private let environment: AppEnvironment
    private let sessionStore: SessionStore
    private let debugRecorder: DebugSessionRecorder?
    private var cancellables: Set<AnyCancellable> = []

    init(
        cameraService: CameraService,
        cvPipeline: CVPipeline,
        environment: AppEnvironment,
        sessionStore: SessionStore = SessionStore(),
        calibration: CourtCalibration = CourtCalibration()
    ) {
        self.cameraService = cameraService
        self.cvPipeline = cvPipeline
        self.environment = environment
        self.sessionStore = sessionStore
        #if DEBUG
        self.debugRecorder = environment.enableDebugCapture ? DebugSessionRecorder() : nil
        #else
        self.debugRecorder = nil
        #endif
        self.calibration = calibration
        self.pastSessions = sessionStore.load()
        bindPipeline()
        observeCameraAvailability()
    }

    var cameraSession: AVCaptureSession {
        cameraService.session
    }

    func requestCameraAccessIfNeeded() async {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .notDetermined {
            let granted = await cameraService.requestAccess()
            cameraAccessDenied = !granted
        } else if status != .authorized {
            cameraAccessDenied = true
        } else {
            cameraAccessDenied = false
        }
    }

    func startSession(with calibration: CourtCalibration) {
        guard calibration.isValid else {
            Logging.log("Calibration invalid; refusing to start session", level: .warning)
            return
        }

        self.calibration = calibration
        stats = SessionStats()
        events = []
        cvDebugSnapshot = nil
        lastDebugExportURL = nil
        isSessionActive = true
        debugRecorder?.start(calibration: calibration)
        cvPipeline.startSession(calibration: calibration)
        cameraService.startRunning()
    }

    func endSession() {
        guard isSessionActive else { return }
        isSessionActive = false
        cvPipeline.stopSession()
        cameraService.stopRunning()
        lastDebugExportURL = debugRecorder?.stop()
        archiveCurrentSession()
    }

    func registerManualShot(result: ShotResult, distance: DistanceClass = .unknown) {
        debugRecorder?.appendManualLabel(result: result)
        handle(
            event: ShotEvent(
                result: result,
                distanceClass: distance,
                source: .manual,
                confidence: 1,
                shotZone: shotZone(for: distance)
            )
        )
    }

    private func bindPipeline() {
        cameraService.onSampleBuffer = { [weak self] buffer in
            guard let self else { return }
            self.debugRecorder?.append(sampleBuffer: buffer)
            self.cvPipeline.processSampleBuffer(buffer, calibration: self.calibration)
        }

        cvPipeline.onShotEvent = { [weak self] event in
            guard let self else { return }
            Task { @MainActor in
                self.handle(event: event)
            }
        }

        cvPipeline.onDebugSnapshot = { [weak self] snapshot in
            guard let self else { return }
            Task { @MainActor in
                self.cvDebugSnapshot = snapshot
                self.debugRecorder?.append(snapshot: snapshot)
            }
        }
    }

    private func observeCameraAvailability() {
        cameraService.$isCameraAvailable
            .receive(on: DispatchQueue.main)
            .map { !$0 }
            .assign(to: &$cameraUnavailable)
    }

    private func handle(event: ShotEvent) {
        let recordedEvent = event.tagged(as: selectedShotZone)
        stats.record(event: recordedEvent)
        events.append(recordedEvent)
    }

    private func archiveCurrentSession() {
        guard stats.totalAttempts > 0 else { return }
        let record = SessionRecord(
            calibration: calibration,
            stats: stats,
            events: events,
            debugExportPath: lastDebugExportURL?.path
        )
        pastSessions.insert(record, at: 0)
        sessionStore.save(pastSessions)
    }

    private func shotZone(for distance: DistanceClass) -> ShotZone {
        switch distance {
        case .freeThrow:
            return .freeThrow
        case .threePoint:
            return .three
        case .twoPoint:
            return .midrange
        case .unknown:
            return .unknown
        }
    }
}
