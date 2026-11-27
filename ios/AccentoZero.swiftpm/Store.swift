// Accento Zero – Zustand, Speicherung und Auswertung
import SwiftUI
import Observation

struct Hist: Codable {
    var id: String
    var m: Module
    var f: String
    var t: Bool
    var p: Double
    var ts: Double
}

struct SessionLog: Codable {
    var d: String
    var kind: String
    var m: Module?
    var acc: Double
    var n: Int
}

struct SRSState: Codable {
    var lv: Int
    var due: String
}

struct AppState: Codable {
    var cal: Calib? = nil
    var hist: [Hist] = []
    var days: [String] = []
    var diagDone = false
    var showIPA = true
    var xp = 0
    var srs: [String: SRSState] = [:]
    var newDay = ""
    var newCount = 0
    var read: [String] = []
    var sessions: [SessionLog] = []
    var lexDays: [String] = []
    var readDays: [String] = []

    init() {}

    enum K: String, CodingKey { case cal, hist, days, diagDone, showIPA, xp, srs, newDay, newCount, read, sessions, lexDays, readDays }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        cal = try c.decodeIfPresent(Calib.self, forKey: .cal)
        hist = try c.decodeIfPresent([Hist].self, forKey: .hist) ?? []
        days = try c.decodeIfPresent([String].self, forKey: .days) ?? []
        diagDone = try c.decodeIfPresent(Bool.self, forKey: .diagDone) ?? false
        showIPA = try c.decodeIfPresent(Bool.self, forKey: .showIPA) ?? true
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        srs = try c.decodeIfPresent([String: SRSState].self, forKey: .srs) ?? [:]
        newDay = try c.decodeIfPresent(String.self, forKey: .newDay) ?? ""
        newCount = try c.decodeIfPresent(Int.self, forKey: .newCount) ?? 0
        read = try c.decodeIfPresent([String].self, forKey: .read) ?? []
        sessions = try c.decodeIfPresent([SessionLog].self, forKey: .sessions) ?? []
        lexDays = try c.decodeIfPresent([String].self, forKey: .lexDays) ?? []
        readDays = try c.decodeIfPresent([String].self, forKey: .readDays) ?? []
    }
}

enum Day {
    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static var today: String { fmt.string(from: Date()) }
    static func plus(_ n: Int) -> String { fmt.string(from: Calendar.current.date(byAdding: .day, value: n, to: Date()) ?? Date()) }
    static var index: Int { Int(Date().timeIntervalSince1970 / 86400) }
}

struct Stats {
    var n = 0
    var acc: Double? = nil
    var gap: Double? = nil
    var d: Double? = nil
    var kons: String? = nil
    var mean: Double? = nil
}

enum SessionKind: String { case diag, mod, mixed }

struct SessionConfig: Identifiable {
    let id = UUID()
    let kind: SessionKind
    let module: Module?
    let items: [Item]
    var title: String {
        switch kind {
        case .diag: return "Diagnosi e / o"
        case .mod: return module?.name ?? "Allenamento"
        case .mixed: return "Allenamento"
        }
    }
}

struct Stage: Identifiable {
    enum Action { case calib, diag, mod(Module), mixed }
    let id: String
    let title: String
    let action: Action
    var need = 1
    var goal = 0.0
    var days = false
    var fixedDesc: String? = nil
}

struct Goals {
    var pron: Double
    var pronN: Int
    var lex: Bool
    var read: Bool
}

@Observable
final class Store {
    var s = AppState()
    private let url: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("accentozero.json")
    }()

    init() {
        if let data = try? Data(contentsOf: url), let st = try? JSONDecoder().decode(AppState.self, from: data) { s = st }
    }

    func save() {
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: url, options: .atomic) }
    }

    // MARK: Auswertung

    func threshold(_ m: Module, _ f: String) -> Double {
        if m.fixedThreshold { return m.defaultThreshold(f) }
        let L = s.hist.filter { $0.m == m && $0.f == f }.suffix(80).map { (p: $0.p, low: $0.t) }
        let c = L.filter { $0.low }.count
        return c >= 3 && L.count - c >= 3 ? DSP.bestSplit(Array(L)) : m.defaultThreshold(f)
    }

    func judge(_ m: Module, _ f: String, _ want: Bool, _ p: Double) -> Verdict {
        let t = threshold(m, f)
        let ok = (p < t) == want
        return ok ? (abs(p - t) > m.margin ? .top : .quasi) : .no
    }
    func judge(_ it: Item, _ p: Double) -> Verdict { judge(it.m, it.f, it.t, p) }

    func stats(_ m: Module, _ f: String? = nil) -> Stats {
        let L = Array(s.hist.filter { $0.m == m && (f == nil || $0.f == f) }.suffix(40))
        var out = Stats(n: L.count)
        if L.count < 3 { return out }
        out.acc = Double(L.filter { judge($0.m, $0.f, $0.t, $0.p) != .no }.count) / Double(L.count)
        if let f = f, !m.fixedThreshold {
            let lo = L.filter { $0.t }.map { $0.p }, hi = L.filter { !$0.t }.map { $0.p }
            if lo.count >= 2 && hi.count >= 2 {
                func mean(_ a: [Double]) -> Double { a.reduce(0, +) / Double(a.count) }
                func sd(_ a: [Double]) -> Double { let k = mean(a); return sqrt(a.reduce(0) { $0 + ($1 - k) * ($1 - k) } / Double(a.count - 1)) }
                let gap = mean(hi) - mean(lo)
                let d = gap / max(0.02, sqrt((sd(lo) * sd(lo) + sd(hi) * sd(hi)) / 2))
                out.gap = gap; out.d = d
                out.kons = d >= 3 ? "alta" : d >= 1.5 ? "media" : "bassa"
            }
            _ = f
        }
        if m == .ptk { out.mean = L.reduce(0) { $0 + $1.p } / Double(L.count) }
        return out
    }

    func lastById() -> [String: Hist] {
        var r: [String: Hist] = [:]
        for h in s.hist { r[h.id] = h }
        return r
    }

    func errorIDs(_ m: Module? = nil) -> [String] {
        lastById().values
            .filter { (m == nil || $0.m == m) && Catalog.byId[$0.id] != nil && judge($0.m, $0.f, $0.t, $0.p) == .no }
            .sorted { $0.ts > $1.ts }
            .map { $0.id }
    }

    var streak: Int {
        let set = Set(s.days)
        var n = 0
        var off = set.contains(Day.today) ? 0 : -1
        while set.contains(Day.plus(off)) { n += 1; off -= 1 }
        return n
    }
    var level: Int { 1 + Int(sqrt(Double(s.xp) / 40)) }
    var levelProgress: Double {
        let l = Double(level), a = 40 * (l - 1) * (l - 1), b = 40 * l * l
        return (Double(s.xp) - a) / (b - a)
    }
    var calibrated: Bool { s.cal?.isValid ?? false }
    func available(_ m: Module) -> Bool { !m.needsCalibration || calibrated }

    func weakest() -> Module {
        var best = Module.dop, bv = 2.0
        for m in Module.allCases where available(m) {
            let v = stats(m).acc ?? 0.7
            if v < bv { bv = v; best = m }
        }
        return best
    }

    // MARK: Aufzeichnen

    @discardableResult
    func record(_ it: Item, _ r: Measure, kind: SessionKind) -> (Verdict, Int) {
        s.hist.append(Hist(id: it.id, m: it.m, f: it.f, t: it.t, p: (r.p * 1000).rounded() / 1000, ts: Date().timeIntervalSince1970))
        if s.hist.count > 4000 { s.hist.removeFirst(s.hist.count - 4000) }
        if kind == .diag { save(); return (.top, 0) }
        let v = judge(it, r.p)
        let pts = v == .top ? 10 : v == .quasi ? 5 : 0
        s.xp += pts
        save()
        return (v, pts)
    }

    func finishSession(_ cfg: SessionConfig, verdicts: [Verdict]) {
        if !s.days.contains(Day.today) { s.days.append(Day.today) }
        if cfg.kind == .diag { s.diagDone = true }
        let n = verdicts.count, ok = verdicts.filter { $0 != .no }.count
        s.sessions.append(SessionLog(d: Day.today, kind: cfg.kind.rawValue, m: cfg.module,
                                     acc: cfg.kind == .diag ? 1 : (n > 0 ? Double(ok) / Double(n) : 0), n: n))
        if s.sessions.count > 1000 { s.sessions.removeFirst(s.sessions.count - 1000) }
        save()
    }

    // MARK: Sessionen zusammenstellen

    private func pick(_ m: Module, _ n: Int, _ used: inout Set<String>) -> [String] {
        var out: [String] = []
        for id in errorIDs(m).shuffled() where out.count < (n + 1) / 2 && !used.contains(id) { out.append(id); used.insert(id) }
        let fams = m.fams.map { $0.0 }
        var k = 0, guardN = 0
        while out.count < n && guardN < 200 {
            guardN += 1
            let f = fams[k % fams.count], tv = (k / fams.count) % 2 == 0
            k += 1
            var c = Catalog.items.filter { $0.m == m && $0.f == f && (m == .ptk || $0.t == tv) && !used.contains($0.id) }.shuffled()
            if c.isEmpty { c = Catalog.items.filter { $0.m == m && !used.contains($0.id) }.shuffled() }
            guard let first = c.first else { break }
            out.append(first.id); used.insert(first.id)
        }
        return out
    }

    func makeSession(_ kind: SessionKind, _ m: Module? = nil) -> SessionConfig {
        var ids: [String]
        switch kind {
        case .diag:
            ids = Content.diag.map { "eo:" + $0 }
        case .mod:
            let mod = m ?? .dop
            var used = Set<String>()
            ids = pick(mod, 10, &used).shuffled()
            if mod != .sz && mod != .ptk,
               let pr = Catalog.items.filter({ $0.m == mod && $0.pair != nil && !used.contains($0.id) && !used.contains($0.pair!) }).randomElement(),
               let other = pr.pair {
                ids = Array(ids.prefix(max(0, ids.count - 2)))
                let at = Int.random(in: 0...ids.count)
                ids.insert(contentsOf: [pr.id, other].shuffled(), at: at)
            }
        case .mixed:
            var plan: [(Module, Int)] = calibrated ? [(.eo, 4), (.dop, 3), (.rs, 2), (.sz, 2), (.ptk, 1)] : [(.dop, 4), (.rs, 3), (.sz, 3), (.ptk, 2)]
            let w = weakest()
            if let i = plan.firstIndex(where: { $0.0 == w }) { plan[i].1 += 1 }
            var used = Set<String>()
            ids = []
            for (mod, n) in plan { ids += pick(mod, n, &used) }
            ids = Array(ids.shuffled().prefix(12))
        }
        return SessionConfig(kind: kind, module: m, items: ids.compactMap { Catalog.byId[$0] })
    }

    // MARK: Percorso

    let stages: [Stage] = [
        Stage(id: "cal", title: "Calibra la voce", action: .calib, fixedDesc: "Tre vocali tenute, 20 secondi."),
        Stage(id: "diag", title: "Diagnosi e / o", action: .diag, fixedDesc: "20 parole per trovare la tua soglia."),
        Stage(id: "eo", title: "e e o aperte e chiuse", action: .mod(.eo), need: 3, goal: 0.7),
        Stage(id: "dop", title: "Le doppie", action: .mod(.dop), need: 3, goal: 0.75),
        Stage(id: "rs", title: "Il raddoppiamento sintattico", action: .mod(.rs), need: 3, goal: 0.7),
        Stage(id: "sz", title: "s e z sorde e sonore", action: .mod(.sz), need: 3, goal: 0.7),
        Stage(id: "ptk", title: "p t k senza soffio", action: .mod(.ptk), need: 2, goal: 0.75),
        Stage(id: "mix", title: "Consolidamento", action: .mixed, need: 5, goal: 0.8),
        Stage(id: "pro", title: "Livello professionale", action: .mixed, need: 5, goal: 0.88, days: true)
    ]

    func progress(_ st: Stage) -> (n: Int, need: Int) {
        switch st.action {
        case .calib: return (calibrated ? 1 : 0, 1)
        case .diag: return (s.diagDone ? 1 : 0, 1)
        case .mod(let m):
            let n = s.sessions.filter { $0.n >= 5 && $0.acc >= st.goal && $0.kind == "mod" && $0.m == m }.count
            return (min(n, st.need), st.need)
        case .mixed:
            let L = s.sessions.filter { $0.n >= 5 && $0.acc >= st.goal && $0.kind == "mixed" }
            let n = st.days ? Set(L.map { $0.d }).count : L.count
            return (min(n, st.need), st.need)
        }
    }
    func done(_ st: Stage) -> Bool { let p = progress(st); return p.n >= p.need }
    var currentStage: Stage? { stages.first { !done($0) } }

    func describe(_ st: Stage) -> String {
        if let d = st.fixedDesc { return d }
        let g = Int(st.goal * 100)
        if st.days { return "Allenamenti misti con almeno \(g)% di giuste, in \(st.need) giorni diversi." }
        if case .mixed = st.action { return "\(st.need) allenamenti misti con almeno \(g)% di giuste." }
        return "\(st.need) sessioni del modulo con almeno \(g)% di giuste."
    }

    var goals: Goals {
        let pron = s.sessions.filter { $0.d == Day.today && $0.kind != "diag" }.count
        return Goals(pron: min(1, Double(pron) / 2), pronN: pron,
                     lex: s.lexDays.contains(Day.today) || dueCards().isEmpty,
                     read: s.readDays.contains(Day.today))
    }

    // MARK: Lessico

    static let intervals = [0, 1, 2, 4, 8, 16, 32, 64]

    func dueCards() -> [String] {
        let td = Day.today
        let newLeft = s.newDay == td ? max(0, 5 - s.newCount) : 5
        let due = Content.lessico.filter { (s.srs[$0.id]?.due ?? "9999") <= td }.map { $0.id }
        let fresh = Content.lessico.filter { s.srs[$0.id] == nil }.prefix(newLeft).map { $0.id }
        return due + fresh
    }

    func grade(_ id: String, _ g: Int) {
        if s.newDay != Day.today { s.newDay = Day.today; s.newCount = 0 }
        let st = s.srs[id]
        if st == nil { s.newCount += 1 }
        let lv = st?.lv ?? 0
        switch g {
        case 0: s.srs[id] = SRSState(lv: 0, due: Day.today)
        case 1: let n = max(1, lv); s.srs[id] = SRSState(lv: n, due: Day.plus(Store.intervals[n]))
        default: let n = min(7, st == nil ? 2 : lv + 1); s.srs[id] = SRSState(lv: n, due: Day.plus(Store.intervals[n])); s.xp += 2
        }
        save()
    }

    func markLexDone() { if !s.lexDays.contains(Day.today) { s.lexDays.append(Day.today); save() } }

    func addToReview(_ id: String) { if s.srs[id] == nil { s.srs[id] = SRSState(lv: 0, due: Day.today); save() } }

    func markRead(_ id: String) {
        if !s.read.contains(id) { s.read.append(id); s.xp += 5 }
        if !s.readDays.contains(Day.today) { s.readDays.append(Day.today) }
        if !s.days.contains(Day.today) { s.days.append(Day.today) }
        save()
    }

    // MARK: Import / Export

    /// Übernimmt Kalibrierung und Messungen aus „Copia dati“ der Web-App.
    func importWeb(_ text: String) -> String {
        guard let data = text.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return "Testo non valido." }
        var nCal = false
        if let c = obj["cal"] as? [String: Any],
           let i = c["i"] as? [String: Double], let a = c["a"] as? [String: Double], let u = c["u"] as? [String: Double],
           let i1 = i["f1"], let i2 = i["f2"], let a1 = a["f1"], let a2 = a["f2"], let u1 = u["f1"], let u2 = u["f2"] {
            let cal = Calib(i: Formant(f1: i1, f2: i2), a: Formant(f1: a1, f2: a2), u: Formant(f1: u1, f2: u2))
            if cal.isValid { s.cal = cal; nCal = true }
        }
        var n = 0
        if let ms = obj["misure"] as? [[String: Any]] {
            for x in ms {
                guard let id = x["id"] as? String, let mr = x["m"] as? String, let m = Module(rawValue: mr),
                      let f = x["f"] as? String, let t = x["t"] as? Bool, let p = x["p"] as? Double else { continue }
                s.hist.append(Hist(id: id, m: m, f: f, t: t, p: p, ts: (x["ts"] as? Double ?? 0) / 1000))
                n += 1
            }
        }
        if n > 0 && s.hist.contains(where: { $0.m == .eo }) { s.diagDone = true }
        save()
        return "Importate \(n) misure" + (nCal ? " e la calibrazione." : ".")
    }

    func exportJSON() -> String {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? enc.encode(s)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }

    func reset() { s = AppState(); save() }
}
