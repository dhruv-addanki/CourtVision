import Foundation

enum RatingScale {
    static let minimumOverall = 60
    static let maximum = 99
    static let minimumManualAttribute = 25

    static func clampOverall(_ value: Int) -> Int {
        min(max(value, minimumOverall), maximum)
    }

    static func clampAttribute(_ value: Int) -> Int {
        min(max(value, minimumManualAttribute), maximum)
    }
}

enum TrackedShootingSkill: String, CaseIterable, Identifiable {
    case closeShot
    case midRangeShot
    case threePointShot
    case freeThrow

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .closeShot: return "Close Shot"
        case .midRangeShot: return "Mid-Range Shot"
        case .threePointShot: return "Three-Point Shot"
        case .freeThrow: return "Free Throw"
        }
    }
}

struct TrackedSkillRating: Identifiable, Equatable {
    let skill: TrackedShootingSkill
    let rating: Int
    let makes: Int
    let attempts: Int
    let evidenceProgress: Double

    var id: TrackedShootingSkill { skill }

    var percentage: Double {
        guard attempts > 0 else { return 0 }
        return Double(makes) / Double(attempts)
    }
}

struct TrackedPlayerRating: Equatable {
    let overall: Int
    let totalMakes: Int
    let totalAttempts: Int
    let sessionsUsed: Int
    let skillRatings: [TrackedSkillRating]
    let consistencyScore: Double?

    var fieldGoalPercentage: Double {
        guard totalAttempts > 0 else { return 0 }
        return Double(totalMakes) / Double(totalAttempts)
    }

    var evidenceProgress: Double {
        min(Double(totalAttempts) / 200, 1)
    }

    var confidenceLabel: String {
        switch totalAttempts {
        case 0..<25: return "Starting"
        case 25..<75: return "Low evidence"
        case 75..<150: return "Growing"
        case 150..<300: return "Solid"
        default: return "Strong"
        }
    }

    var nextEvidenceMessage: String {
        guard totalAttempts < 200 else {
            return "Your rating is backed by a full 200-shot evidence base. Keep logging sessions to make it more stable."
        }
        return "Track \(200 - totalAttempts) more shots to reach a full evidence base."
    }
}

enum TrackedPlayerRatingCalculator {
    private struct SkillConfiguration {
        let skill: TrackedShootingSkill
        let priorAttempts: Double
        let baselinePercentage: Double
        let floorPercentage: Double
        let elitePercentage: Double
        let fullEvidenceAttempts: Double
        let overallWeight: Double
    }

    private static let configurations: [SkillConfiguration] = [
        SkillConfiguration(
            skill: .closeShot,
            priorAttempts: 20,
            baselinePercentage: 0.48,
            floorPercentage: 0.25,
            elitePercentage: 0.75,
            fullEvidenceAttempts: 50,
            overallWeight: 0.25
        ),
        SkillConfiguration(
            skill: .midRangeShot,
            priorAttempts: 20,
            baselinePercentage: 0.38,
            floorPercentage: 0.20,
            elitePercentage: 0.62,
            fullEvidenceAttempts: 60,
            overallWeight: 0.30
        ),
        SkillConfiguration(
            skill: .threePointShot,
            priorAttempts: 25,
            baselinePercentage: 0.32,
            floorPercentage: 0.15,
            elitePercentage: 0.52,
            fullEvidenceAttempts: 75,
            overallWeight: 0.30
        ),
        SkillConfiguration(
            skill: .freeThrow,
            priorAttempts: 15,
            baselinePercentage: 0.65,
            floorPercentage: 0.40,
            elitePercentage: 0.90,
            fullEvidenceAttempts: 40,
            overallWeight: 0.15
        )
    ]

    static func calculate(from sessions: [SessionRecord]) -> TrackedPlayerRating {
        let eligibleSessions = sessions.compactMap { session -> [ShotEvent]? in
            let events = eligibleEvents(in: session)
            return events.isEmpty ? nil : events
        }
        let allEvents = eligibleSessions.flatMap { $0 }

        let skillRatings = configurations.map { configuration in
            let events = allEvents.filter { skill(for: $0) == configuration.skill }
            let makes = events.filter { $0.result == .make }.count
            return skillRating(configuration: configuration, makes: makes, attempts: events.count)
        }

        let weightedSkills = zip(configurations, skillRatings).filter { $0.1.attempts > 0 }
        let overallBase: Double
        if weightedSkills.isEmpty {
            overallBase = fallbackOverall(for: allEvents)
        } else {
            let totalWeight = weightedSkills.reduce(0) { $0 + $1.0.overallWeight }
            overallBase = weightedSkills.reduce(0) { partialResult, item in
                partialResult + (Double(item.1.rating) * item.0.overallWeight / totalWeight)
            }
        }

        let consistency = consistencyScore(for: eligibleSessions)
        let consistencyAdjustment = consistency.map { ($0 - 0.5) * 4 } ?? 0
        let overall = RatingScale.clampOverall(Int((overallBase + consistencyAdjustment).rounded()))

        return TrackedPlayerRating(
            overall: overall,
            totalMakes: allEvents.filter { $0.result == .make }.count,
            totalAttempts: allEvents.count,
            sessionsUsed: eligibleSessions.count,
            skillRatings: skillRatings,
            consistencyScore: consistency
        )
    }

    private static func eligibleEvents(in session: SessionRecord) -> [ShotEvent] {
        session.events.filter { event in
            event.source != .mock && event.source != .replay
        }
    }

    private static func skillRating(
        configuration: SkillConfiguration,
        makes: Int,
        attempts: Int
    ) -> TrackedSkillRating {
        guard attempts > 0 else {
            return TrackedSkillRating(
                skill: configuration.skill,
                rating: RatingScale.minimumOverall,
                makes: 0,
                attempts: 0,
                evidenceProgress: 0
            )
        }

        let smoothedPercentage = (
            Double(makes) + configuration.priorAttempts * configuration.baselinePercentage
        ) / (Double(attempts) + configuration.priorAttempts)
        let performance = normalized(
            smoothedPercentage,
            lowerBound: configuration.floorPercentage,
            upperBound: configuration.elitePercentage
        )
        let performanceRating = Double(RatingScale.minimumOverall) + performance * 39
        let evidenceProgress = min(Double(attempts) / configuration.fullEvidenceAttempts, 1)
        let evidenceWeight = sqrt(evidenceProgress)
        let evidenceAdjustedRating = Double(RatingScale.minimumOverall) +
            (performanceRating - Double(RatingScale.minimumOverall)) * evidenceWeight

        return TrackedSkillRating(
            skill: configuration.skill,
            rating: RatingScale.clampOverall(Int(evidenceAdjustedRating.rounded())),
            makes: makes,
            attempts: attempts,
            evidenceProgress: evidenceProgress
        )
    }

    private static func fallbackOverall(for events: [ShotEvent]) -> Double {
        guard !events.isEmpty else { return Double(RatingScale.minimumOverall) }
        let makes = events.filter { $0.result == .make }.count
        let priorAttempts = 30.0
        let smoothedPercentage = (Double(makes) + priorAttempts * 0.38) /
            (Double(events.count) + priorAttempts)
        let performance = normalized(smoothedPercentage, lowerBound: 0.15, upperBound: 0.65)
        let performanceRating = Double(RatingScale.minimumOverall) + performance * 39
        let evidenceWeight = sqrt(min(Double(events.count) / 150, 1))
        return Double(RatingScale.minimumOverall) +
            (performanceRating - Double(RatingScale.minimumOverall)) * evidenceWeight
    }

    private static func consistencyScore(for sessions: [[ShotEvent]]) -> Double? {
        let percentages = sessions.compactMap { events -> Double? in
            guard events.count >= 5 else { return nil }
            let makes = events.filter { $0.result == .make }.count
            return Double(makes) / Double(events.count)
        }
        guard percentages.count >= 3 else { return nil }

        let mean = percentages.reduce(0, +) / Double(percentages.count)
        let variance = percentages.reduce(0) { partialResult, percentage in
            partialResult + pow(percentage - mean, 2)
        } / Double(percentages.count)
        let standardDeviation = sqrt(variance)
        return min(max(1 - standardDeviation / 0.25, 0), 1)
    }

    private static func normalized(_ value: Double, lowerBound: Double, upperBound: Double) -> Double {
        min(max((value - lowerBound) / (upperBound - lowerBound), 0), 1)
    }

    private static func skill(for event: ShotEvent) -> TrackedShootingSkill? {
        switch event.shotZone {
        case .paint:
            return .closeShot
        case .midrange:
            return .midRangeShot
        case .three:
            return .threePointShot
        case .freeThrow:
            return .freeThrow
        case .unknown:
            switch event.distanceClass {
            case .threePoint: return .threePointShot
            case .freeThrow: return .freeThrow
            case .twoPoint: return .midRangeShot
            case .unknown: return nil
            }
        }
    }
}

enum ManualAttributeCategory: String, CaseIterable, Identifiable, Codable {
    case finishing
    case shooting
    case playmaking
    case defense
    case rebounding
    case physicals

    var id: String { rawValue }

    var displayName: String { rawValue.capitalized }

    var overallWeight: Double {
        switch self {
        case .finishing: return 0.18
        case .shooting: return 0.22
        case .playmaking: return 0.16
        case .defense: return 0.16
        case .rebounding: return 0.10
        case .physicals: return 0.18
        }
    }
}

enum ManualPlayerAttribute: String, CaseIterable, Identifiable, Codable {
    case closeShot
    case drivingLayup
    case drivingDunk
    case standingDunk
    case postControl
    case midRangeShot
    case threePointShot
    case freeThrow
    case passAccuracy
    case ballHandle
    case speedWithBall
    case interiorDefense
    case perimeterDefense
    case steal
    case block
    case offensiveRebound
    case defensiveRebound
    case speed
    case agility
    case strength
    case vertical
    case stamina

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .closeShot: return "Close Shot"
        case .drivingLayup: return "Driving Layup"
        case .drivingDunk: return "Driving Dunk"
        case .standingDunk: return "Standing Dunk"
        case .postControl: return "Post Control"
        case .midRangeShot: return "Mid-Range Shot"
        case .threePointShot: return "Three-Point Shot"
        case .freeThrow: return "Free Throw"
        case .passAccuracy: return "Pass Accuracy"
        case .ballHandle: return "Ball Handle"
        case .speedWithBall: return "Speed With Ball"
        case .interiorDefense: return "Interior Defense"
        case .perimeterDefense: return "Perimeter Defense"
        case .steal: return "Steal"
        case .block: return "Block"
        case .offensiveRebound: return "Offensive Rebound"
        case .defensiveRebound: return "Defensive Rebound"
        case .speed: return "Speed"
        case .agility: return "Agility"
        case .strength: return "Strength"
        case .vertical: return "Vertical"
        case .stamina: return "Stamina"
        }
    }

    var category: ManualAttributeCategory {
        switch self {
        case .closeShot, .drivingLayup, .drivingDunk, .standingDunk, .postControl:
            return .finishing
        case .midRangeShot, .threePointShot, .freeThrow:
            return .shooting
        case .passAccuracy, .ballHandle, .speedWithBall:
            return .playmaking
        case .interiorDefense, .perimeterDefense, .steal, .block:
            return .defense
        case .offensiveRebound, .defensiveRebound:
            return .rebounding
        case .speed, .agility, .strength, .vertical, .stamina:
            return .physicals
        }
    }
}

struct ManualPlayerBuild: Codable, Equatable {
    var playerName: String
    private var values: [ManualPlayerAttribute: Int]

    init(playerName: String = "My Player", defaultRating: Int = 60) {
        self.playerName = playerName
        self.values = Dictionary(
            uniqueKeysWithValues: ManualPlayerAttribute.allCases.map {
                ($0, RatingScale.clampAttribute(defaultRating))
            }
        )
    }

    subscript(attribute: ManualPlayerAttribute) -> Int {
        get { values[attribute] ?? 60 }
        set { values[attribute] = RatingScale.clampAttribute(newValue) }
    }

    func categoryAverage(_ category: ManualAttributeCategory) -> Double {
        let attributes = ManualPlayerAttribute.allCases.filter { $0.category == category }
        guard !attributes.isEmpty else { return 60 }
        let total = attributes.reduce(0) { $0 + self[$1] }
        return Double(total) / Double(attributes.count)
    }

    var overall: Int {
        let weightedAverage = ManualAttributeCategory.allCases.reduce(0.0) { partialResult, category in
            partialResult + categoryAverage(category) * category.overallWeight
        }
        return RatingScale.clampOverall(Int(weightedAverage.rounded()))
    }

    var archetype: String {
        let strongest = ManualAttributeCategory.allCases.max {
            categoryAverage($0) < categoryAverage($1)
        } ?? .shooting
        switch strongest {
        case .finishing: return "Interior Finisher"
        case .shooting: return "Shot Creator"
        case .playmaking: return "Playmaker"
        case .defense: return "Defensive Stopper"
        case .rebounding: return "Glass Cleaner"
        case .physicals: return "Athletic Two-Way"
        }
    }
}
