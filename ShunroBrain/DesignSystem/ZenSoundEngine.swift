import AVFoundation
import Foundation

struct ZenMusicTrack: Identifiable, Hashable {
    let id: String
    let fileBaseName: String
    let titleEN: String
    let titleJA: String
    let titleZHHant: String
    let titleZHHans: String

    func title(_ lang: AppLanguage) -> String {
        switch lang {
        case .en: return titleEN
        case .ja: return titleJA
        case .zhHant: return titleZHHant
        case .zhHans: return titleZHHans
        }
    }

    static let catalog: [ZenMusicTrack] = [
        ZenMusicTrack(id: "washi_dawn", fileBaseName: "track_1_washi_dawn", titleEN: "Washi Dawn", titleJA: "和紙の夜明け", titleZHHant: "和紙晨光", titleZHHans: "和纸晨光"),
        ZenMusicTrack(id: "kyoto_rain", fileBaseName: "track_2_kyoto_rain", titleEN: "Kyoto Rain", titleJA: "京都の雨音", titleZHHant: "京都細雨", titleZHHans: "京都细雨"),
        ZenMusicTrack(id: "bamboo_focus", fileBaseName: "track_3_bamboo_focus", titleEN: "Bamboo Focus", titleJA: "竹林の集中", titleZHHant: "竹林專注", titleZHHans: "竹林专注"),
        ZenMusicTrack(id: "paper_lantern", fileBaseName: "track_4_paper_lantern", titleEN: "Paper Lantern", titleJA: "提灯の灯り", titleZHHant: "紙燈微光", titleZHHans: "纸灯微光"),
        ZenMusicTrack(id: "midnight_dojo", fileBaseName: "track_5_midnight_dojo", titleEN: "Midnight Dojo", titleJA: "深夜の道場", titleZHHant: "深夜道場", titleZHHans: "深夜道场")
    ]

    var bundledURL: URL? {
        for ext in ["m4a", "mp3", "wav"] {
            if let url = Bundle.main.url(forResource: fileBaseName, withExtension: ext) {
                return url
            }
        }
        return nil
    }
}

/// Japanese Zen audio & 5-track soundtrack engine built on Apple AVFoundation.
/// - Streams the 5 bundled `.m4a` tracks seamlessly via `AVAudioPlayer` (auto-cycling or user-selected).
/// - Preloads custom `.m4a` SFX (`sfx_tap`, `sfx_complete`, `sfx_error`) directly into RAM `AVAudioPCMBuffer`s for 0ms tap latency.
/// - Synthesizes 11-step rising Japanese pentatonic chimes for Memory Matrix sequences.
/// - Respects Spotify/Apple Music (`secondaryAudioShouldBeSilencedHint`) and auto-mutes during full-screen AdMob ads.
@MainActor
final class ZenSoundEngine: NSObject, AVAudioPlayerDelegate {
    static let shared = ZenSoundEngine()

    private let engine = AVAudioEngine()
    private let sfxPlayer = AVAudioPlayerNode()
    private let fallbackAmbientPlayer = AVAudioPlayerNode()
    private let sampleRate: Double = 44_100
    private var isEngineConfigured = false
    private var fallbackAmbientBuffer: AVAudioPCMBuffer?
    private var isFallbackScheduled = false

    // Zero-latency preloaded SFX buffers from Resources/Audio/
    private var tapBuffer: AVAudioPCMBuffer?
    private var completeBuffer: AVAudioPCMBuffer?
    private var errorBuffer: AVAudioPCMBuffer?
    private var hasAttemptedSFXPreload = false

    private var musicPlayer: AVAudioPlayer?
    private var currentTrackIndex: Int = 0
    private var isMutedForAd = false
    private var isAppActive = true

    // Japanese pentatonic scale (D4 -> D6) for Memory Matrix steps
    private let pentatonicHz: [Double] = [
        293.66, 329.63, 392.00, 440.00, 493.88,
        587.33, 659.25, 783.99, 880.00, 987.77, 1174.66
    ]

    var isEnabled: Bool {
        UserDefaults.standard.object(forKey: "shunro_sound_enabled") as? Bool ?? true
    }

    var isMusicEnabled: Bool {
        UserDefaults.standard.object(forKey: "shunro_music_enabled") as? Bool ?? true
    }

    var selectedTrackID: String {
        get { UserDefaults.standard.string(forKey: "shunro_selected_track") ?? "auto" }
        set {
            UserDefaults.standard.set(newValue, forKey: "shunro_selected_track")
            switchTrackNow()
        }
    }

    var availableBundledTracks: [ZenMusicTrack] {
        ZenMusicTrack.catalog.filter { $0.bundledURL != nil }
    }

    private override init() {
        super.init()
    }

    private func configureAudioSession() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func ensureEngineStarted() {
        if !hasAttemptedSFXPreload {
            hasAttemptedSFXPreload = true
            tapBuffer = loadMonoPCMBuffer(named: "sfx_tap")
            completeBuffer = loadMonoPCMBuffer(named: "sfx_complete")
            errorBuffer = loadMonoPCMBuffer(named: "sfx_error")
        }

        guard !isEngineConfigured else {
            if !engine.isRunning {
                try? engine.start()
            }
            return
        }

        configureAudioSession()

        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        engine.attach(sfxPlayer)
        engine.attach(fallbackAmbientPlayer)
        engine.connect(sfxPlayer, to: engine.mainMixerNode, format: format)
        engine.connect(fallbackAmbientPlayer, to: engine.mainMixerNode, format: format)
        sfxPlayer.volume = 0.78
        fallbackAmbientPlayer.volume = 0.24
        engine.mainMixerNode.outputVolume = 0.88

        do {
            try engine.start()
            isConfiguredSuccess()
        } catch {
            isEngineConfigured = false
        }
    }

    private func isConfiguredSuccess() {
        isEngineConfigured = true
    }

    private func loadMonoPCMBuffer(named baseName: String) -> AVAudioPCMBuffer? {
        var foundURL: URL?
        for ext in ["m4a", "mp3", "wav"] {
            if let url = Bundle.main.url(forResource: baseName, withExtension: ext) {
                foundURL = url
                break
            }
        }
        guard let url = foundURL,
              let file = try? AVAudioFile(forReading: url),
              let targetFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
            return nil
        }

        let sourceFormat = file.processingFormat
        let sourceFrames = AVAudioFrameCount(file.length)
        guard sourceFrames > 0,
              let sourceBuffer = AVAudioPCMBuffer(pcmFormat: sourceFormat, frameCapacity: sourceFrames) else {
            return nil
        }
        do {
            try file.read(into: sourceBuffer)
        } catch {
            return nil
        }

        if sourceFormat.sampleRate == sampleRate && sourceFormat.channelCount == 1 && sourceFormat.commonFormat == .pcmFormatFloat32 {
            return sourceBuffer
        }

        guard let converter = AVAudioConverter(from: sourceFormat, to: targetFormat) else { return nil }
        let ratio = sampleRate / sourceFormat.sampleRate
        let outFrames = AVAudioFrameCount(Double(sourceBuffer.frameLength) * ratio) + 64
        guard let outBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outFrames) else { return nil }

        var consumed = false
        var convError: NSError?
        converter.convert(to: outBuffer, error: &convError) { _, outStatus in
            if consumed {
                outStatus.pointee = .endOfStream
                return nil
            }
            consumed = true
            outStatus.pointee = .haveData
            return sourceBuffer
        }
        return convError == nil && outBuffer.frameLength > 0 ? outBuffer : nil
    }

    // MARK: - 5-Track Ambient Music Playback

    func syncAmbientPlayback(isAppActive: Bool? = nil) {
        if let isAppActive {
            self.isAppActive = isAppActive
        }

        let otherAudioPlaying = AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
        let shouldPlay = self.isAppActive && isMusicEnabled && !isMutedForAd && !otherAudioPlaying

        if !shouldPlay {
            musicPlayer?.pause()
            if fallbackAmbientPlayer.isPlaying {
                fallbackAmbientPlayer.pause()
            }
            return
        }

        let tracks = availableBundledTracks
        if !tracks.isEmpty {
            if fallbackAmbientPlayer.isPlaying {
                fallbackAmbientPlayer.pause()
            }
            playBundledTrackIfNeeded(from: tracks)
        } else {
            musicPlayer?.stop()
            musicPlayer = nil
            startFallbackProceduralLoop()
        }
    }

    func setAmbientMutedForAd(_ muted: Bool) {
        isMutedForAd = muted
        syncAmbientPlayback()
    }

    private func switchTrackNow() {
        musicPlayer?.stop()
        musicPlayer = nil
        syncAmbientPlayback()
    }

    private func playBundledTrackIfNeeded(from tracks: [ZenMusicTrack]) {
        configureAudioSession()

        if let player = musicPlayer {
            if !player.isPlaying {
                player.play()
            }
            return
        }

        let chosenTrack: ZenMusicTrack
        if selectedTrackID != "auto", let match = tracks.first(where: { $0.id == selectedTrackID }) {
            chosenTrack = match
        } else {
            let safeIdx = currentTrackIndex % tracks.count
            chosenTrack = tracks[safeIdx]
        }

        guard let url = chosenTrack.bundledURL else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.numberOfLoops = (selectedTrackID == "auto" && tracks.count > 1) ? 0 : -1
            player.volume = 0.34
            player.prepareToPlay()
            player.play()
            musicPlayer = player
        } catch {
            startFallbackProceduralLoop()
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            let tracks = self.availableBundledTracks
            guard !tracks.isEmpty, self.selectedTrackID == "auto" else { return }
            self.currentTrackIndex = (self.currentTrackIndex + 1) % tracks.count
            self.musicPlayer = nil
            self.syncAmbientPlayback()
        }
    }

    // MARK: - Procedural Fallback Ambient Loop

    private func startFallbackProceduralLoop() {
        ensureEngineStarted()
        guard isEngineConfigured else { return }

        if fallbackAmbientBuffer == nil {
            fallbackAmbientBuffer = buildSeamlessZenLoopBuffer()
        }
        guard let buffer = fallbackAmbientBuffer else { return }

        if !isFallbackScheduled {
            fallbackAmbientPlayer.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
            isFallbackScheduled = true
        }
        if !fallbackAmbientPlayer.isPlaying {
            fallbackAmbientPlayer.play()
        }
    }

    private func buildSeamlessZenLoopBuffer() -> AVAudioPCMBuffer? {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return nil }
        let duration: Double = 16.0
        let frameCount = Int(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frameCount)),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(frameCount)

        func quantize(_ hz: Double) -> Double { round(hz * duration) / duration }
        let fD3 = quantize(146.83), fA3 = quantize(220.00), fD4 = quantize(293.66), fE4 = quantize(329.63)
        let notes: [(Double, Double, Double)] = [
            (0.8, 587.33, 0.14), (3.2, 659.25, 0.11), (5.6, 440.00, 0.13),
            (8.2, 783.99, 0.10), (10.6, 659.25, 0.12), (13.0, 493.88, 0.11)
        ]
        let twoPi = 2.0 * Double.pi
        for i in 0..<frameCount {
            let t = Double(i) / sampleRate
            let breath1 = 0.65 + 0.35 * sin(twoPi * (1.0 / duration) * t - Double.pi / 2.0)
            let breath2 = 0.55 + 0.45 * sin(twoPi * (2.0 / duration) * t)
            var sample = 0.24 * breath1 * sin(twoPi * fD3 * t)
                + 0.16 * breath2 * sin(twoPi * fA3 * t)
                + 0.07 * breath1 * sin(twoPi * fD4 * t)
                + 0.035 * breath2 * sin(twoPi * fE4 * t)
            for (start, freq, gain) in notes {
                let dt = t - start
                if dt >= 0 && dt < 2.4 {
                    let attack = min(1.0, dt / 0.025)
                    let env = attack * exp(-2.3 * dt)
                    sample += gain * env * (sin(twoPi * freq * dt) + 0.22 * sin(twoPi * freq * 2.0 * dt))
                }
            }
            data[i] = Float(sample * 0.42)
        }
        return buffer
    }

    // MARK: - Tactile Sound Effects (Custom Google Flow Buffers + Pentatonic Synthesis)

    func playStepTone(step: Int) {
        guard isEnabled else { return }
        let freq = pentatonicHz[abs(step) % pentatonicHz.count]
        playSynthesizedTone(frequency: freq, harmonicFrequency: freq * 2.0, duration: 0.19, amplitude: 0.24, decayRate: 14.0)
    }

    func playWoodTap() {
        guard isEnabled else { return }
        ensureEngineStarted()
        if let buffer = tapBuffer {
            scheduleSFX(buffer)
        } else {
            playSynthesizedTone(frequency: 740.0, harmonicFrequency: 1480.0, duration: 0.065, amplitude: 0.20, decayRate: 42.0)
        }
    }

    func playSoftError() {
        guard isEnabled else { return }
        ensureEngineStarted()
        if let buffer = errorBuffer {
            scheduleSFX(buffer)
        } else {
            playSynthesizedTone(frequency: 175.0, harmonicFrequency: 262.0, duration: 0.14, amplitude: 0.22, decayRate: 22.0)
        }
    }

    func playDecoyPulse() {
        guard isEnabled else { return }
        playSynthesizedTone(frequency: 310.0, harmonicFrequency: 465.0, duration: 0.09, amplitude: 0.18, decayRate: 30.0)
    }

    func playReflexGo() {
        guard isEnabled else { return }
        playSynthesizedTone(frequency: 880.0, harmonicFrequency: 1320.0, duration: 0.12, amplitude: 0.22, decayRate: 24.0)
    }

    func playRitualChime() {
        guard isEnabled else { return }
        ensureEngineStarted()
        if let buffer = completeBuffer {
            scheduleSFX(buffer)
        } else {
            playSynthesizedTone(frequency: 587.33, harmonicFrequency: 880.0, duration: 0.48, amplitude: 0.24, decayRate: 6.5)
        }
    }

    private func scheduleSFX(_ buffer: AVAudioPCMBuffer) {
        guard isEngineConfigured else { return }
        sfxPlayer.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !sfxPlayer.isPlaying {
            sfxPlayer.play()
        }
    }

    private func playSynthesizedTone(
        frequency: Double,
        harmonicFrequency: Double,
        duration: Double,
        amplitude: Float,
        decayRate: Double
    ) {
        ensureEngineStarted()
        guard isEngineConfigured,
              let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }

        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channelData = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount

        let attackSamples = max(1, Int(sampleRate * 0.004))
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let attack = i < attackSamples ? (Double(i) / Double(attackSamples)) : 1.0
            let envelope = attack * exp(-decayRate * t)
            let primary = sin(2.0 * Double.pi * frequency * t)
            let harmonic = 0.28 * sin(2.0 * Double.pi * harmonicFrequency * t)
            channelData[i] = Float((primary + harmonic) * envelope) * amplitude
        }

        scheduleSFX(buffer)
    }
}
