import Foundation

final class SessionStore {
    private let fileURL: URL

    init(fileManager: FileManager = .default) {
        let baseURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let directory = baseURL.appendingPathComponent("CourtVision", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent("sessions.json")
    }

    func load() -> [SessionRecord] {
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder.courtVision.decode([SessionRecord].self, from: data)
        } catch {
            return []
        }
    }

    func save(_ records: [SessionRecord]) {
        do {
            let data = try JSONEncoder.courtVision.encode(records)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            Logging.log("Unable to persist sessions: \(error)", level: .warning)
        }
    }
}

private extension JSONEncoder {
    static var courtVision: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

private extension JSONDecoder {
    static var courtVision: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
