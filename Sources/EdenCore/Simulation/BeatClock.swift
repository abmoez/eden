import Foundation

/// Tracks a tempo from incoming audio energy. It keeps no samples.
public struct BeatClock: Equatable, Sendable {
    public private(set) var bpm: Double = 0
    public private(set) var pulse: Double = 0
    public private(set) var isPlaying = false

    private var envelope = 0.0
    private var previousEnvelope = 0.0
    private var fluxAverage = 0.004
    private var time = 0.0
    private var lastOnset = -1.0
    private var phase = 0.0
    private var silence = 0.0
    private var latestRMS = 0.0
    private var intervals: [Double] = []

    public init() {}

    public mutating func ingest(samples: [Float], sampleRate: Double) {
        guard sampleRate > 1, !samples.isEmpty else { return }
        let duration = Double(samples.count) / sampleRate
        var sum = 0.0
        for sample in samples {
            let value = Double(sample)
            sum += value * value
        }
        let rms = (sum / Double(samples.count)).squareRoot()
        latestRMS = rms
        if rms > envelope {
            envelope += (rms - envelope) * 0.65
        } else {
            envelope += (rms - envelope) * 0.18
        }
        let flux = max(0, envelope - previousEnvelope)
        previousEnvelope = envelope
        fluxAverage = fluxAverage * 0.94 + flux * 0.06

        let loud = envelope > 0.012
        let rising = flux > max(0.008, fluxAverage * 1.7)
        if loud && rising && time - lastOnset > 0.22 {
            if lastOnset >= 0 {
                let interval = time - lastOnset
                if interval >= 0.30 && interval <= 1.15 {
                    intervals.append(interval)
                    if intervals.count > 10 { intervals.removeFirst(intervals.count - 10) }
                    if intervals.count >= 3 {
                        bpm = (60 / median(intervals)).clampedTempo
                    }
                }
            }
            lastOnset = time
            phase = 0
            pulse = 1
            silence = 0
            isPlaying = bpm >= 60
        }
        tick(duration)
    }

    /// Advances the clock when no new audio has arrived.
    public mutating func tick(_ duration: Double) {
        guard duration > 0 else { return }
        time += duration
        if latestRMS < 0.008 {
            silence += duration
            envelope *= 0.45
            if silence > 0.55 {
                isPlaying = false
                bpm = 0
                phase = 0
                intervals.removeAll(keepingCapacity: true)
            }
        } else {
            silence = 0
        }
        if isPlaying, bpm >= 60 {
            phase += duration * bpm / 60
            if phase >= 1 {
                phase -= floor(phase)
                pulse = max(pulse, 0.9)
            }
        }
        pulse = max(0, pulse - duration * 3.2)
    }

    private func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        let middle = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[middle - 1] + sorted[middle]) / 2
        }
        return sorted[middle]
    }
}

private extension Double {
    var clampedTempo: Double { min(180, max(60, self)) }
}

public struct WorldInfluence: Equatable, Sendable {
    public var cursor: Vector2?
    public var cursorActivity: Double
    public var beat: Double
    public var tempo: Double
    public var musicAudible: Bool

    public init(
        cursor: Vector2? = nil,
        cursorActivity: Double = 0,
        beat: Double = 0,
        tempo: Double = 0,
        musicAudible: Bool = false
    ) {
        self.cursor = cursor
        self.cursorActivity = cursorActivity
        self.beat = beat
        self.tempo = tempo
        self.musicAudible = musicAudible
    }

    public static let idle = WorldInfluence()
}
