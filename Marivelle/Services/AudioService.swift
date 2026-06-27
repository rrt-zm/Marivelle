import Foundation
import AVFoundation

enum SoundEffect {
    case drop
    case splash
    case dock
    case millChime
    case freeChime
    case star
    case soft
}

@MainActor
final class AudioService {
    private let engine = AVAudioEngine()
    private let ambiencePlayer = AVAudioPlayerNode()
    private let effectPlayer = AVAudioPlayerNode()
    private var started = false
    private let sampleRate: Double = 44100
    private var format: AVAudioFormat!

    private var ambienceBuffers: [String: AVAudioPCMBuffer] = [:]
    private var effectBuffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var currentAmbience: String = ""

    var settings = GameSettings()

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        configureSession()
        buildBuffers()
        attachNodes()
    }

    private func configureSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    private func attachNodes() {
        engine.attach(ambiencePlayer)
        engine.attach(effectPlayer)
        engine.connect(ambiencePlayer, to: engine.mainMixerNode, format: format)
        engine.connect(effectPlayer, to: engine.mainMixerNode, format: format)
    }

    private func ensureRunning() {
        guard !started else { return }
        do {
            try engine.start()
            started = true
        } catch {
            started = false
        }
    }

    private func buildBuffers() {
        ambienceBuffers["gulls"] = makeAmbience(seed: 1, brightness: 0.55, withGulls: true)
        ambienceBuffers["rain"] = makeAmbience(seed: 2, brightness: 0.3, withGulls: false)
        ambienceBuffers["night"] = makeAmbience(seed: 3, brightness: 0.18, withGulls: false)

        effectBuffers[.drop] = makeTone(frequencies: [520, 780], duration: 0.16, decay: 16, gain: 0.18)
        effectBuffers[.splash] = makeNoiseBurst(duration: 0.28, gain: 0.22)
        effectBuffers[.dock] = makeTone(frequencies: [392, 523], duration: 0.4, decay: 7, gain: 0.22)
        effectBuffers[.millChime] = makeTone(frequencies: [523, 659, 784], duration: 0.5, decay: 6, gain: 0.2)
        effectBuffers[.freeChime] = makeTone(frequencies: [659, 880, 1047], duration: 0.55, decay: 6, gain: 0.2)
        effectBuffers[.star] = makeTone(frequencies: [784, 988, 1175, 1568], duration: 0.6, decay: 5, gain: 0.2)
        effectBuffers[.soft] = makeTone(frequencies: [330], duration: 0.12, decay: 20, gain: 0.12)
    }

    private func makeAmbience(seed: UInt64, brightness: Double, withGulls: Bool) -> AVAudioPCMBuffer? {
        let seconds = 6.0
        let frameCount = AVAudioFrameCount(seconds * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return nil }
        var rng = Rng(seed: seed)
        var lowpass: Double = 0
        for frame in 0..<Int(frameCount) {
            let t = Double(frame) / sampleRate
            let white = rng.range(-1, 1)
            lowpass += (white - lowpass) * (0.02 + brightness * 0.08)
            var sample = lowpass * 0.35
            let swell = (sin(t * 2 * Double.pi * 0.12) + 1) / 2
            sample *= 0.4 + 0.6 * swell
            if withGulls {
                let gullPhase = (t.truncatingRemainder(dividingBy: 3.0))
                if gullPhase < 0.18 {
                    let g = sin(t * 2 * Double.pi * (1400 + 300 * sin(t * 30))) * exp(-gullPhase * 18)
                    sample += g * 0.05
                }
            }
            let fade = min(1, min(Double(frame), Double(Int(frameCount) - frame)) / (sampleRate * 0.1))
            channel[frame] = Float(sample * fade)
        }
        return buffer
    }

    private func makeTone(frequencies: [Double], duration: Double, decay: Double, gain: Double) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return nil }
        for frame in 0..<Int(frameCount) {
            let t = Double(frame) / sampleRate
            var sample = 0.0
            for (i, freq) in frequencies.enumerated() {
                let stagger = Double(i) * 0.05
                guard t >= stagger else { continue }
                let local = t - stagger
                sample += sin(local * 2 * Double.pi * freq) * exp(-local * decay)
            }
            sample /= Double(max(1, frequencies.count))
            channel[frame] = Float(sample * gain)
        }
        return buffer
    }

    private func makeNoiseBurst(duration: Double, gain: Double) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return nil }
        var rng = Rng(seed: 99)
        var lowpass: Double = 0
        for frame in 0..<Int(frameCount) {
            let t = Double(frame) / sampleRate
            let white = rng.range(-1, 1)
            lowpass += (white - lowpass) * 0.2
            let env = exp(-t * 12)
            channel[frame] = Float(lowpass * env * gain)
        }
        return buffer
    }

    func startAmbience(_ id: String) {
        guard settings.ambienceEnabled else { stopAmbience(); return }
        ensureRunning()
        guard started, let buffer = ambienceBuffers[id] ?? ambienceBuffers["gulls"] else { return }
        if currentAmbience == id && ambiencePlayer.isPlaying { return }
        currentAmbience = id
        ambiencePlayer.stop()
        ambiencePlayer.scheduleBuffer(buffer, at: nil, options: [.loops])
        ambiencePlayer.volume = 0.7
        ambiencePlayer.play()
    }

    func stopAmbience() {
        ambiencePlayer.stop()
        currentAmbience = ""
    }

    func refreshAmbience() {
        if settings.ambienceEnabled {
            if !currentAmbience.isEmpty { startAmbience(currentAmbience) }
        } else {
            stopAmbience()
        }
    }

    func play(_ effect: SoundEffect) {
        guard settings.soundEnabled, let buffer = effectBuffers[effect] else { return }
        ensureRunning()
        guard started else { return }
        effectPlayer.play()
        effectPlayer.scheduleBuffer(buffer, at: nil, options: [.interrupts])
    }
}
