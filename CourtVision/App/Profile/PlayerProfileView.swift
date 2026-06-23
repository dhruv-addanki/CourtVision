import SwiftUI

struct PlayerProfileView: View {
    @ObservedObject var sessionViewModel: ShootSessionViewModel
    @ObservedObject var profileStore: PlayerProfileStore

    @State private var selectedProfile: ProfileMode = .tracked

    private var trackedRating: TrackedPlayerRating {
        TrackedPlayerRatingCalculator.calculate(from: sessionViewModel.pastSessions)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Picker("Profile type", selection: $selectedProfile) {
                    ForEach(ProfileMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                switch selectedProfile {
                case .tracked:
                    TrackedRatingView(rating: trackedRating)
                case .manual:
                    ManualBuildView(profileStore: profileStore)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Player Profile")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private enum ProfileMode: String, CaseIterable, Identifiable {
    case tracked
    case manual

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tracked: return "Tracked Rating"
        case .manual: return "Manual Build"
        }
    }
}

private struct TrackedRatingView: View {
    let rating: TrackedPlayerRating

    var body: some View {
        VStack(spacing: 20) {
            RatingHeroCard(
                overall: rating.overall,
                eyebrow: "COURT VISION OVR",
                title: rating.totalAttempts == 0 ? "Start your rating" : rating.confidenceLabel,
                subtitle: rating.totalAttempts == 0
                    ? "Complete a tracked shootaround to build your evidence-based rating."
                    : rating.nextEvidenceMessage,
                progress: rating.evidenceProgress,
                accent: .orange
            )

            HStack(spacing: 10) {
                MetricCard(title: "Shots", value: "\(rating.totalAttempts)")
                MetricCard(title: "Sessions", value: "\(rating.sessionsUsed)")
                MetricCard(
                    title: "FG%",
                    value: rating.totalAttempts == 0
                        ? "—"
                        : String(format: "%.0f%%", rating.fieldGoalPercentage * 100)
                )
            }

            VStack(alignment: .leading, spacing: 14) {
                SectionHeading(
                    title: "Measured attributes",
                    subtitle: "Only skills supported by tracked shot results are rated."
                )

                ForEach(rating.skillRatings) { skill in
                    TrackedSkillRow(skill: skill)
                    if skill.id != rating.skillRatings.last?.id {
                        Divider()
                    }
                }
            }
            .cardStyle()

            if let consistency = rating.consistencyScore {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Session consistency")
                            .font(.headline)
                        Spacer()
                        Text("\(Int((consistency * 100).rounded()))%")
                            .font(.headline.monospacedDigit())
                    }
                    ProgressView(value: consistency)
                        .tint(.orange)
                    Text("Consistency can adjust OVR by at most two points. It is calculated only after three sessions with at least five shots each.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .cardStyle()
            }

            VStack(alignment: .leading, spacing: 8) {
                Label("How this rating works", systemImage: "chart.bar.doc.horizontal")
                    .font(.headline)
                Text("Court Vision maps close, mid-range, three-point, and free-throw results to a 60–99 scale. Small samples are pulled toward 60, then earn their full value as more shots are tracked. Mock and replay events never count.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("This is a Court Vision rating inspired by basketball-game attribute categories, not an official NBA 2K rating.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .cardStyle()
        }
    }
}

private struct TrackedSkillRow: View {
    let skill: TrackedSkillRating

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(skill.skill.displayName)
                        .font(.subheadline.weight(.semibold))
                    Text(skill.attempts == 0 ? "No tracked attempts" : "\(skill.makes)/\(skill.attempts) • \(Int((skill.percentage * 100).rounded()))%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(skill.rating)")
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(ratingColor(skill.rating))
            }
            ProgressView(value: skill.evidenceProgress)
                .tint(ratingColor(skill.rating))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(skill.skill.displayName), rating \(skill.rating), \(skill.makes) makes in \(skill.attempts) attempts")
    }

    private func ratingColor(_ value: Int) -> Color {
        switch value {
        case 90...: return .purple
        case 80..<90: return .blue
        case 70..<80: return .green
        default: return .orange
        }
    }
}

private struct ManualBuildView: View {
    @ObservedObject var profileStore: PlayerProfileStore

    @State private var showResetConfirmation = false

    var body: some View {
        VStack(spacing: 20) {
            RatingHeroCard(
                overall: profileStore.manualBuild.overall,
                eyebrow: "SELF-ASSESSMENT OVR",
                title: profileStore.manualBuild.archetype,
                subtitle: "A separate build based only on the values you choose.",
                progress: Double(profileStore.manualBuild.overall - 60) / 39,
                accent: .blue
            )

            VStack(alignment: .leading, spacing: 10) {
                Text("Player name")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                TextField("My Player", text: $profileStore.manualBuild.playerName)
                    .textFieldStyle(.roundedBorder)
            }
            .cardStyle()

            ForEach(ManualAttributeCategory.allCases) { category in
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(category.displayName)
                            .font(.headline)
                        Spacer()
                        Text("AVG \(Int(profileStore.manualBuild.categoryAverage(category).rounded()))")
                            .font(.caption.bold().monospacedDigit())
                            .foregroundStyle(category.color)
                    }

                    ForEach(ManualPlayerAttribute.allCases.filter { $0.category == category }) { attribute in
                        ManualAttributeRow(
                            attribute: attribute,
                            value: Binding(
                                get: { profileStore.manualBuild[attribute] },
                                set: { profileStore.update(attribute, value: $0) }
                            ),
                            color: category.color
                        )
                    }
                }
                .cardStyle()
            }

            VStack(alignment: .leading, spacing: 10) {
                Label("Manual means self-reported", systemImage: "person.crop.circle.badge.questionmark")
                    .font(.headline)
                Text("These 22 attributes follow the current NBA 2K26 MyPLAYER categories for familiarity. They do not affect your tracked rating and are not verified by Court Vision session data.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button("Reset attributes to 60", role: .destructive) {
                    showResetConfirmation = true
                }
                .padding(.top, 4)
            }
            .cardStyle()
        }
        .alert("Reset manual build?", isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                profileStore.resetManualBuild()
            }
        } message: {
            Text("Every manual attribute will return to 60. Your player name will be kept.")
        }
    }
}

private struct ManualAttributeRow: View {
    let attribute: ManualPlayerAttribute
    @Binding var value: Int
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(attribute.displayName)
                    .font(.subheadline)
                Spacer()
                Stepper("\(value)", value: $value, in: RatingScale.minimumManualAttribute...RatingScale.maximum)
                    .labelsHidden()
                Text("\(value)")
                    .font(.headline.monospacedDigit())
                    .frame(width: 32, alignment: .trailing)
                    .foregroundStyle(color)
            }
            Slider(
                value: Binding(
                    get: { Double(value) },
                    set: { value = Int($0.rounded()) }
                ),
                in: Double(RatingScale.minimumManualAttribute)...Double(RatingScale.maximum),
                step: 1
            )
            .tint(color)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(attribute.displayName)
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(value + 1, RatingScale.maximum)
            case .decrement: value = max(value - 1, RatingScale.minimumManualAttribute)
            @unknown default: break
            }
        }
    }
}

private struct RatingHeroCard: View {
    let overall: Int
    let eyebrow: String
    let title: String
    let subtitle: String
    let progress: Double
    let accent: Color

    var body: some View {
        HStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.2), lineWidth: 9)
                Circle()
                    .trim(from: 0, to: max(0.02, min(progress, 1)))
                    .stroke(accent, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(overall)")
                        .font(.system(size: 38, weight: .black, design: .rounded))
                        .monospacedDigit()
                    Text("OVR")
                        .font(.caption2.bold())
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.75))
                }
            }
            .frame(width: 112, height: 112)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Overall rating \(overall)")

            VStack(alignment: .leading, spacing: 7) {
                Text(eyebrow)
                    .font(.caption2.bold())
                    .tracking(1.2)
                    .foregroundStyle(accent)
                Text(title)
                    .font(.title2.bold())
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(
            LinearGradient(
                colors: [Color.black, Color(.darkGray).opacity(0.92)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct MetricCard: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 5) {
            Text(value)
                .font(.title3.bold().monospacedDigit())
            Text(title.uppercased())
                .font(.caption2.bold())
                .tracking(0.5)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct SectionHeading: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private extension View {
    func cardStyle() -> some View {
        padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private extension ManualAttributeCategory {
    var color: Color {
        switch self {
        case .finishing: return .blue
        case .shooting: return .green
        case .playmaking: return .orange
        case .defense: return .red
        case .rebounding: return .purple
        case .physicals: return .cyan
        }
    }
}
