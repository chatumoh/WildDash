import Foundation
import AVFoundation

enum SoundEffect {
    case uiTap
    case laneSwitch
    case jump
    case slide
    case acorn
    case speedRing
    case powerup
    case shieldBreak
    case hit
    case smash
    case ability
    case nearMiss
    case biomeFanfare
    case gameOver
}

final class AudioManager {
    static let shared = AudioManager()

    var isEnabled: Bool = true

    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let sampleRate: Double = 44100
    private var format: AVAudioFormat?
    private var buffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var isEngineReady = false

    private init() {
        setupAudioEngine()
    }

    private func setupAudioEngine() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Ambient audio setup is best-effort on Simulator or locked devices.
        }

        guard let audioFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
            return
        }
        format = audioFormat

        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: audioFormat)
        engine.mainMixerNode.outputVolume = 0.55

        buildBuffers()

        do {
            try engine.start()
            playerNode.play()
            isEngineReady = true
        } catch {
            isEngineReady = false
        }
    }

    func play(_ effect: SoundEffect) {
        guard isEnabled, isEngineReady, let buffer = buffers[effect] else { return }
        if !engine.isRunning {
            try? engine.start()
            playerNode.play()
        }
        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
    }

    private func buildBuffers() {
        buffers[.uiTap] = makeTone(startFreq: 520, endFreq: 760, duration: 0.06, volume: 0.22, wave: .sine)
        buffers[.laneSwitch] = makeTone(startFreq: 260, endFreq: 420, duration: 0.08, volume: 0.20, wave: .triangle)
        buffers[.jump] = makeTone(startFreq: 280, endFreq: 690, duration: 0.16, volume: 0.28, wave: .sine)
        buffers[.slide] = makeNoiseSweep(startFreq: 340, endFreq: 140, duration: 0.18, volume: 0.22)
        buffers[.acorn] = makeDualTone(freq1: 880, freq2: 1320, duration: 0.11, volume: 0.24)
        buffers[.speedRing] = makeArpeggio(freqs: [587, 784, 1046, 1318], step: 0.055, volume: 0.28)
        buffers[.powerup] = makeArpeggio(freqs: [440, 554, 659, 880], step: 0.07, volume: 0.28)
        buffers[.shieldBreak] = makeTone(startFreq: 620, endFreq: 160, duration: 0.24, volume: 0.34, wave: .saw)
        buffers[.hit] = makeNoiseSweep(startFreq: 180, endFreq: 55, duration: 0.26, volume: 0.42)
        buffers[.smash] = makeNoiseSweep(startFreq: 260, endFreq: 75, duration: 0.20, volume: 0.36)
        buffers[.ability] = makeArpeggio(freqs: [523, 659, 784, 1046], step: 0.06, volume: 0.32)
        buffers[.nearMiss] = makeTone(startFreq: 660, endFreq: 990, duration: 0.12, volume: 0.18, wave: .triangle)
        buffers[.biomeFanfare] = makeArpeggio(freqs: [523, 659, 784, 988, 1046], step: 0.085, volume: 0.30)
        buffers[.gameOver] = makeArpeggio(freqs: [440, 392, 349, 261], step: 0.13, volume: 0.32)
    }

    private enum WaveType {
        case sine, triangle, saw
    }

    private func makeTone(startFreq: Double, endFreq: Double, duration: Double, volume: Float, wave: WaveType) -> AVAudioPCMBuffer? {
        guard let format = format else { return nil }
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase: Double = 0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += (2.0 * Double.pi * freq) / sampleRate
            let envelope = Float(sin(Double.pi * min(1.0, t * 8.0)) * pow(1.0 - t, 1.35))
            let sample: Float
            switch wave {
            case .sine:
                sample = Float(sin(phase))
            case .triangle:
                let p = (phase / (2.0 * Double.pi)).truncatingRemainder(dividingBy: 1.0)
                sample = Float(2.0 * abs(2.0 * p - 1.0) - 1.0)
            case .saw:
                let p = (phase / (2.0 * Double.pi)).truncatingRemainder(dividingBy: 1.0)
                sample = Float(2.0 * p - 1.0)
            }
            data[i] = sample * volume * envelope
        }
        return buffer
    }

    private func makeDualTone(freq1: Double, freq2: Double, duration: Double, volume: Float) -> AVAudioPCMBuffer? {
        guard let format = format else { return nil }
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = t < 0.45 ? freq1 : freq2
            let envelope = Float(pow(1.0 - t, 1.2))
            data[i] = Float(sin(2.0 * Double.pi * freq * Double(i) / sampleRate)) * volume * envelope
        }
        return buffer
    }

    private func makeArpeggio(freqs: [Double], step: Double, volume: Float) -> AVAudioPCMBuffer? {
        guard let format = format else { return nil }
        let totalDuration = Double(freqs.count) * step + 0.08
        let frameCount = AVAudioFrameCount(totalDuration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase: Double = 0
        for i in 0..<Int(frameCount) {
            let time = Double(i) / sampleRate
            let idx = min(freqs.count - 1, Int(time / step))
            let localT = min(1.0, (time - Double(idx) * step) / max(0.01, step))
            let freq = freqs[idx]
            phase += (2.0 * Double.pi * freq) / sampleRate
            let envelope = Float(min(1.0, localT * 12.0) * pow(1.0 - localT * 0.65, 1.3))
            data[i] = Float(sin(phase)) * volume * envelope
        }
        return buffer
    }

    private func makeNoiseSweep(startFreq: Double, endFreq: Double, duration: Double, volume: Float) -> AVAudioPCMBuffer? {
        guard let format = format else { return nil }
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase: Double = 0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += (2.0 * Double.pi * freq) / sampleRate
            let noise = Float.random(in: -0.6...0.6)
            let body = Float(sin(phase)) * 0.65
            let envelope = Float(pow(1.0 - t, 1.6))
            data[i] = (body + noise * 0.55) * volume * envelope
        }
        return buffer
    }
}
