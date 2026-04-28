import Foundation

struct SessionRecord: Identifiable, Codable {
    let id: UUID
    let date: Date
    let calibration: CourtCalibration?
    let stats: SessionStats
    let events: [ShotEvent]
    let debugExportPath: String?

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        calibration: CourtCalibration? = nil,
        stats: SessionStats,
        events: [ShotEvent],
        debugExportPath: String? = nil
    ) {
        self.id = id
        self.date = date
        self.calibration = calibration
        self.stats = stats
        self.events = events
        self.debugExportPath = debugExportPath
    }
}
