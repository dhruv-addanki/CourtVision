import SwiftUI

struct HomeView: View {
    @ObservedObject var sessionViewModel: ShootSessionViewModel
    let cameraService: CameraService
    let aiInsightsService: any AIInsightsProviding
    let environment: AppEnvironment
    @ObservedObject var profileStore: PlayerProfileStore

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Court Vision")
                        .font(.largeTitle).bold()
                    Text("Track your shooting and build a rating backed by every session.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                NavigationLink {
                    PlayerProfileView(
                        sessionViewModel: sessionViewModel,
                        profileStore: profileStore
                    )
                } label: {
                    HomeRatingCard(
                        trackedRating: TrackedPlayerRatingCalculator.calculate(from: sessionViewModel.pastSessions),
                        manualOverall: profileStore.manualBuild.overall
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    CalibrationView(
                        viewModel: CalibrationViewModel(calibration: sessionViewModel.calibration),
                        sessionViewModel: sessionViewModel,
                        cameraService: cameraService,
                        aiInsightsService: aiInsightsService
                    )
                } label: {
                    Text("Start New Session")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())

                NavigationLink {
                    PastSessionsView(sessionViewModel: sessionViewModel)
                } label: {
                    Text("View Past Sessions")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                #if DEBUG
                Text("Env: \(environment.environmentName)")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                #endif
            }
            .padding()
            .padding(.top, 24)
        }
    }
}

private struct HomeRatingCard: View {
    let trackedRating: TrackedPlayerRating
    let manualOverall: Int

    var body: some View {
        HStack(spacing: 16) {
            VStack(spacing: 0) {
                Text("\(trackedRating.overall)")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .monospacedDigit()
                Text("OVR")
                    .font(.caption2.bold())
                    .tracking(1)
            }
            .foregroundStyle(.white)
            .frame(width: 76, height: 76)
            .background(Color.orange.gradient)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 5) {
                Text("Player Profile")
                    .font(.headline)
                Text(trackedRating.totalAttempts == 0
                    ? "Track your first session to build your rating."
                    : "\(trackedRating.totalAttempts) tracked shots • \(trackedRating.confidenceLabel)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Manual build: \(manualOverall) OVR")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct PastSessionsView: View {
    @ObservedObject var sessionViewModel: ShootSessionViewModel

    var body: some View {
        List {
            if sessionViewModel.pastSessions.isEmpty {
                Text("No past sessions yet.")
                    .foregroundColor(.secondary)
            } else {
                ForEach(sessionViewModel.pastSessions) { record in
                    VStack(alignment: .leading) {
                        Text(record.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.headline)
                        Text("Attempts: \(record.stats.totalAttempts) | Makes: \(record.stats.totalMakes)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Past Sessions")
    }
}
