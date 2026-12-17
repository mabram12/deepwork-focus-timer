import Foundation
import AVFoundation

/// Plays procedurally generated ambient sound. Every sound is synthesised in
/// real time, so the app ships no audio files and has no licensing concerns.
final class SoundEngine: ObservableObject {
    @Published var sound: AmbientSound {
        didSet {
            UserDefaults.standard.set(sound.rawValue, forKey: "ambientSound")
            generator.requestedKind = sound
            updatePlayback()
        }
    }
    @Published var volume: Double {
        didSet {
            UserDefaults.standard.set(volume, forKey: "ambientVolume")
            generator.volume = Float(volume)
        }
    }
    /// When true, sound only plays while the timer is running.
    @Published var followTimer: Bool {
        didSet {
            UserDefaults.standard.set(followTimer, forKey: "ambientFollowTimer")
            updatePlayback()
        }
    }
    var timerActive = false { didSet { updatePlayback() } }

    private let engine = AVAudioEngine()
    private let generator = NoiseGenerator()
    private var sourceNode: AVAudioSourceNode?
    private var isConfigured = false

    init() {
        let d = UserDefaults.standard
        d.register(defaults: ["ambientSound": AmbientSound.off.rawValue, "ambientVolume": 0.6, "ambientFollowTimer": true])
        sound = AmbientSound(rawValue: d.string(forKey: "ambientSound") ?? "") ?? .off
        volume = d.double(forKey: "ambientVolume")
        followTimer = d.bool(forKey: "ambientFollowTimer")
        generator.requestedKind = sound
        generator.volume = Float(volume)
    }

    /// Lets the user audition a sound from the picker even when the timer is idle.
    func preview() {
        guard sound != .off else { return }
        startEngine()
    }

    func stopPreview() { updatePlayback() }

    private var shouldPlay: Bool {
        sound != .off && (!followTimer || timerActive)
    }

    private func updatePlayback() {
        if shouldPlay {
            startEngine()
        } else if engine.isRunning {
            engine.pause()
        }
    }

    private func configure() {
        guard !isConfigured else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])

        var sampleRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        if sampleRate <= 0 { sampleRate = 44_100 }
        generator.sampleRate = sampleRate
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return }

        let gen = generator
        let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let leftRaw = buffers[0].mData else { return noErr }
            let left = leftRaw.assumingMemoryBound(to: Float.self)
            let right = buffers.count > 1 ? buffers[1].mData?.assumingMemoryBound(to: Float.self) : nil
            gen.render(frames: Int(frameCount), left: left, right: right)
            return noErr
        }
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        sourceNode = node
        engine.prepare()
        isConfigured = true
    }

    private func startEngine() {
        configure()
        guard !engine.isRunning else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
        } catch {
            print("Audio engine failed to start: \(error)")
        }
    }
}

/// Real-time sample generator. Avoids allocation and locks in `render`.
final class NoiseGenerator {
    var requestedKind: AmbientSound = .off
    var volume: Float = 0.6
    var sampleRate: Double = 44_100

    private var kind: AmbientSound = .off
    private var gain: Float = 0
    private var seed: UInt32 = 0x9E37_79B9

    // Pink noise filter state (Paul Kellet)
    private var b0: Float = 0, b1: Float = 0, b2: Float = 0, b3: Float = 0, b4: Float = 0, b5: Float = 0, b6: Float = 0
    private var brown: Float = 0
    private var brown2: Float = 0
    private var lowpass: Float = 0
    private var lfoPhase: Double = 0
    private var lfo2Phase: Double = 0.37
    // Rain drops
    private var dropEnv: Float = 0
    private var dropPhase: Double = 0
    private var dropFreq: Double = 2000
    private var dropPan: Float = 0.5
    // Fire crackles
    private var crackleEnv: Float = 0
    private var cracklePan: Float = 0.5
    // Binaural oscillators
    private var phaseL: Double = 0
    private var phaseR: Double = 0

    @inline(__always) private func random() -> Float {
        seed ^= seed << 13
        seed ^= seed >> 17
        seed ^= seed << 5
        return Float(seed) / Float(UInt32.max)
    }

    @inline(__always) private func white() -> Float { random() * 2 - 1 }

    @inline(__always) private func pink(_ w: Float) -> Float {
        b0 = 0.99886 * b0 + w * 0.0555179
        b1 = 0.99332 * b1 + w * 0.0750759
        b2 = 0.96900 * b2 + w * 0.1538520
        b3 = 0.86650 * b3 + w * 0.3104856
        b4 = 0.55000 * b4 + w * 0.5329522
        b5 = -0.7616 * b5 - w * 0.0168980
        let out = b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362
        b6 = w * 0.115926
        return out * 0.11
    }

    @inline(__always) private func brownStep(_ w: Float) -> Float {
        brown = (brown + 0.02 * w) / 1.02
        return brown * 3.5
    }

    private func resetState() {
        b0 = 0; b1 = 0; b2 = 0; b3 = 0; b4 = 0; b5 = 0; b6 = 0
        brown = 0; brown2 = 0; lowpass = 0
        dropEnv = 0; crackleEnv = 0
    }

    func render(frames: Int, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>?) {
        let twoPi = 2.0 * Double.pi
        let sr = sampleRate
        let fading = requestedKind != kind
        let target: Float = (fading || kind == .off) ? 0 : volume

        for i in 0..<frames {
            gain += (target - gain) * 0.0008
            var l: Float = 0
            var r: Float = 0
            let w = white()

            switch kind {
            case .off:
                break
            case .white:
                l = w * 0.3
                r = white() * 0.3
            case .pink:
                let p = pink(w)
                l = p; r = p
            case .brown:
                let b = brownStep(w)
                l = b; r = b
            case .rain:
                let p = pink(w)
                lowpass += (p - lowpass) * 0.15
                let hiss = (p - lowpass) * 1.4 + p * 0.25
                if random() < Float(40.0 / sr) {
                    dropEnv = 0.6 + random() * 0.4
                    dropFreq = 1800 + Double(random()) * 3200
                    dropPan = random()
                }
                dropEnv *= 0.9965
                dropPhase += twoPi * dropFreq / sr
                if dropPhase > twoPi { dropPhase -= twoPi }
                let drop = Float(sin(dropPhase)) * dropEnv * 0.08
                l = hiss + drop * (1 - dropPan)
                r = hiss + drop * dropPan
            case .ocean:
                lfoPhase += twoPi * 0.075 / sr
                lfo2Phase += twoPi * 0.043 / sr
                if lfoPhase > twoPi { lfoPhase -= twoPi }
                if lfo2Phase > twoPi { lfo2Phase -= twoPi }
                let s1 = Float(0.5 + 0.5 * sin(lfoPhase))
                let s2 = Float(0.5 + 0.5 * sin(lfo2Phase))
                let swellL = 0.2 + 0.8 * s1 * s1
                let swellR = 0.2 + 0.8 * (0.6 * s1 + 0.4 * s2) * (0.6 * s1 + 0.4 * s2)
                let b = brownStep(w)
                let p = pink(white())
                lowpass += (p - lowpass) * 0.08
                l = (b * 0.7 + lowpass * 1.2) * swellL
                r = (b * 0.7 + lowpass * 1.2) * swellR
            case .fire:
                brown2 = (brown2 + 0.01 * w) / 1.01
                let rumble = brown2 * 4
                if random() < Float(12.0 / sr) {
                    crackleEnv = 0.5 + random() * 0.5
                    cracklePan = random()
                }
                crackleEnv *= 0.985
                let crackle = white() * crackleEnv * 0.5
                l = rumble + crackle * (1 - cracklePan)
                r = rumble + crackle * cracklePan
            case .binaural:
                // 200 Hz left, 210 Hz right: a 10 Hz alpha-range beat (headphones).
                phaseL += twoPi * 200 / sr
                phaseR += twoPi * 210 / sr
                if phaseL > twoPi { phaseL -= twoPi }
                if phaseR > twoPi { phaseR -= twoPi }
                let bed = pink(w) * 0.15
                l = Float(sin(phaseL)) * 0.22 + bed
                r = Float(sin(phaseR)) * 0.22 + bed
            }

            l = max(-1, min(1, l * gain))
            r = max(-1, min(1, r * gain))
            left[i] = l
            right?[i] = r
        }

        if fading && gain < 0.001 {
            kind = requestedKind
            resetState()
        }
    }
}
