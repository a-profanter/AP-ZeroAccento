// Accento Zero – Aufnahme, Wiedergabe und italienische Frauenstimme
import AVFoundation
import Observation

struct Clip {
    let data: [Float]
    let rate: Double
    let started: Bool
    let dead: Bool
}

enum RecError: LocalizedError {
    case denied, noInput
    var errorDescription: String? {
        switch self {
        case .denied: return "Accesso al microfono negato. Abilitalo in Impostazioni › Accento Zero."
        case .noInput: return "Microfono non disponibile."
        }
    }
}

/// Erkennt Sprechbeginn und -ende, damit die Aufnahme von selbst stoppt.
private struct VAD {
    var maxSec: Double
    var auto: Bool
    var floor: Double? = nil
    var started = false
    var quiet = 0.0
    var total = 0.0
    var n = 0
    var maxAbs: Float = 0

    mutating func feed(_ d: UnsafeBufferPointer<Float>, rate: Double) -> Bool {
        var s = 0.0
        for v in d { s += Double(v * v); let a = abs(v); if a > maxAbs { maxAbs = a } }
        let r = sqrt(s / Double(max(1, d.count)))
        let dur = Double(d.count) / rate
        n += 1; total += dur
        if total > 1.5 && maxAbs < 1e-4 { return true }
        if n <= 3 { floor = min(floor ?? r, r); return false }
        let fl = floor ?? 0
        if auto {
            if !started && r > max(fl * 4, 0.006) { started = true }
            if started { quiet = r < max(fl * 2.5, 0.004) ? quiet + dur : 0; if quiet > 0.6 { return true } }
            if !started && total > 4 { return true }
        }
        return total > maxSec
    }
}

@Observable
final class AudioManager: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    static let shared = AudioManager()

    var isRecording = false
    var isSpeaking = false
    var isPlaying = false

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let synth = AVSpeechSynthesizer()
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var configured = false
    @ObservationIgnored private var cont: CheckedContinuation<Clip, Error>?
    @ObservationIgnored private var samples: [Float] = []
    @ObservationIgnored private var rate: Double = 48000
    @ObservationIgnored private var vad = VAD(maxSec: 3.5, auto: true)
    @ObservationIgnored private let lock = NSLock()

    override init() {
        super.init()
        synth.delegate = self
    }

    /// Eine Audio-Sitzung für alles: Aufnahme und Wiedergabe, Lautsprecher, auch im Lautlos-Modus.
    /// Beim Start im Hintergrund aufrufen: setActive kann den Haupt-Thread blockieren.
    func configure() {
        lock.lock()
        if configured { lock.unlock(); return }
        configured = true
        lock.unlock()
        let s = AVAudioSession.sharedInstance()
        do {
            try s.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP])
            try s.setActive(true)
        } catch {
            print("Audio session: \(error)")
        }
    }

    func configureInBackground() {
        DispatchQueue.global(qos: .userInitiated).async { self.configure() }
    }

    func requestPermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    // MARK: Aufnahme

    func record(maxSec: Double, auto: Bool = true) async throws -> Clip {
        configure()
        guard await requestPermission() else { throw RecError.denied }
        stopSpeaking()
        stopPlayback()
        return try await withCheckedThrowingContinuation { (c: CheckedContinuation<Clip, Error>) in
            DispatchQueue.main.async { self.start(maxSec: maxSec, auto: auto, cont: c) }
        }
    }

    private func start(maxSec: Double, auto: Bool, cont c: CheckedContinuation<Clip, Error>) {
        if cont != nil { c.resume(throwing: RecError.noInput); return }
        let input = engine.inputNode
        let fmt = input.outputFormat(forBus: 0)
        guard fmt.sampleRate > 0, fmt.channelCount > 0 else { c.resume(throwing: RecError.noInput); return }
        lock.lock()
        rate = fmt.sampleRate
        samples = []
        samples.reserveCapacity(Int(fmt.sampleRate * min(maxSec, 10)))
        vad = VAD(maxSec: maxSec, auto: auto)
        lock.unlock()
        cont = c
        input.installTap(onBus: 0, bufferSize: 4096, format: fmt) { [weak self] buf, _ in self?.process(buf) }
        do {
            engine.prepare()
            try engine.start()
            isRecording = true
        } catch {
            input.removeTap(onBus: 0)
            cont = nil
            c.resume(throwing: error)
        }
    }

    private func process(_ buf: AVAudioPCMBuffer) {
        guard let ch = buf.floatChannelData?[0] else { return }
        let p = UnsafeBufferPointer(start: ch, count: Int(buf.frameLength))
        lock.lock()
        samples.append(contentsOf: p)
        let finish = vad.feed(p, rate: rate)
        lock.unlock()
        if finish { DispatchQueue.main.async { self.stopRecording() } }
    }

    func stopRecording() {
        guard let c = cont else { return }
        cont = nil
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRecording = false
        lock.lock()
        let clip = Clip(data: samples, rate: rate, started: vad.started || !vad.auto, dead: vad.maxAbs < 1e-4)
        lock.unlock()
        c.resume(returning: clip)
    }

    // MARK: Wiedergabe

    func play(_ clip: Clip) { play(data: clip.data, rate: clip.rate) }

    func play(data: [Float], rate: Double) {
        guard !isRecording, !data.isEmpty else { return }
        configure()
        stopSpeaking()
        do {
            player = try AVAudioPlayer(data: Self.wav(data, rate: rate))
            player?.delegate = self
            player?.volume = 1
            player?.prepareToPlay()
            isPlaying = player?.play() ?? false
        } catch {
            print("Playback: \(error)")
        }
    }

    /// Gemessenen Abschnitt herausschneiden, lauter machen, dreimal hintereinander
    func playSegment(_ clip: Clip, t0: Double, t1: Double) {
        let a = max(0, Int((t0 - 0.05) * clip.rate)), b = min(clip.data.count, Int((t1 + 0.05) * clip.rate))
        guard b > a else { return }
        var seg = Array(clip.data[a..<b])
        let n = seg.count, fade = min(Int(0.015 * clip.rate), n / 4)
        let peak = seg.map { abs($0) }.max() ?? 0
        let g: Float = peak > 0 ? min(8, 0.8 / peak) : 1
        for i in 0..<n {
            let w: Float = fade > 0 ? (i < fade ? Float(i) / Float(fade) : (i > n - fade ? Float(n - i) / Float(fade) : 1)) : 1
            seg[i] *= w * g
        }
        let gap = [Float](repeating: 0, count: Int(0.25 * clip.rate)), lead = [Float](repeating: 0, count: Int(0.1 * clip.rate))
        play(data: lead + seg + gap + seg + gap + seg, rate: clip.rate)
    }

    func stopPlayback() { player?.stop(); isPlaying = false }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.isPlaying = false }
    }

    static func wav(_ data: [Float], rate: Double) -> Data {
        let n = data.count, sr = UInt32(rate)
        var d = Data(capacity: 44 + n * 2)
        func u32(_ v: UInt32) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        d.append(contentsOf: Array("RIFF".utf8)); u32(UInt32(36 + n * 2)); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1); u32(sr); u32(sr * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(UInt32(n * 2))
        for v in data {
            let s = max(-1, min(1, v))
            u16(UInt16(bitPattern: Int16(s < 0 ? s * 32768 : s * 32767)))
        }
        return d
    }

    // MARK: Italienische Frauenstimme

    var voice: AVSpeechSynthesisVoice? {
        let vs = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "it-IT" }
        let female = vs.filter { $0.gender == .female }
        let pool = female.isEmpty ? vs : female
        return pool.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: "it-IT")
    }

    var voiceDescription: String {
        guard let v = voice else { return "nessuna voce italiana" }
        let q: String
        switch v.quality {
        case .premium: q = "Premium"
        case .enhanced: q = "Migliorata"
        default: q = "Standard"
        }
        return "\(v.name) · \(q)"
    }

    var hasHighQualityVoice: Bool {
        guard let v = voice else { return false }
        return v.quality == .premium || v.quality == .enhanced
    }

    func speak(_ text: String) {
        guard !isRecording else { return }
        configure()
        stopPlayback()
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        let u = AVSpeechUtterance(string: text)
        u.voice = voice
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        u.volume = 1
        synth.speak(u)
    }

    func stopSpeaking() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        isSpeaking = false
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = true }
    }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false }
    }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false }
    }
}

/// Analyse eines Clips je nach Modul (läuft im Hintergrund)
enum Analyzer {
    static func measure(_ it: Item, _ clip: Clip, cal: Calib?) -> Result<Measure, MeasureError> {
        if clip.dead { return .failure(.dead) }
        if !clip.started { return .failure(.silence) }
        let x = DSP.resample(clip.data, from: clip.rate)
        switch it.m {
        case .eo:
            guard let cal = cal else { return .failure(.novowel) }
            return DSP.openness(x, front: it.f == "E", cal: cal)
        case .dop, .rs: return DSP.gemination(x)
        case .sz: return DSP.voicing(x)
        case .ptk: return DSP.vot(x)
        }
    }
}
