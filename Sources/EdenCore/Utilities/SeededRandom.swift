import Foundation

/// Deterministic generator so a saved world can continue from the same stream.
public struct SplitMix64: Codable, Equatable, Sendable {
    public var state: UInt64

    public init(seed: UInt64) {
        self.state = seed == 0 ? 0xA11CE : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    public mutating func nextUnit() -> Double {
        Double(next() >> 11) / Double(1 << 53)
    }

    public mutating func nextDouble(in range: ClosedRange<Double>) -> Double {
        let span = range.upperBound - range.lowerBound
        return range.lowerBound + span * nextUnit()
    }

    public mutating func nextInt(in range: ClosedRange<Int>) -> Int {
        let span = range.upperBound - range.lowerBound + 1
        guard span > 0 else { return range.lowerBound }
        return range.lowerBound + Int(next() % UInt64(span))
    }

    public mutating func chance(_ probability: Double) -> Bool {
        nextUnit() < probability
    }
}
