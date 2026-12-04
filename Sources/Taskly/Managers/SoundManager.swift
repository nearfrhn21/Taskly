import AppKit
import Foundation

public final class SoundManager: NSObject, NSSoundDelegate {
    public static let shared = SoundManager()

    private enum SoundCue: Hashable {
        case taskComplete
        case notesCopy
        case timerFinish
    }

    private struct CacheKey: Hashable {
        let theme: AppTheme
        let cue: SoundCue
    }

    private let sampleRate: Double = 44_100
    private var wavCache: [CacheKey: Data] = [:]
    private var activeSounds: [NSSound] = []

    private override init() {
        super.init()
    }

    // MARK: - Public Cues
    public func playTaskComplete() {
        guard AppState.shared.soundOnTaskComplete else { return }
        play(.taskComplete, for: AppState.shared.theme)
    }

    public func playNotesCopy() {
        guard AppState.shared.soundOnNotesCopy else { return }
        play(.notesCopy, for: AppState.shared.theme)
    }

    public func playTimerFinish() {
        guard AppState.shared.soundOnTimerFinish else { return }
        play(.timerFinish, for: AppState.shared.theme)
    }

    /// Subtle signature chime when selecting a theme in Settings (respects user sound toggles)
    public func playThemePreview(for theme: AppTheme) {
        let anySoundEnabled = AppState.shared.soundOnTaskComplete
            || AppState.shared.soundOnNotesCopy
            || AppState.shared.soundOnTimerFinish
        guard anySoundEnabled else { return }
        play(.taskComplete, for: theme)
    }

    // MARK: - Playback
    private func play(_ cue: SoundCue, for theme: AppTheme) {
        if theme == .dark {
            // Preserve the classic crisp macOS sounds for the default Dark theme
            let name: String
            switch cue {
            case .taskComplete: name = "Pop"
            case .notesCopy: name = "Tink"
            case .timerFinish: name = "Glass"
            }
            NSSound(named: name)?.play()
            return
        }

        let key = CacheKey(theme: theme, cue: cue)
        let wavData: Data
        if let cached = wavCache[key] {
            wavData = cached
        } else {
            wavData = synthesizeWAV(for: theme, cue: cue)
            wavCache[key] = wavData
        }

        guard let sound = NSSound(data: wavData) else { return }
        sound.delegate = self
        activeSounds.append(sound)
        sound.play()
    }

    public func sound(_ sound: NSSound, didFinishPlaying flag: Bool) {
        activeSounds.removeAll { $0 === sound }
    }

    // MARK: - Theme Sound Profiles
    private enum Waveform {
        case sine
        case triangle
        case warmBrass   // band-limited soft sawtooth harmonics
        case bell        // crystalline inharmonic partials
        case kalimba     // warm wooden fundamental + 2nd/3rd soft overtones
        case retroSynth  // punchy softened square/triangle hybrid
    }

    private struct Note {
        let start: Double
        let duration: Double
        let freqStart: Double
        let freqEnd: Double
        let amplitude: Double
        let attack: Double
        let decay: Double
        let waveform: Waveform
        let detuneCents: Double

        init(
            start: Double,
            duration: Double,
            freq: Double,
            freqEnd: Double? = nil,
            amplitude: Double = 0.25,
            attack: Double = 0.006,
            decay: Double = 5.5,
            waveform: Waveform = .sine,
            detuneCents: Double = 0
        ) {
            self.start = start
            self.duration = duration
            self.freqStart = freq
            self.freqEnd = freqEnd ?? freq
            self.amplitude = amplitude
            self.attack = attack
            self.decay = decay
            self.waveform = waveform
            self.detuneCents = detuneCents
        }
    }

    private func notes(for theme: AppTheme, cue: SoundCue) -> (totalDuration: Double, masterGain: Double, notes: [Note]) {
        switch (theme, cue) {

        // MARK: Light — Airy ceramic marimba & sunlit bell
        case (.light, .taskComplete):
            return (0.20, 0.34, [
                Note(start: 0.000, duration: 0.11, freq: 783.99, amplitude: 0.48, attack: 0.004, decay: 18.0, waveform: .kalimba), // G5
                Note(start: 0.042, duration: 0.15, freq: 1046.50, amplitude: 0.52, attack: 0.004, decay: 14.0, waveform: .kalimba) // C6
            ])
        case (.light, .notesCopy):
            return (0.12, 0.28, [
                Note(start: 0.000, duration: 0.11, freq: 1318.51, freqEnd: 1396.91, amplitude: 0.55, attack: 0.003, decay: 26.0, waveform: .bell) // E6
            ])
        case (.light, .timerFinish):
            return (0.85, 0.34, [
                Note(start: 0.00, duration: 0.35, freq: 523.25, amplitude: 0.42, attack: 0.006, decay: 7.5, waveform: .bell),   // C5
                Note(start: 0.09, duration: 0.38, freq: 659.25, amplitude: 0.44, attack: 0.006, decay: 7.0, waveform: .bell),   // E5
                Note(start: 0.18, duration: 0.42, freq: 783.99, amplitude: 0.46, attack: 0.006, decay: 6.5, waveform: .bell),   // G5
                Note(start: 0.28, duration: 0.55, freq: 1046.50, amplitude: 0.52, attack: 0.008, decay: 4.5, waveform: .bell)   // C6
            ])

        // MARK: Batman — Gotham Nocturne stealth sub, Batcomputer sonar & dark brass
        case (.batman, .taskComplete):
            return (0.26, 0.40, [
                // Tactile armored sub-thud + low D-A fifth
                Note(start: 0.000, duration: 0.16, freq: 146.83, freqEnd: 110.00, amplitude: 0.65, attack: 0.004, decay: 15.0, waveform: .sine),
                Note(start: 0.000, duration: 0.09, freq: 293.66, amplitude: 0.34, attack: 0.003, decay: 24.0, waveform: .warmBrass), // D4
                Note(start: 0.055, duration: 0.18, freq: 220.00, amplitude: 0.44, attack: 0.008, decay: 11.0, waveform: .warmBrass)  // A3
            ])
        case (.batman, .notesCopy):
            return (0.14, 0.30, [
                // Crisp Batcomputer sonar ping
                Note(start: 0.000, duration: 0.12, freq: 739.99, amplitude: 0.42, attack: 0.003, decay: 22.0, waveform: .sine),      // F#5
                Note(start: 0.000, duration: 0.10, freq: 146.83, amplitude: 0.28, attack: 0.004, decay: 20.0, waveform: .triangle)   // D3 undertone
            ])
        case (.batman, .timerFinish):
            return (0.98, 0.38, [
                // Dark Gotham D-minor brass swell (D2 sub + D3 -> F3 -> A3)
                Note(start: 0.00, duration: 0.92, freq: 73.42, amplitude: 0.55, attack: 0.06, decay: 2.2, waveform: .sine),           // D2 sub
                Note(start: 0.00, duration: 0.45, freq: 146.83, amplitude: 0.42, attack: 0.03, decay: 4.0, waveform: .warmBrass, detuneCents: -5),
                Note(start: 0.16, duration: 0.50, freq: 174.61, amplitude: 0.40, attack: 0.03, decay: 3.8, waveform: .warmBrass, detuneCents: 4),  // F3
                Note(start: 0.34, duration: 0.62, freq: 220.00, amplitude: 0.48, attack: 0.04, decay: 3.0, waveform: .warmBrass, detuneCents: 0),  // A3
                Note(start: 0.34, duration: 0.58, freq: 440.00, amplitude: 0.22, attack: 0.04, decay: 4.5, waveform: .bell)                        // A4 glint
            ])

        // MARK: Jujutsu Kaisen — Cursed energy shimmer & Domain Expansion glass resonance
        case (.jujutsuKaisen, .taskComplete):
            return (0.25, 0.34, [
                // Shimmering cursed-energy pulse with dual detuned voices
                Note(start: 0.000, duration: 0.14, freq: 493.88, freqEnd: 587.33, amplitude: 0.42, attack: 0.006, decay: 14.0, waveform: .bell, detuneCents: -9),
                Note(start: 0.000, duration: 0.14, freq: 493.88, freqEnd: 587.33, amplitude: 0.36, attack: 0.006, decay: 14.0, waveform: .sine, detuneCents: 9),
                Note(start: 0.055, duration: 0.19, freq: 739.99, amplitude: 0.48, attack: 0.005, decay: 11.0, waveform: .bell) // F#5
            ])
        case (.jujutsuKaisen, .notesCopy):
            return (0.16, 0.28, [
                // Crystalline barrier-seal ping
                Note(start: 0.000, duration: 0.14, freq: 1244.51, amplitude: 0.45, attack: 0.003, decay: 19.0, waveform: .bell, detuneCents: -6), // D#6
                Note(start: 0.015, duration: 0.13, freq: 1864.66, amplitude: 0.24, attack: 0.004, decay: 22.0, waveform: .sine, detuneCents: 6)  // A#6
            ])
        case (.jujutsuKaisen, .timerFinish):
            return (1.02, 0.36, [
                // Domain Expansion: Unlimited Void sub bloom + Hollow Purple glass chord
                Note(start: 0.00, duration: 0.96, freq: 69.30, freqEnd: 65.41, amplitude: 0.56, attack: 0.08, decay: 2.0, waveform: .sine),       // C#2 void
                Note(start: 0.08, duration: 0.72, freq: 554.37, amplitude: 0.36, attack: 0.02, decay: 3.4, waveform: .bell, detuneCents: -8),     // C#5
                Note(start: 0.16, duration: 0.72, freq: 830.61, amplitude: 0.36, attack: 0.02, decay: 3.4, waveform: .bell, detuneCents: 7),      // G#5
                Note(start: 0.25, duration: 0.70, freq: 1244.51, amplitude: 0.34, attack: 0.02, decay: 3.8, waveform: .bell, detuneCents: -5),    // D#6
                Note(start: 0.34, duration: 0.64, freq: 1396.91, amplitude: 0.28, attack: 0.02, decay: 4.2, waveform: .bell, detuneCents: 9)      // F6
            ])

        // MARK: Spider-Verse — Comic web-zip, retro glitch blip & energetic synthwave stab
        case (.spiderVerse, .taskComplete):
            return (0.20, 0.34, [
                // Snappy upward web-zip glide + punchy synth pop
                Note(start: 0.000, duration: 0.085, freq: 329.63, freqEnd: 659.25, amplitude: 0.50, attack: 0.003, decay: 18.0, waveform: .retroSynth),
                Note(start: 0.055, duration: 0.135, freq: 987.77, amplitude: 0.44, attack: 0.003, decay: 17.0, waveform: .retroSynth) // B5
            ])
        case (.spiderVerse, .notesCopy):
            return (0.14, 0.30, [
                // Crisp comic-glitch chromatic double-blip
                Note(start: 0.000, duration: 0.055, freq: 880.00, amplitude: 0.46, attack: 0.002, decay: 30.0, waveform: .retroSynth), // A5
                Note(start: 0.048, duration: 0.085, freq: 1108.73, amplitude: 0.48, attack: 0.002, decay: 24.0, waveform: .retroSynth) // C#6
            ])
        case (.spiderVerse, .timerFinish):
            return (0.82, 0.35, [
                // Punchy sub kick + synthwave arpeggio cascade
                Note(start: 0.00, duration: 0.16, freq: 130.0, freqEnd: 52.0, amplitude: 0.64, attack: 0.003, decay: 16.0, waveform: .sine),
                Note(start: 0.02, duration: 0.24, freq: 369.99, amplitude: 0.38, attack: 0.004, decay: 9.0, waveform: .retroSynth), // F#4
                Note(start: 0.09, duration: 0.26, freq: 440.00, amplitude: 0.40, attack: 0.004, decay: 8.5, waveform: .retroSynth), // A4
                Note(start: 0.16, duration: 0.28, freq: 554.37, amplitude: 0.42, attack: 0.004, decay: 8.0, waveform: .retroSynth), // C#5
                Note(start: 0.24, duration: 0.34, freq: 659.25, amplitude: 0.44, attack: 0.004, decay: 7.0, waveform: .retroSynth), // E5
                Note(start: 0.32, duration: 0.48, freq: 880.00, amplitude: 0.46, attack: 0.005, decay: 5.0, waveform: .retroSynth, detuneCents: 6) // A5
            ])

        // MARK: Barbie — Bubbly Dreamhouse celesta & sparkling pink glockenspiel
        case (.barbie, .taskComplete):
            return (0.22, 0.33, [
                // Bubbly bright sparkle pop
                Note(start: 0.000, duration: 0.11, freq: 1046.50, amplitude: 0.44, attack: 0.003, decay: 20.0, waveform: .bell), // C6
                Note(start: 0.040, duration: 0.12, freq: 1318.51, amplitude: 0.46, attack: 0.003, decay: 18.0, waveform: .bell), // E6
                Note(start: 0.082, duration: 0.14, freq: 1567.98, amplitude: 0.48, attack: 0.003, decay: 16.0, waveform: .bell)  // G6
            ])
        case (.barbie, .notesCopy):
            return (0.12, 0.27, [
                // Tiny glossy sparkle wink
                Note(start: 0.000, duration: 0.10, freq: 1975.53, freqEnd: 2093.00, amplitude: 0.46, attack: 0.002, decay: 28.0, waveform: .bell) // B6 -> C7
            ])
        case (.barbie, .timerFinish):
            return (0.86, 0.33, [
                // Sparkling Dreamhouse harp/celesta fanfare (F major 7 sparkle)
                Note(start: 0.00, duration: 0.34, freq: 698.46, amplitude: 0.38, attack: 0.004, decay: 8.5, waveform: .bell),  // F5
                Note(start: 0.07, duration: 0.36, freq: 880.00, amplitude: 0.40, attack: 0.004, decay: 8.0, waveform: .bell),  // A5
                Note(start: 0.14, duration: 0.38, freq: 1046.50, amplitude: 0.42, attack: 0.004, decay: 7.5, waveform: .bell), // C6
                Note(start: 0.21, duration: 0.44, freq: 1318.51, amplitude: 0.42, attack: 0.004, decay: 6.5, waveform: .bell), // E6
                Note(start: 0.29, duration: 0.54, freq: 1396.91, amplitude: 0.48, attack: 0.005, decay: 4.8, waveform: .bell, detuneCents: 4) // F6
            ])

        // MARK: Tulip — Organic spring kalimba, botanical dewdrop & warm harp breeze
        case (.tulip, .taskComplete):
            return (0.23, 0.35, [
                // Warm wooden kalimba fifth pluck (A4 -> D5)
                Note(start: 0.000, duration: 0.14, freq: 440.00, amplitude: 0.50, attack: 0.005, decay: 15.0, waveform: .kalimba), // A4
                Note(start: 0.052, duration: 0.17, freq: 587.33, amplitude: 0.52, attack: 0.005, decay: 12.0, waveform: .kalimba)  // D5
            ])
        case (.tulip, .notesCopy):
            return (0.14, 0.30, [
                // Gentle water-drop bloom (subtle upward pitch bend like a raindrop)
                Note(start: 0.000, duration: 0.12, freq: 660.00, freqEnd: 880.00, amplitude: 0.52, attack: 0.005, decay: 22.0, waveform: .sine)
            ])
        case (.tulip, .timerFinish):
            return (0.94, 0.35, [
                // Warm spring garden harp/kalimba major-7th breeze (D5 F#5 A5 C#6 D6)
                Note(start: 0.00, duration: 0.42, freq: 587.33, amplitude: 0.42, attack: 0.008, decay: 6.2, waveform: .kalimba), // D5
                Note(start: 0.10, duration: 0.44, freq: 739.99, amplitude: 0.42, attack: 0.008, decay: 6.0, waveform: .kalimba), // F#5
                Note(start: 0.20, duration: 0.46, freq: 880.00, amplitude: 0.44, attack: 0.008, decay: 5.8, waveform: .kalimba), // A5
                Note(start: 0.30, duration: 0.50, freq: 1108.73, amplitude: 0.40, attack: 0.008, decay: 5.2, waveform: .kalimba), // C#6
                Note(start: 0.41, duration: 0.52, freq: 1174.66, amplitude: 0.48, attack: 0.010, decay: 4.2, waveform: .kalimba)  // D6
            ])

        case (.dark, _):
            return (0.1, 0.0, [])
        }
    }

    // MARK: - Pure-Swift PCM WAV Synthesizer
    private func synthesizeWAV(for theme: AppTheme, cue: SoundCue) -> Data {
        let spec = notes(for: theme, cue: cue)
        let frameCount = max(1, Int(spec.totalDuration * sampleRate))
        var mix = [Double](repeating: 0.0, count: frameCount)

        for note in spec.notes {
            let startIdx = max(0, Int(note.start * sampleRate))
            let noteFrames = Int(note.duration * sampleRate)
            let endIdx = min(frameCount, startIdx + noteFrames)
            guard endIdx > startIdx else { continue }

            let detuneMultiplier = pow(2.0, note.detuneCents / 1200.0)
            let f0 = note.freqStart * detuneMultiplier
            let f1 = note.freqEnd * detuneMultiplier
            var phase: Double = 0.0
            let twoPi = 2.0 * Double.pi

            for i in startIdx..<endIdx {
                let localSample = i - startIdx
                let t = Double(localSample) / sampleRate
                let progress = min(1.0, t / max(0.001, note.duration))

                // Smooth exponential frequency glide when freqStart != freqEnd
                let freq = f0 + (f1 - f0) * (1.0 - pow(1.0 - progress, 2.0))
                phase += (twoPi * freq) / sampleRate

                // Smooth anti-click attack + exponential decay + gentle tail fade-out
                let attackEnv = min(1.0, t / max(0.001, note.attack))
                let decayEnv = exp(-note.decay * t)
                let tailFade = progress > 0.85 ? max(0.0, (1.0 - progress) / 0.15) : 1.0
                let env = attackEnv * decayEnv * tailFade

                let sampleVal = oscillatorSample(phase: phase, waveform: note.waveform, t: t)
                mix[i] += sampleVal * env * note.amplitude
            }
        }

        // Convert to 16-bit PCM with soft tanh limiter to guarantee zero digital clipping
        var pcm = Data(capacity: 44 + frameCount * 2)
        appendWAVHeader(to: &pcm, dataSize: UInt32(frameCount * 2))

        for sample in mix {
            let limited = tanh(sample * spec.masterGain * 1.4)
            let clamped = max(-1.0, min(1.0, limited))
            var int16Sample = Int16(clamped * 32767.0).littleEndian
            withUnsafeBytes(of: &int16Sample) { pcm.append(contentsOf: $0) }
        }

        return pcm
    }

    private func oscillatorSample(phase: Double, waveform: Waveform, t: Double) -> Double {
        switch waveform {
        case .sine:
            return sin(phase)

        case .triangle:
            return (2.0 / Double.pi) * asin(sin(phase))

        case .warmBrass:
            // Soft band-limited brass harmonics (warm low-mid presence, no harsh buzz)
            let h1 = sin(phase) * 0.62
            let h2 = sin(phase * 2.0) * 0.28 * exp(-3.5 * t)
            let h3 = sin(phase * 3.0) * 0.15 * exp(-5.5 * t)
            let h4 = sin(phase * 4.0) * 0.07 * exp(-8.0 * t)
            return h1 + h2 + h3 + h4

        case .bell:
            // Crystalline celesta / glass bell with shimmering upper partials
            let h1 = sin(phase) * 0.68
            let h2 = sin(phase * 2.0) * 0.20 * exp(-7.0 * t)
            let h3 = sin(phase * 3.01) * 0.10 * exp(-12.0 * t)
            let h4 = sin(phase * 4.98) * 0.04 * exp(-18.0 * t)
            return h1 + h2 + h3 + h4

        case .kalimba:
            // Organic wooden kalimba / acoustic pluck (pure body + quick woody transient)
            let h1 = sin(phase) * 0.74
            let h2 = sin(phase * 2.0) * 0.18 * exp(-14.0 * t)
            let h3 = sin(phase * 3.0) * 0.08 * exp(-24.0 * t)
            return h1 + h2 + h3

        case .retroSynth:
            // Crisp comic-book synth: punchy odd harmonics, smoothly rolled off
            let h1 = sin(phase) * 0.66
            let h3 = sin(phase * 3.0) * 0.22 * exp(-8.0 * t)
            let h5 = sin(phase * 5.0) * 0.09 * exp(-15.0 * t)
            return h1 + h3 + h5
        }
    }

    private func appendWAVHeader(to data: inout Data, dataSize: UInt32) {
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let sr = UInt32(sampleRate)
        let byteRate = sr * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign = numChannels * (bitsPerSample / 8)
        let chunkSize = 36 + dataSize

        func appendASCII(_ str: String) {
            data.append(contentsOf: str.utf8)
        }
        func appendUInt32(_ val: UInt32) {
            var le = val.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        func appendUInt16(_ val: UInt16) {
            var le = val.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        appendASCII("RIFF")
        appendUInt32(chunkSize)
        appendASCII("WAVE")
        appendASCII("fmt ")
        appendUInt32(16)           // PCM fmt chunk size
        appendUInt16(1)            // PCM audio format
        appendUInt16(numChannels)
        appendUInt32(sr)
        appendUInt32(byteRate)
        appendUInt16(blockAlign)
        appendUInt16(bitsPerSample)
        appendASCII("data")
        appendUInt32(dataSize)
    }
}
