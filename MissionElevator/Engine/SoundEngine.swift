import AVFoundation

/// Tiny chip-tune synthesizer. All effects are pre-rendered square/noise
/// PCM buffers played through a small pool of player nodes.
final class Sound {
    static let shared = Sound()

    enum Effect: CaseIterable {
        case step, shot, enemyShot, hit, die, tick, sign, money, key, door,
             close, zap, dark, light, ding, dice, drink, whisper, clock,
             boom, win, lose, tap, rest, stab
    }

    enum Wave { case square, triangle, noise }

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [Effect: AVAudioPCMBuffer] = [:]
    private var rr = 0
    private var ready = false
    private static let sampleRate: Double = 22050

    var muted = false

    private init() {}

    func warmUp() {
        guard !ready else { return }
        ready = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let format = AVAudioFormat(standardFormatWithSampleRate: Sound.sampleRate, channels: 1)
        for _ in 0..<8 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        engine.mainMixerNode.outputVolume = 0.5
        buildBuffers()
        try? engine.start()
        for p in players { p.play() }
    }

    func play(_ e: Effect) {
        guard ready, !muted, engine.isRunning, let b = buffers[e], !players.isEmpty else { return }
        let p = players[rr % players.count]
        rr += 1
        p.scheduleBuffer(b, at: nil, options: [], completionHandler: nil)
    }

    // MARK: - Synthesis

    private struct Note {
        var freq: Double      // 0 = rest
        var dur: Double
        var vol: Double = 0.6
        var wave: Wave = .square
        var slide: Double = 0 // freq multiplier per second (glissando)
    }

    private func render(_ notes: [Note]) -> AVAudioPCMBuffer? {
        let sr = Sound.sampleRate
        let total = notes.reduce(0.0) { $0 + $1.dur }
        let frames = AVAudioFrameCount(max(1, Int(total * sr)))
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1),
              let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frames) else { return nil }
        buf.frameLength = frames
        guard let data = buf.floatChannelData?[0] else { return nil }
        var idx = 0
        var seed: UInt32 = 0x1234ABCD
        for n in notes {
            let count = Int(n.dur * sr)
            var phase = 0.0
            var f = n.freq
            for i in 0..<count {
                guard idx < Int(frames) else { break }
                let t = Double(i) / sr
                // envelope: fast attack, exponential-ish decay
                let attack = min(1.0, t / 0.008)
                let decay = max(0.0, 1.0 - t / n.dur)
                let env = attack * decay * n.vol
                var s = 0.0
                if n.freq > 0 {
                    if n.slide != 0 { f = n.freq * pow(2, n.slide * t) }
                    phase += f / sr
                    let ph = phase - floor(phase)
                    switch n.wave {
                    case .square: s = ph < 0.5 ? 1.0 : -1.0
                    case .triangle: s = ph < 0.5 ? (4 * ph - 1) : (3 - 4 * ph)
                    case .noise:
                        seed = seed &* 1664525 &+ 1013904223
                        s = Double(seed % 20001) / 10000.0 - 1.0
                    }
                } else if n.wave == .noise {
                    seed = seed &* 1664525 &+ 1013904223
                    s = Double(seed % 20001) / 10000.0 - 1.0
                }
                data[idx] = Float(s * env * 0.5)
                idx += 1
            }
        }
        return buf
    }

    private func buildBuffers() {
        func put(_ e: Effect, _ notes: [Note]) { buffers[e] = render(notes) }

        put(.step, [Note(freq: 190, dur: 0.03, vol: 0.18)])
        put(.shot, [Note(freq: 900, dur: 0.10, vol: 0.55, wave: .noise, slide: -6)])
        put(.enemyShot, [Note(freq: 600, dur: 0.10, vol: 0.45, wave: .noise, slide: -5)])
        put(.hit, [Note(freq: 300, dur: 0.08, vol: 0.5, slide: -8),
                   Note(freq: 150, dur: 0.15, vol: 0.5, wave: .noise, slide: -4)])
        put(.die, [Note(freq: 400, dur: 0.5, vol: 0.55, slide: -4),
                   Note(freq: 100, dur: 0.3, vol: 0.4, wave: .noise)])
        put(.tick, [Note(freq: 1400, dur: 0.015, vol: 0.15)])
        put(.sign, [Note(freq: 523, dur: 0.09), Note(freq: 659, dur: 0.09),
                    Note(freq: 784, dur: 0.09), Note(freq: 1046, dur: 0.2)])
        put(.money, [Note(freq: 988, dur: 0.06), Note(freq: 1319, dur: 0.06),
                     Note(freq: 988, dur: 0.06), Note(freq: 1319, dur: 0.12)])
        put(.key, [Note(freq: 784, dur: 0.08), Note(freq: 988, dur: 0.08),
                   Note(freq: 1175, dur: 0.08), Note(freq: 1568, dur: 0.25)])
        put(.door, [Note(freq: 120, dur: 0.12, vol: 0.4, slide: 3)])
        put(.close, [Note(freq: 240, dur: 0.1, vol: 0.4, slide: -3)])
        put(.zap, [Note(freq: 60, dur: 0.45, vol: 0.65, wave: .noise),
                   Note(freq: 2000, dur: 0.2, vol: 0.5, slide: -10)])
        put(.dark, [Note(freq: 700, dur: 0.35, vol: 0.4, slide: -5)])
        put(.light, [Note(freq: 300, dur: 0.3, vol: 0.4, slide: 4)])
        put(.ding, [Note(freq: 1568, dur: 0.35, vol: 0.35, wave: .triangle)])
        put(.dice, [Note(freq: 300, dur: 0.04, vol: 0.3), Note(freq: 0, dur: 0.03),
                    Note(freq: 340, dur: 0.04, vol: 0.3), Note(freq: 0, dur: 0.03),
                    Note(freq: 280, dur: 0.04, vol: 0.3)])
        put(.drink, [Note(freq: 400, dur: 0.08, vol: 0.35, slide: 6),
                     Note(freq: 500, dur: 0.08, vol: 0.35, slide: 6),
                     Note(freq: 650, dur: 0.14, vol: 0.35, slide: 5)])
        put(.whisper, [Note(freq: 1200, dur: 0.05, vol: 0.12, wave: .noise),
                       Note(freq: 900, dur: 0.05, vol: 0.12, wave: .noise),
                       Note(freq: 1100, dur: 0.1, vol: 0.12, wave: .noise)])
        put(.tap, [Note(freq: 800, dur: 0.04, vol: 0.25)])
        put(.rest, [Note(freq: 392, dur: 0.15, vol: 0.3, wave: .triangle),
                    Note(freq: 330, dur: 0.3, vol: 0.3, wave: .triangle)])
        put(.stab, [Note(freq: 2500, dur: 0.06, vol: 0.5, slide: -14),
                    Note(freq: 200, dur: 0.2, vol: 0.5, wave: .noise, slide: -4)])
        put(.boom, [Note(freq: 80, dur: 1.6, vol: 0.9, wave: .noise, slide: -2),
                    Note(freq: 50, dur: 1.0, vol: 0.6, wave: .noise, slide: -2)])

        // Westminster quarters — "each long case clock plays the same melody"
        let e4 = 329.63, fs4 = 369.99, gs4 = 415.30, b3 = 246.94
        var chime: [Note] = []
        let phrases: [[Double]] = [
            [gs4, fs4, e4, b3],
            [e4, gs4, fs4, b3],
            [e4, fs4, gs4, e4],
            [gs4, e4, fs4, b3],
        ]
        for ph in phrases {
            for f in ph { chime.append(Note(freq: f, dur: 0.42, vol: 0.4, wave: .triangle)) }
            chime.append(Note(freq: 0, dur: 0.2))
        }
        put(.clock, chime)

        // Victory fanfare
        put(.win, [Note(freq: 523, dur: 0.14), Note(freq: 659, dur: 0.14),
                   Note(freq: 784, dur: 0.14), Note(freq: 1046, dur: 0.3),
                   Note(freq: 784, dur: 0.14), Note(freq: 1046, dur: 0.55)])
        put(.lose, [Note(freq: 392, dur: 0.3, vol: 0.5), Note(freq: 370, dur: 0.3, vol: 0.5),
                    Note(freq: 349, dur: 0.3, vol: 0.5), Note(freq: 330, dur: 0.7, vol: 0.5)])
    }
}
