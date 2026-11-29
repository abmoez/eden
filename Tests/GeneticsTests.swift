import XCTest
@testable import EdenCore

final class GeneticsTests: XCTestCase {
    func testMutationTouchesTheGenomeWithoutLeavingLegalRange() {
        var rng = SplitMix64(seed: 99)
        let original = SpeciesKind.hunter.baseline
        var sawChange = false
        for _ in 0..<30 {
            let mutated = original.mutated(for: .hunter, rng: &rng)
            if mutated != original { sawChange = true }
            let clamped = mutated.clamped(for: .hunter)
            XCTAssertEqual(mutated, clamped)
            XCTAssertGreaterThan(mutated.speed, 20)
            XCTAssertLessThan(mutated.hueShift, 0.07)
            XCTAssertGreaterThan(mutated.hueShift, -0.07)
        }
        XCTAssertTrue(sawChange)
    }

    func testMostOfAGenomeSurvivesOneMutation() {
        var rng = SplitMix64(seed: 5)
        let original = SpeciesKind.bloomer.baseline
        let mutated = original.mutated(for: .bloomer, rng: &rng)
        let fields = [
            abs(original.speed - mutated.speed) < 0.001,
            abs(original.size - mutated.size) < 0.001,
            abs(original.perception - mutated.perception) < 0.001,
            abs(original.efficiency - mutated.efficiency) < 0.001,
            abs(original.reproductionThreshold - mutated.reproductionThreshold) < 0.001,
            abs(original.hueShift - mutated.hueShift) < 0.001,
            abs(original.glow - mutated.glow) < 0.001
        ]
        XCTAssertGreaterThanOrEqual(fields.filter { $0 }.count, 4)
    }
}
