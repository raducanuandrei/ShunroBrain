import AVFoundation
import Foundation

/// Ultra-crisp, zero-overlap native UI sound effects engine built on Apple AVAudioEngine.
/// - Matches the device's native hardware sample rate (e.g., 48 kHz on iPhone) for crystal-clear playback.
/// - Uses `.interrupts` scheduling so rapid taps never queue or overlap.
/// - Uses `.ambient` session with `.mixWithOthers` so users can listen to their own music freely.
/// - Zero bundled audio files (0 KB app size overhead).
@MainActor
final class ZenSoundEngine {
    static let shared = ZenSoundEngine()

    private let engine = AVAudioEngine()
    private let sfxPlayer = AVAudioPlayerNode()
    private var format: AVAudioFormat?
    private var isEngineConfigured = false
    private var isMutedForAd = false

    // Clean modern major-pentatonic steps (C5 -> C6) for Memory Matrix ordered tiles
    private let stepFrequencies: [Double] = [
        523.25, 587.33, 659.25, 783.99, 880.00,
        1046.50, 1174.66, 1318.51, 1567.98
    ]

    var isEnabled: Bool {
        UserDefaults.standard.object(forKey: "shunro_sound_enabled") as? Bool ?? true
    }

    private init() {}

    func syncAmbientPlayback(isAppActive: Bool? = nil) {
        if let isAppActive, !isAppActive, engine.isRunning {
            sfxPlayer.stop()
            engine.pause()
        }
    }

    func setAmbientMutedForAd(_ muted: Bool) {
        isMutedForAd = muted
        if muted {
            sfxPlayer.stop()
        }
    }

    private func ensureEngineStarted() {
        guard !isMutedForAd else { return }

        if isEngineConfigured {
            if !engine.isRunning {
                try? engine.start()
            }
            return
        }

        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            return
        }

        let hwRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        let resolvedRate = hwRate > 8_000 ? hwRate : 48_000
        guard let monoFormat = AVAudioFormat(standardFormatWithSampleRate: resolvedRate, channels: 1) else { return }
        format = monoFormat

        engine.attach(sfxPlayer)
        engine.connect(sfxPlayer, to: engine.mainMixerNode, format: monoFormat)
        sfxPlayer.volume = 0.65

        do {
            try engine.start()
            isEngineConfigured = true
        } catch {
            isEngineConfigured = false
        }
    }

    // MARK: - Crisp, Non-Overlapping UI Sound Effects

    /// Clean ascending glassy tone for Memory Matrix sequence steps (0-based).
    func playStepTone(step: Int) {
        guard isEnabled, !isMutedForAd else { return }
        let freq = stepFrequencies[abs(step) % stepFrequencies.count]
        playNote(frequency: freq, harmonicRatio: 2.0, duration: 0.13, amplitude: 0.22, decay: 22.0)
    }

    /// Ultra-short modern tactile pop/click for correct taps in Speed Math & Color Trap.
    func playWoodTap() {
        guard isEnabled, !isMutedForAd else { return }
        playNote(frequency: 880.0, harmonicRatio: 1.5, duration: 0.048, amplitude: 0.18, decay: 55.0)
    }

    /// Brief muted low thud on wrong answer or timeout (calm, never harsh).
    func playSoftError() {
        guard isEnabled, !isMutedForAd else { return }
        playNote(frequency: 195.0, harmonicRatio: 1.33, duration: 0.095, amplitude: 0.20, decay: 30.0)
    }

    /// Quick caution tick on Reflex Pulse decoy appearance.
    func playDecoyPulse() {
        guard isEnabled, !isMutedForAd else { return }
        playNote(frequency: 340.0, harmonicRatio: 1.5, duration: 0.065, amplitude: 0.16, decay: 40.0)
    }

    /// Crisp bright ping on Reflex Pulse GO signal.
    func playReflexGo() {
        guard isEnabled, !isMutedForAd else { return }
        playNote(frequency: 1046.50, harmonicRatio: 1.5, duration: 0.085, amplitude: 0.20, decay: 34.0)
    }

    /// Short, clean ascending two-note confirmation chime (0.24s) for level/workout completion.
    func playRitualChime() {
        guard isEnabled, !isMutedForAd else { return }
        ensureEngineStarted()
        guard isEngineConfigured, let format else { return }

        let sr = format.sampleRate
        let duration = 0.24
        let frameCount = AVAudioFrameCount(sr * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount

        let split = 0.09
        let twoPi = 2.0 * Double.pi
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sr
            var sample = 0.0
            if t < split {
                let atk = min(1.0, t / 0.004)
                let env = atk * exp(-20.0 * t)
                sample = env * sin(twoPi * 659.25 * t)
            } else {
                let dt = t - split
                let atk = min(1.0, dt / 0.004)
                let env = atk * exp(-14.0 * dt)
                sample = env * (sin(twoPi * 987.77 * dt) + 0.2 * sin(twoPi * 1975.53 * dt))
            }
            data[i] = Float(sample * 0.22)
        }
        playImmediate(buffer)
    }

    private func playNote(
        frequency: Double,
        harmonicRatio: Double,
        duration: Double,
        amplitude: Float,
        decay: Double
    ) {
        ensureEngineStarted()
        guard isEngineConfigured, let format else { return }

        let sr = format.sampleRate
        let frameCount = AVAudioFrameCount(sr * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount

        let attackSamples = max(1, Int(sr * 0.003))
        let twoPi = 2.0 * Double.pi
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sr
            let attack = i < attackSamples ? (Double(i) / Double(attackSamples)) : 1.0
            let env = attack * exp(-decay * t)
            let sample = sin(twoPi * frequency * t) + 0.18 * sin(twoPi * frequency * harmonicRatio * t)
            data[i] = Float(sample * env) * amplitude
        }
        playImmediate(buffer)
    }

    private func playImmediate(_ buffer: AVAudioPCMBuffer) {
        guard isEngineConfigured else { return }
        // `.interrupts` guarantees zero overlapping or queued sound pile-up
        sfxPlayer.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !sfxPlayer.isPlaying {
            sfxPlayer.play()
        }
    }
}
