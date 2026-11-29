import CoreAudio
import Foundation
import QuartzCore
import EdenCore

/// Listens to system output for beats. Samples are reduced to energy and discarded.
final class SystemAudioTap {
    private let lock = NSLock()
    private var clock = BeatClock()
    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private var sampleRate = 48_000.0
    private var channels = 2
    private var isInterleaved = true
    private var lastIngest = CACurrentMediaTime()
    private(set) var running = false
    var onFailure: ((String) -> Void)?

    func start() {
        guard !running else { return }
        guard #available(macOS 14.2, *) else {
            onFailure?("Beat listening needs macOS 14.2 or later.")
            return
        }
        do {
            try installTap()
            running = true
            EdenLog.info(EdenLog.app, "System audio tap is listening for a beat")
        } catch {
            teardown()
            let message = "Eden could not hear system audio. \(error.localizedDescription)"
            EdenLog.error(EdenLog.app, message)
            onFailure?(message)
        }
    }

    func stop() {
        teardown()
        running = false
        lock.lock()
        clock = BeatClock()
        lock.unlock()
    }

    func currentBeat(dt: Double) -> (pulse: Double, tempo: Double, audible: Bool) {
        let now = CACurrentMediaTime()
        lock.lock()
        defer { lock.unlock() }
        if now - lastIngest > 0.6 {
            clock.tick(min(dt, 0.1))
        }
        return (clock.pulse, clock.isPlaying ? clock.bpm : 0, clock.isPlaying)
    }

    private func installTap() throws {
        let description = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        description.name = "Project Eden"
        description.muteBehavior = .unmuted
        description.isPrivate = true
        description.isExclusive = true

        var created = AudioObjectID(kAudioObjectUnknown)
        let tapStatus = AudioHardwareCreateProcessTap(description, &created)
        guard tapStatus == noErr else {
            throw TapError(code: tapStatus, stage: "create tap")
        }
        tapID = created
        let uid = try copyUID(of: created)

        let aggregate: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Project Eden Tap",
            kAudioAggregateDeviceUIDKey: "com.projecteden.Eden.tap",
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapListKey: [
                [
                    kAudioSubTapUIDKey: uid,
                    kAudioSubTapDriftCompensationKey: true
                ]
            ]
        ]
        var aggregateDevice = AudioObjectID(kAudioObjectUnknown)
        let aggregateStatus = AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &aggregateDevice)
        guard aggregateStatus == noErr else {
            throw TapError(code: aggregateStatus, stage: "create aggregate")
        }
        aggregateID = aggregateDevice
        try readFormat(of: aggregateDevice)

        var newProc: AudioDeviceIOProcID?
        let status = AudioDeviceCreateIOProcIDWithBlock(&newProc, aggregateDevice, DispatchQueue.global(qos: .utility)) { [weak self] _, input, _, _, _ in
            self?.consume(input)
        }
        guard status == noErr, let newProc else {
            throw TapError(code: status, stage: "install callback")
        }
        procID = newProc
        let start = AudioDeviceStart(aggregateDevice, newProc)
        guard start == noErr else {
            throw TapError(code: start, stage: "start device")
        }
    }

    private func consume(_ input: UnsafePointer<AudioBufferList>) {
        let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
        guard let first = buffers.first, let data = first.mData, first.mDataByteSize > 0 else { return }
        let frameCount = Int(first.mDataByteSize) / MemoryLayout<Float>.size / max(isInterleaved ? channels : 1, 1)
        guard frameCount > 0 else { return }
        let pointer = data.assumingMemoryBound(to: Float.self)
        var mono = [Float]()
        mono.reserveCapacity(frameCount)
        if isInterleaved && channels > 1 {
            let stride = channels
            for frame in 0..<frameCount {
                var mixed = Float(0)
                for channel in 0..<channels {
                    mixed += pointer[frame * stride + channel]
                }
                mono.append(mixed / Float(channels))
            }
        } else {
            mono.append(contentsOf: UnsafeBufferPointer(start: pointer, count: frameCount))
        }
        lock.lock()
        clock.ingest(samples: mono, sampleRate: sampleRate)
        lastIngest = CACurrentMediaTime()
        lock.unlock()
    }

    private func readFormat(of device: AudioObjectID) throws {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamFormat,
            mScope: kAudioObjectPropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var format = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        let status = AudioObjectGetPropertyData(device, &address, 0, nil, &size, &format)
        guard status == noErr, format.mSampleRate > 0 else {
            throw TapError(code: status, stage: "read format")
        }
        sampleRate = format.mSampleRate
        channels = max(1, Int(format.mChannelsPerFrame))
        isInterleaved = format.mFormatFlags & kAudioFormatFlagIsNonInterleaved == 0
        guard format.mFormatFlags & kAudioFormatFlagIsFloat != 0 else {
            throw TapError(code: status, stage: "expected float audio")
        }
    }

    private func copyUID(of tap: AudioObjectID) throws -> String {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioTapPropertyUID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var unmanaged: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = withUnsafeMutablePointer(to: &unmanaged) { pointer in
            AudioObjectGetPropertyData(tap, &address, 0, nil, &size, pointer)
        }
        guard status == noErr, let unmanaged else {
            throw TapError(code: status, stage: "tap uid")
        }
        return unmanaged.takeRetainedValue() as String
    }

    private func teardown() {
        if aggregateID != kAudioObjectUnknown, let procID {
            AudioDeviceStop(aggregateID, procID)
            AudioDeviceDestroyIOProcID(aggregateID, procID)
        }
        self.procID = nil
        if aggregateID != kAudioObjectUnknown {
            AudioHardwareDestroyAggregateDevice(aggregateID)
            aggregateID = kAudioObjectUnknown
        }
        if tapID != kAudioObjectUnknown {
            if #available(macOS 14.2, *) {
                AudioHardwareDestroyProcessTap(tapID)
            }
            tapID = kAudioObjectUnknown
        }
    }

    private struct TapError: LocalizedError {
        var code: OSStatus
        var stage: String
        var errorDescription: String? { "Audio tap failed while trying to \(stage) (\(code))." }
    }
}
