// Accento Zero – Signalverarbeitung (reines Swift, nur Foundation)
// Formanten per LPC, Öffnungsgrad e/o, Konsonantendauer, Stimmhaftigkeit, Voice Onset Time.
import Foundation

struct Formant: Codable, Equatable {
    var f1: Double
    var f2: Double
}

struct Calib: Codable, Equatable {
    var i: Formant
    var a: Formant
    var u: Formant
    /// a, gemessen mit der Tiefband-Analyse für hintere Vokale (o, u)
    var aBack: Formant? = nil
    var aForBack: Formant { aBack ?? a }

    var isValid: Bool { problems.isEmpty }

    /// Welche Eichvokale nicht zusammenpassen (für eine gezielte Wiederholung)
    var problems: [String] {
        var p: [String] = []
        if !(a.f1 > i.f1 * 1.15) { p.append("a non è abbastanza aperta rispetto alla i") }
        if !(aForBack.f1 > u.f1 * 1.15) { p.append("a non è abbastanza aperta rispetto alla u") }
        if !(i.f2 > a.f2 * 1.1) { p.append("i non è abbastanza chiara (anteriore) rispetto alla a") }
        if !(aForBack.f2 > u.f2 * 1.1) { p.append("u non è abbastanza scura (posteriore) rispetto alla a") }
        return p
    }
}

struct Measure {
    var p: Double
    var f1: Double? = nil
    var f2: Double? = nil
    var c: Double? = nil      // Konsonantendauer (s)
    var v: Double? = nil      // Vokaldauer (s)
    var t0: Double? = nil     // gemessener Abschnitt (s)
    var t1: Double? = nil
}

enum MeasureError: Error {
    case silence, novowel, dead
}

enum DSP {
    static let FS: Double = 11025
    static let N = 276
    static let H = 110
    static let ORD = 12

    // MARK: Grundbausteine

    static func lpc(_ x: [Float], _ o: Int, _ n: Int, order ORD: Int = DSP.ORD, pre: Double = 0.97) -> [Double]? {
        var y = [Double](repeating: 0, count: n)
        for i in 0..<n {
            let prev = i > 0 ? Double(x[o + i - 1]) : 0
            y[i] = (Double(x[o + i]) - pre * prev) * (0.54 - 0.46 * cos(2 * Double.pi * Double(i) / Double(n - 1)))
        }
        var r = [Double](repeating: 0, count: ORD + 1)
        for k in 0...ORD {
            var s = 0.0
            var i = k
            while i < n { s += y[i] * y[i - k]; i += 1 }
            r[k] = s
        }
        if r[0] <= 0 { return nil }
        r[0] *= 1.0001
        var a = [Double](repeating: 0, count: ORD + 1)
        a[0] = 1
        var e = r[0]
        for i in 1...ORD {
            var k = -r[i]
            for j in stride(from: 1, to: i, by: 1) { k -= a[j] * r[i - j] }
            k /= e
            let b = a
            for j in stride(from: 1, to: i, by: 1) { a[j] = b[j] + k * b[i - j] }
            a[i] = k
            e *= 1 - k * k
            if e <= 0 { return nil }
        }
        return a
    }

    static func roots(_ a: [Double]) -> [(Double, Double)] {
        let n = a.count - 1
        var re = [Double](repeating: 0, count: n)
        var im = [Double](repeating: 0, count: n)
        for k in 0..<n {
            let g = 0.4 + Double(k) * 2 * Double.pi / Double(n)
            re[k] = 0.9 * cos(g)
            im[k] = 0.9 * sin(g)
        }
        for _ in 0..<120 {
            var mv = 0.0
            for k in 0..<n {
                var pr = 1.0, pim = 0.0
                for j in 1...n {
                    let t = pr * re[k] - pim * im[k]
                    pim = pr * im[k] + pim * re[k]
                    pr = t + a[j]
                }
                var dr = 1.0, di = 0.0
                for j in 0..<n where j != k {
                    let xr = re[k] - re[j], xi = im[k] - im[j]
                    let t = dr * xr - di * xi
                    di = dr * xi + di * xr
                    dr = t
                }
                var d = dr * dr + di * di
                if d == 0 { d = 1e-12 }
                let qr = (pr * dr + pim * di) / d
                let qi = (pim * dr - pr * di) / d
                re[k] -= qr
                im[k] -= qi
                mv = max(mv, abs(qr) + abs(qi))
            }
            if mv < 1e-9 { break }
        }
        return (0..<n).map { (re[$0], im[$0]) }
    }

    static func formants(_ x: [Float], _ o: Int) -> (Double, Double)? {
        guard let a = lpc(x, o, N) else { return nil }
        var f: [Double] = []
        for (r, i) in roots(a) where i > 0 {
            let fr = atan2(i, r) * FS / (2 * Double.pi)
            let bw = -log(hypot(r, i)) * FS / Double.pi
            if fr > 180 && fr < FS / 2 - 300 && bw < 450 { f.append(fr) }
        }
        f.sort()
        if f.count < 2 || f[0] > 1050 { return nil }
        return (f[0], f[1])
    }

    /// Tiefband-Analyse (5,5 kHz, Ordnung 8) für hintere Vokale: trennt F1 und F2 von o und u,
    /// die bei der normalen Analyse oft verschmelzen oder wegen großer Bandbreite verloren gehen.
    static func formantsLow(_ x2: [Float], _ o: Int) -> (Double, Double)? {
        let n = N / 2
        guard o >= 0, o + n <= x2.count, let a = lpc(x2, o, n, order: 8, pre: 0.5) else { return nil }
        let fs = FS / 2
        var f: [Double] = []
        for (r, i) in roots(a) where i > 0 {
            let fr = atan2(i, r) * fs / (2 * Double.pi)
            let bw = -log(hypot(r, i)) * fs / Double.pi
            if fr > 180 && fr < 2400 && bw < 700 { f.append(fr) }
        }
        f.sort()
        if f.count < 2 || f[0] > 1050 { return nil }
        return (f[0], f[1])
    }

    static func median(_ v: [Double]) -> Double {
        let s = v.sorted()
        return s[s.count / 2]
    }

    static func quant(_ v: [Double], _ p: Double) -> Double {
        let s = v.sorted()
        return s[min(s.count - 1, Int(p * Double(s.count)))]
    }

    static func bark(_ f: Double) -> Double { 26.81 * f / (1960 + f) - 0.53 }

    // MARK: Abtastrate auf 11025 Hz bringen (Tiefpass + Dezimierung)

    static func resample(_ x: [Float], from rate: Double, to target: Double = DSP.FS) -> [Float] {
        if abs(rate - target) < 1 || x.isEmpty { return x }
        let ratio = rate / target
        let fc = 0.45 / ratio
        let taps = 63, m = taps / 2
        var h = [Double](repeating: 0, count: taps)
        var sum = 0.0
        for i in 0..<taps {
            let k = Double(i - m)
            let s = k == 0 ? 2 * fc : sin(2 * Double.pi * fc * k) / (Double.pi * k)
            let w = 0.54 - 0.46 * cos(2 * Double.pi * Double(i) / Double(taps - 1))
            h[i] = s * w
            sum += h[i]
        }
        for i in 0..<taps { h[i] /= sum }
        let outN = Int(Double(x.count) / ratio)
        var y = [Float](repeating: 0, count: outN)
        for j in 0..<outN {
            let c = Int(Double(j) * ratio)
            var acc = 0.0
            for i in 0..<taps {
                let idx = c + i - m
                if idx >= 0 && idx < x.count { acc += h[i] * Double(x[idx]) }
            }
            y[j] = Float(acc)
        }
        return y
    }

    // MARK: Frames und stabile Vokalabschnitte

    struct Frames {
        let nf: Int
        let rms: [Double]
        let zc: [Double]
        let db: [Double]
        let fl: Double
        let pk: Double
    }

    static func frames(_ x: [Float]) -> Frames? {
        let nf = (x.count - N) / H
        if nf < 10 { return nil }
        var rms = [Double](repeating: 0, count: nf)
        var zc = [Double](repeating: 0, count: nf)
        for f in 0..<nf {
            var s = 0.0
            var z = 0
            let o = f * H
            for i in 0..<N {
                let v = Double(x[o + i])
                s += v * v
                if i > 0 && ((x[o + i] >= 0) != (x[o + i - 1] >= 0)) { z += 1 }
            }
            rms[f] = sqrt(s / Double(N))
            zc[f] = Double(z) / Double(N)
        }
        let db = rms.map { 20 * log10($0 + 1e-9) }
        return Frames(nf: nf, rms: rms, zc: zc, db: db, fl: quant(db, 0.1), pk: quant(db, 0.98))
    }

    struct Run {
        var f1: Double
        var f2: Double
        var e: Double
        var n: Int
        var s: Int
        var end: Int
        var mean: Double { e / Double(n) }
    }

    static func analyse(_ x: [Float], back: Bool = false) -> (runs: [Run], voiced: Bool) {
        guard let F = frames(x) else { return ([], false) }
        let x2 = back ? resample(x, from: FS, to: FS / 2) : []
        let voiced = F.pk - F.fl > 15
        let thr = pow(10, (F.fl + max(8, 0.3 * (F.pk - F.fl))) / 20)
        var fr: [(Double, Double, Double)?] = []
        for f in 0..<F.nf {
            if F.zc[f] > 0.22 || F.rms[f] < thr { fr.append(nil); continue }
            // Hintere Vokale: normale Analyse, wenn sie ein plausibles F2 (< 1500 Hz) liefert,
            // sonst Tiefband-Analyse (F2 von u/o verloren oder mit F3 verwechselt).
            var v = formants(x, f * H)
            if back, v == nil || v!.1 >= 1500 { v = formantsLow(x2, f * H / 2) }
            if let v = v { fr.append((v.0, v.1, F.rms[f])) } else { fr.append(nil) }
        }
        var runs: [Run] = []
        var cur: [(Double, Double, Double)] = []
        var cs = 0
        func close(_ end: Int) {
            if cur.count >= 3 {
                let lo = Int(Double(cur.count) * 0.2), hi = Int((Double(cur.count) * 0.8).rounded(.up))
                let c = Array(cur[lo..<max(lo + 1, hi)])
                runs.append(Run(f1: median(c.map { $0.0 }), f2: median(c.map { $0.1 }),
                                e: cur.reduce(0) { $0 + $1.2 }, n: cur.count, s: cs, end: end))
            }
            cur = []
        }
        for (f, v) in fr.enumerated() {
            if let v = v, let last = cur.last, abs(v.0 - last.0) < 90, abs(v.1 - last.1) < 220 {
                cur.append(v)
            } else {
                close(f)
                if let v = v { cur = [v]; cs = f }
            }
        }
        close(fr.count)
        return (runs, voiced)
    }

    // MARK: Messungen

    static func calibVowel(_ x: [Float], back: Bool = false) -> Formant? {
        let runs = analyse(x, back: back).runs
        guard let top = runs.max(by: { $0.e < $1.e }) else { return nil }
        return Formant(f1: top.f1, f2: top.f2)
    }

    /// Öffnungsgrad 0 = wie i bzw. u, 1 = wie a. Alle Übungswörter sind auf der ersten Silbe betont.
    static func openness(_ x: [Float], front: Bool, cal: Calib) -> Result<Measure, MeasureError> {
        let (runs, voiced) = analyse(x, back: !front)
        if !voiced { return .failure(.silence) }
        let i = cal.i, a = front ? cal.a : cal.aForBack, u = cal.u
        func notA(_ r: Run) -> Bool { hypot(bark(r.f1) - bark(a.f1), bark(r.f2) - bark(a.f2)) > 1.2 }
        let ok = front ? runs.filter { $0.f2 > 0.95 * a.f2 && $0.f1 > 0.85 * i.f1 && notA($0) }
                       : runs.filter { $0.f2 < 0.95 * a.f2 && $0.f1 > 0.85 * u.f1 && notA($0) }
        if ok.isEmpty { return .failure(.novowel) }
        let maxMean = runs.map { $0.mean }.max() ?? 0
        let w0 = runs.map { $0.s }.min() ?? 0, w1 = runs.map { $0.end }.max() ?? 0
        let strong = ok.filter { $0.mean >= 0.5 * maxMean && Double($0.s) < Double(w0) + 0.6 * Double(w1 - w0) }
        let pool = strong.isEmpty ? ok : strong
        let longEnough = pool.filter { $0.n >= 6 }
        let base = longEnough.isEmpty ? pool : longEnough
        let top = base.map { $0.mean }.max() ?? 0
        guard let pick = base.first(where: { $0.mean >= 0.55 * top }) else { return .failure(.novowel) }
        let P = front ? i : u
        let ax = bark(a.f1) - bark(P.f1), ay = bark(a.f2) - bark(P.f2)
        let vx = bark(pick.f1) - bark(P.f1), vy = bark(pick.f2) - bark(P.f2)
        let p = (vx * ax + vy * ay) / (ax * ax + ay * ay)
        return .success(Measure(p: p, f1: pick.f1, f2: pick.f2,
                                t0: Double(pick.s * H) / FS, t1: Double(pick.end * H + N) / FS))
    }

    static func vowelIslands(_ F: Frames) -> [(Int, Int)] {
        let thr = F.pk - 9
        var out: [(Int, Int)] = []
        var st = -1
        for f in 0...F.nf {
            let on = f < F.nf && F.db[f] > thr && F.zc[f] < 0.2
            if on && st < 0 { st = f }
            if !on && st >= 0 { out.append((st, f)); st = -1 }
        }
        var m: [(Int, Int)] = []
        for s in out {
            if let last = m.last, s.0 - last.1 <= 2 { m[m.count - 1].1 = s.1 } else { m.append(s) }
        }
        return m.filter { $0.1 - $0.0 >= 3 }
    }

    static func periodicity(_ x: [Float], _ o: Int, _ n: Int) -> Double {
        var y = [Double](repeating: 0, count: n)
        for i in 0..<n {
            var s = 0.0
            for k in 0..<6 { let idx = o + i + k; if idx < x.count { s += Double(x[idx]) } }
            y[i] = s / 6
        }
        var best = 0.0
        let maxL = min(147, n - 40)
        if maxL < 37 { return 0 }
        for L in 37...maxL {
            var a = 0.0, b = 0.0, c = 0.0
            var i = 0
            while i + L < n { a += y[i] * y[i + L]; b += y[i] * y[i]; c += y[i + L] * y[i + L]; i += 1 }
            let r = a / sqrt(b * c + 1e-12)
            if r > best { best = r }
        }
        return best
    }

    /// Doppie / Raddoppiamento: Anteil der Konsonantendauer an Vokal + Konsonant
    static func gemination(_ x: [Float]) -> Result<Measure, MeasureError> {
        guard let F = frames(x), F.pk - F.fl >= 15 else { return .failure(.silence) }
        let isl = vowelIslands(F)
        if isl.count < 2 { return .failure(.novowel) }
        let C = isl[1].0 - isl[0].1, V = isl[0].1 - isl[0].0
        if C < 2 { return .failure(.novowel) }
        return .success(Measure(p: Double(C) / Double(C + V), c: Double(C * H) / FS, v: Double(V * H) / FS))
    }

    /// s/z: Anteil stimmhafter Frames im Konsonanten zwischen erstem und zweitem Vokal
    static func voicing(_ x: [Float]) -> Result<Measure, MeasureError> {
        guard let F = frames(x), F.pk - F.fl >= 15 else { return .failure(.silence) }
        let isl = vowelIslands(F)
        if isl.count < 2 { return .failure(.novowel) }
        var a = isl[0].1, b = isl[1].0
        if b - a < 2 { return .failure(.novowel) }
        if b - a > 4 { a += 1; b -= 1 }
        var v = 0
        for f in a..<b where F.db[f] > F.fl + 3 && periodicity(x, f * H, N) > 0.45 { v += 1 }
        return .success(Measure(p: Double(v) / Double(b - a), c: Double((b - a) * H) / FS))
    }

    /// p t k: Voice Onset Time in Sekunden am Wortanfang
    static func vot(_ x: [Float]) -> Result<Measure, MeasureError> {
        guard let F = frames(x), F.pk - F.fl >= 15 else { return .failure(.silence) }
        guard let on = F.db.firstIndex(where: { $0 > F.fl + 0.5 * (F.pk - F.fl) }) else { return .failure(.novowel) }
        let noise = pow(10, F.fl / 20), peak = pow(10, F.pk / 20)
        let s0 = max(0, (on - 12) * H), s1 = min(x.count - 1, (on + 4) * H)
        var burst = -1
        if s0 < s1 {
            for s in s0..<s1 where Double(abs(x[s])) > max(8 * noise, 0.05 * peak) { burst = s; break }
        }
        if burst < 0 { return .failure(.novowel) }
        let W = 220, step = 27
        var s = burst
        while s + W < x.count && Double(s) < Double(burst) + 0.2 * FS {
            var e = 0.0
            var z = 0
            for i in 0..<W {
                let v = Double(x[s + i]); e += v * v
                if i > 0 && ((x[s + i] >= 0) != (x[s + i - 1] >= 0)) { z += 1 }
            }
            if sqrt(e / Double(W)) > 0.15 * peak && Double(z) / Double(W) < 0.2 && periodicity(x, s, W) > 0.7 {
                return .success(Measure(p: Double(s - burst) / FS))
            }
            s += step
        }
        return .failure(.novowel)
    }

    /// Beste Trennung: Mitte der längsten Lücke mit maximaler Trefferzahl
    static func bestSplit(_ list: [(p: Double, low: Bool)]) -> Double {
        var best = -1
        var runs: [(Int, Int)] = []
        for i in 5...90 {
            let t = Double(i) / 100
            let acc = list.filter { ($0.p < t) == $0.low }.count
            if acc > best { best = acc; runs = [] }
            if acc == best {
                if let last = runs.last, last.1 == i - 1 { runs[runs.count - 1].1 = i } else { runs.append((i, i)) }
            }
        }
        let r = runs.max(by: { ($0.1 - $0.0) < ($1.1 - $1.0) }) ?? (50, 50)
        return Double(r.0 + r.1) / 200
    }
}
