import Combine
import Foundation

@MainActor
final class PlayerProfileStore: ObservableObject {
    @Published var manualBuild: ManualPlayerBuild {
        didSet { save() }
    }

    private let fileURL: URL

    init(fileManager: FileManager = .default) {
        let baseURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let directory = baseURL.appendingPathComponent("CourtVision", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("player-profile.json")

        do {
            let data = try Data(contentsOf: fileURL)
            manualBuild = try JSONDecoder().decode(ManualPlayerBuild.self, from: data)
        } catch {
            manualBuild = ManualPlayerBuild()
        }
    }

    func update(_ attribute: ManualPlayerAttribute, value: Int) {
        manualBuild[attribute] = value
    }

    func resetManualBuild() {
        manualBuild = ManualPlayerBuild(playerName: manualBuild.playerName)
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(manualBuild)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            Logging.log("Unable to persist player profile: \(error)", level: .warning)
        }
    }
}
