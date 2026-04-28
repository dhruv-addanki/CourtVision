import SwiftUI

struct ShootSessionView: View {
    @ObservedObject var viewModel: ShootSessionViewModel
    let aiInsightsService: any AIInsightsProviding

    @State private var navigateToSummary = false
    @State private var summaryStats: SessionStats?
    @State private var summaryEvents: [ShotEvent] = []

    var body: some View {
        ZStack {
            if viewModel.cameraUnavailable {
                Color.black.ignoresSafeArea()
            } else {
                CameraPreviewView(session: viewModel.cameraSession)
                    .ignoresSafeArea()
            }

            CalibrationOverlayDisplay(calibration: viewModel.calibration)
                .ignoresSafeArea()

            CVDebugOverlayDisplay(snapshot: viewModel.cvDebugSnapshot)
                .ignoresSafeArea()

            if viewModel.cameraUnavailable {
                CameraUnavailableOverlay(
                    title: "Camera unavailable",
                    message: "Use a physical device or enable camera access to see the live preview."
                )
            }

            VStack {
                statsHeader
                    .padding()
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding()

                Spacer()

                #if DEBUG
                DebugControlsView(
                    snapshot: viewModel.cvDebugSnapshot,
                    exportURL: viewModel.lastDebugExportURL,
                    markMake: { viewModel.registerManualShot(result: .make) },
                    markMiss: { viewModel.registerManualShot(result: .miss) }
                )
                .padding(.horizontal)
                #endif

                HStack(spacing: 12) {
                    Button(action: {
                        if viewModel.isSessionActive {
                            summaryStats = viewModel.stats
                            summaryEvents = viewModel.events
                            viewModel.endSession()
                            navigateToSummary = true
                        } else {
                            viewModel.startSession(with: viewModel.calibration)
                        }
                    }) {
                        Text(viewModel.isSessionActive ? "End Session" : "Start Session")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .padding()
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding()
            }
        }
        .navigationTitle("Shootaround")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !viewModel.isSessionActive {
                viewModel.startSession(with: viewModel.calibration)
            }
        }
        .navigationDestination(isPresented: $navigateToSummary) {
            summaryView
        }
    }

    private var statsHeader: some View {
        VStack(spacing: 10) {
            HStack(spacing: 16) {
                statBlock(title: "Attempts", value: "\(viewModel.stats.totalAttempts)")
                statBlock(title: "Makes", value: "\(viewModel.stats.totalMakes)")
                let fgString = String(format: "%.0f%%", viewModel.stats.fieldGoalPercentage * 100)
                statBlock(title: "FG%", value: fgString)
            }

            if let snapshot = viewModel.cvDebugSnapshot {
                HStack {
                    Text(snapshot.decision.state.rawValue.uppercased())
                    Spacer()
                    Text(snapshot.decision.reason)
                        .lineLimit(1)
                }
                .font(.caption2)
                .foregroundColor(.white.opacity(0.76))
            }
        }
        .foregroundColor(.white)
    }

    private func statBlock(title: String, value: String) -> some View {
        VStack {
            Text(value)
                .font(.title2).bold()
            Text(title.uppercased())
                .font(.caption)
                .tracking(0.8)
                .foregroundColor(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var summaryView: some View {
        if let stats = summaryStats {
            let viewModel = SessionSummaryViewModel(stats: stats, events: summaryEvents, aiService: aiInsightsService)
            SessionSummaryView(viewModel: viewModel)
        } else {
            EmptyView()
        }
    }
}

#if DEBUG
private struct DebugControlsView: View {
    let snapshot: CVDebugSnapshot?
    let exportURL: URL?
    let markMake: () -> Void
    let markMiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button("Mark Make", action: markMake)
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                Button("Mark Miss", action: markMiss)
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                Spacer()
            }

            if let snapshot {
                Text("CV: \(snapshot.detections.count) detections | \(snapshot.decision.reason)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.82))
                    .lineLimit(2)
            } else {
                Text("CV: waiting for frames")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.82))
            }

            if let exportURL {
                Text("Debug export: \(exportURL.lastPathComponent)")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
#endif

// MARK: - Overlay display

private struct CalibrationOverlayDisplay: View {
    let calibration: CourtCalibration

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                let rect = CGRect(
                    x: calibration.backboard.origin.x * size.width,
                    y: calibration.backboard.origin.y * size.height,
                    width: calibration.backboard.size.width * size.width,
                    height: calibration.backboard.size.height * size.height
                )
                Rectangle()
                    .stroke(Color.white.opacity(0.6), lineWidth: 2)
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)

                let rimCenter = CGPoint(
                    x: calibration.rim.center.x * size.width,
                    y: calibration.rim.center.y * size.height
                )
                let rimRadius = calibration.rim.radius * min(size.width, size.height)
                Circle()
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: rimRadius * 2, height: rimRadius * 2)
                    .position(rimCenter)

                if let line = calibration.referenceLine {
                    let start = CGPoint(x: line.start.x * size.width, y: line.start.y * size.height)
                    let end = CGPoint(x: line.end.x * size.width, y: line.end.y * size.height)
                    Path { path in
                        path.move(to: start)
                        path.addLine(to: end)
                    }
                    .stroke(Color.white.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [6, 6]))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct CVDebugOverlayDisplay: View {
    let snapshot: CVDebugSnapshot?

    var body: some View {
        GeometryReader { proxy in
            if let snapshot {
                ZStack {
                    ForEach(snapshot.detections) { detection in
                        DetectionBoxView(detection: detection, size: proxy.size)
                    }

                    if let track = snapshot.ballTrack {
                        BallTrackPathView(track: track, size: proxy.size)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct DetectionBoxView: View {
    let detection: DetectionObservation
    let size: CGSize

    var body: some View {
        let rect = CGRect(
            x: detection.boundingBox.origin.x * size.width,
            y: detection.boundingBox.origin.y * size.height,
            width: detection.boundingBox.size.width * size.width,
            height: detection.boundingBox.size.height * size.height
        )

        ZStack(alignment: .topLeading) {
            Rectangle()
                .stroke(Color.yellow, lineWidth: 2)
            Text("\(detection.label.rawValue) \(Int(detection.confidence * 100))%")
                .font(.caption2.bold())
                .padding(3)
                .background(Color.black.opacity(0.55))
                .foregroundColor(.yellow)
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: rect.midX, y: rect.midY)
    }
}

private struct BallTrackPathView: View {
    let track: BallTrack
    let size: CGSize

    var body: some View {
        Path { path in
            for (index, observation) in track.observations.enumerated() {
                let point = CGPoint(
                    x: observation.center.x * size.width,
                    y: observation.center.y * size.height
                )
                if index == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
        }
        .stroke(Color.green, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
    }
}
