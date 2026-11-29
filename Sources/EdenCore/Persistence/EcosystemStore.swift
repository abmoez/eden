import Foundation

public struct EcosystemStore: Sendable {
    public let directory: URL
    public let fileURL: URL
    public let backupURL: URL
    public let corruptURL: URL

    public init(directory: URL) {
        self.directory = directory
        self.fileURL = directory.appendingPathComponent("ecosystem.json")
        self.backupURL = directory.appendingPathComponent("ecosystem.backup.json")
        self.corruptURL = directory.appendingPathComponent("ecosystem.corrupt.json")
    }

    public static func applicationSupport() -> EcosystemStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return EcosystemStore(directory: base.appendingPathComponent("ProjectEden", isDirectory: true))
    }

    public func load() -> Result<SaveFile, LoadFailure> {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .failure(.missing)
        }
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            return .failure(.corrupt)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let saved: SaveFile
        do {
            saved = try decoder.decode(SaveFile.self, from: data)
        } catch {
            quarantineCorrupt()
            return .failure(.corrupt)
        }
        guard saved.schemaVersion == SaveFile.currentSchema else {
            return .failure(.incompatible(saved.schemaVersion))
        }
        guard saved.ecosystem.isValid else {
            quarantineCorrupt()
            return .failure(.invalid)
        }
        return .success(saved)
    }

    public func save(_ file: SaveFile) throws {
        guard file.ecosystem.isValid else {
            throw CocoaError(.coderInvalidValue)
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(file)
        try data.write(to: fileURL, options: .atomic)
    }

    public func backupCurrent() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        try? FileManager.default.removeItem(at: backupURL)
        try? FileManager.default.copyItem(at: fileURL, to: backupURL)
    }

    private func quarantineCorrupt() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        try? FileManager.default.removeItem(at: corruptURL)
        try? FileManager.default.moveItem(at: fileURL, to: corruptURL)
    }
}
