import XCTest
@testable import EdenCore

final class PersistenceTests: XCTestCase {
    func testRoundTripRestoresTheSameWorld() throws {
        let store = try makeStore()
        let engine = SimulationEngine.makeNewWorld(width: 1000, height: 700, seed: 55)
        engine.speed = 2
        engine.lowPower = true
        engine.advance(dt: 0.5)
        let saved = SaveFile(ecosystem: engine.ecosystem, speed: engine.speed, lowPower: true)
        try store.save(saved)
        let loaded = try store.load().get()
        XCTAssertEqual(loaded.schemaVersion, SaveFile.currentSchema)
        XCTAssertEqual(loaded.speed, 2)
        XCTAssertTrue(loaded.lowPower)
        XCTAssertEqual(loaded.ecosystem.organisms.map(\.id), engine.organisms.map(\.id))
        XCTAssertEqual(loaded.ecosystem.age, engine.age, accuracy: 0.001)
        XCTAssertEqual(loaded.ecosystem.rng, engine.ecosystem.rng)
    }

    func testMissingSaveIsNotCorrupt() throws {
        let store = try makeStore()
        XCTAssertEqual(store.load(), .failure(.missing))
    }

    func testCorruptSaveDoesNotCrash() throws {
        let store = try makeStore()
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        try Data("{not json".utf8).write(to: store.fileURL)
        XCTAssertEqual(store.load(), .failure(.corrupt))
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.corruptURL.path))
    }

    func testIncompatibleSchemaIsRejected() throws {
        let store = try makeStore()
        let engine = SimulationEngine.makeNewWorld(width: 640, height: 400, seed: 2)
        var file = SaveFile(ecosystem: engine.ecosystem, speed: 1, lowPower: false)
        file.schemaVersion = 99
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        try encoder.encode(file).write(to: store.fileURL)
        XCTAssertEqual(store.load(), .failure(.incompatible(99)))
    }

    func testInvalidWorldIsRejected() throws {
        let store = try makeStore()
        let engine = SimulationEngine.makeNewWorld(width: 640, height: 400, seed: 8)
        try store.save(SaveFile(ecosystem: engine.ecosystem, speed: 1, lowPower: false))
        var text = try String(contentsOf: store.fileURL)
        text = text.replacingOccurrences(of: "\"width\" : 640", with: "\"width\" : 4")
        try text.write(to: store.fileURL, atomically: true, encoding: .utf8)
        XCTAssertEqual(store.load(), .failure(.invalid))
        XCTAssertFalse(Ecosystem(
            organisms: [],
            food: [],
            environment: Environment(width: 4, height: 400),
            age: 0, births: 0, deaths: 0, feedings: 0, mutations: 0,
            rng: SplitMix64(seed: 1), nextLineage: 1, events: [],
            mutationBoostRemaining: 0, recoveryCooldown: 0
        ).isValid)
    }

    private func makeStore() throws -> EcosystemStore {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eden-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return EcosystemStore(directory: directory)
    }
}
