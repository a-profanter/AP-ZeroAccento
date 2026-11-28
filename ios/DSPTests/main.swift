// Tests der Signalverarbeitung mit synthetischen Vokalen (läuft auf Linux und macOS)
import Foundation

let FS = DSP.FS
var failures = 0

func synth(_ f1: Double, _ f2: Double, _ dur: Double, amp: Double = 0.5, bw2: Double = 100) -> [Float] {
    let n = Int(dur * FS)
    var x = [Double](repeating: 0, count: n)
    var i = 0
    while i < n { x[i] = 1; i += 92 }
    var y = x
    for (F, B) in [(f1, 80.0), (f2, bw2), (2700.0, 150.0)] {
        let r = exp(-Double.pi * B / FS), c = 2 * r * cos(2 * Double.pi * F / FS)
        var o = [Double](repeating: 0, count: n)
        for k in 0..<n { o[k] = y[k] + c * (k > 0 ? o[k - 1] : 0) - r * r * (k > 1 ? o[k - 2] : 0) }
        y = o
    }
    let m = y.map { abs($0) }.max() ?? 1
    return y.map { Float($0 / m * amp) }
}
var seed: UInt64 = 42
func rnd() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 11) / Double(1 << 53) - 0.5 }
func sil(_ d: Double) -> [Float] { (0..<Int(d * FS)).map { _ in Float(rnd() * 0.002) } }
func noise(_ d: Double, _ a: Double = 0.15) -> [Float] { (0..<Int(d * FS)).map { _ in Float(rnd() * 2 * a) } }
func clip(_ parts: [Float]...) -> [Float] { var a = sil(0.3); for p in parts { a += p; a += sil(0.05) }; return a + sil(0.3) }

func check(_ name: String, _ cond: Bool, _ info: String) {
    print((cond ? "ok   " : "FAIL ") + name + " " + info)
    if !cond { failures += 1 }
}

guard let ci = DSP.calibVowel(clip(synth(280, 2250, 0.8))),
      let ca = DSP.calibVowel(clip(synth(700, 1300, 0.8))),
      let caB = DSP.calibVowel(clip(synth(700, 1300, 0.8)), back: true),
      let cu = DSP.calibVowel(clip(synth(300, 750, 0.8, bw2: 450)), back: true) else { print("FAIL calibration"); exit(1) }
let cal = Calib(i: ci, a: ca, u: cu, aBack: caB)
check("u with wide F2 (back analysis)", cu.f2 < 1100, "\(cu)")
check("a back ≈ a normal", abs(caB.f1 - ca.f1) < 0.15 * ca.f1 && abs(caB.f2 - ca.f2) < 0.15 * ca.f2, "\(caB)")
if let cuN = DSP.calibVowel(clip(synth(300, 750, 0.8, bw2: 450))) { print("info normal analysis of same u: \(cuN)") }
check("calib valid", cal.isValid, "\(cal)")

func open(_ x: [Float], _ front: Bool) -> Double {
    if case .success(let m) = DSP.openness(x, front: front, cal: cal) { return m.p } else { return -1 }
}
let loudA = synth(700, 1300, 0.35).map { $0 * 1.6 }
let cenA = synth(620, 1600, 0.35).map { $0 * 1.6 }
for (name, f1, f2, front, closed) in [("e", 370.0, 2000.0, true, true), ("ɛ", 520.0, 1800.0, true, false),
                                      ("o", 400.0, 800.0, false, true), ("ɔ", 550.0, 950.0, false, false)] {
    for (tail, tn) in [(loudA, "loudA"), (cenA, "cenA")] {
        let p = open(clip(synth(f1, f2, 0.2), tail), front)
        check("open \(name) \(tn)", closed ? (p > 0 && p < 0.33) : (p > 0.38 && p < 0.7), String(format: "%.2f", p))
    }
}
let rete = open(clip(synth(520, 1600, 0.05), synth(370, 2000, 0.16), synth(380, 1950, 0.12)), true)
check("réte (r onset)", rete > 0 && rete < 0.33, String(format: "%.2f", rete))
let sole = open(clip(noise(0.1, 0.1), synth(400, 800, 0.18), synth(400, 1050, 0.09).map { $0 * 0.35 }, synth(380, 1950, 0.12)), false)
check("sóle (l after o)", sole > 0 && sole < 0.33, String(format: "%.2f", sole))
if case .failure(.silence) = DSP.openness(clip([]), front: true, cal: cal) { check("silence", true, "") } else { check("silence", false, "") }

func gem(_ parts: [Float]...) -> Double {
    var a = sil(0.3); for p in parts { a += p }; a += sil(0.3)
    if case .success(let m) = DSP.gemination(a) { return m.p } else { return -1 }
}
let A = { (d: Double) in synth(700, 1300, d) }
let fato = gem(A(0.16), sil(0.07), noise(0.01), A(0.14)), fatto = gem(A(0.09), sil(0.17), noise(0.01), A(0.14))
check("gem fato < fatto", fato > 0 && fato < 0.5 && fatto > 0.6, String(format: "%.2f / %.2f", fato, fatto))

func voi(_ mid: [Float]) -> Double {
    let a = sil(0.3) + A(0.15) + mid + A(0.14) + sil(0.3)
    if case .success(let m) = DSP.voicing(a) { return m.p } else { return -1 }
}
let vz = synth(300, 1500, 0.12, amp: 0.12).map { $0 + Float(rnd() * 0.2) }
let ps = voi(noise(0.12)), pz = voi(vz)
check("voicing s < z", ps >= 0 && ps < 0.3 && pz > 0.6, String(format: "%.2f / %.2f", ps, pz))

func vt(_ parts: [Float]...) -> Double {
    var a = sil(0.3); for p in parts { a += p }; a += sil(0.3)
    if case .success(let m) = DSP.vot(a) { return m.p } else { return -1 }
}
let un = vt(noise(0.008, 0.3), sil(0.006), A(0.2)), asp = vt(noise(0.008, 0.3), noise(0.06, 0.08), A(0.2))
check("vot unasp < asp", un >= 0 && un < 0.035 && asp > 0.045, String(format: "%.3f / %.3f", un, asp))

let rs = DSP.resample(synth(500, 1500, 0.5).map { $0 }, from: 48000 / 4.3537)
check("resample length", rs.count > 0, "\(rs.count)")
let split = DSP.bestSplit([(0.2, true), (0.25, true), (0.6, false), (0.7, false)])
check("bestSplit", split > 0.25 && split < 0.6, String(format: "%.2f", split))

print(failures == 0 ? "ALL OK" : "\(failures) FAILURES")
exit(failures == 0 ? 0 : 1)
