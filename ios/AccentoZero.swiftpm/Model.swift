// Accento Zero – Module und Übungseinheiten
import SwiftUI

enum Module: String, CaseIterable, Codable, Identifiable {
    case eo, dop, rs, sz, ptk
    var id: String { rawValue }

    var name: String {
        switch self {
        case .eo: return "e / o"
        case .dop: return "Doppie"
        case .rs: return "Raddoppiamento"
        case .sz: return "s e z"
        case .ptk: return "p t k"
        }
    }
    var long: String {
        switch self {
        case .eo: return "e e o aperte e chiuse"
        case .dop: return "Consonanti doppie"
        case .rs: return "Raddoppiamento sintattico"
        case .sz: return "s e z sorde e sonore"
        case .ptk: return "p t k senza soffio"
        }
    }
    /// Unterfamilien (Schlüssel, Bezeichnung)
    var fams: [(String, String)] {
        switch self {
        case .eo: return [("E", "e · é / è"), ("O", "o · ó / ò")]
        case .dop: return [("D", "doppie")]
        case .rs: return [("R", "raddoppiamento")]
        case .sz: return [("S", "s · sorda / sonora"), ("Z", "z · sorda / sonora")]
        case .ptk: return [("P", "p t k")]
        }
    }
    var lo: String {
        switch self {
        case .eo: return "chiusa"
        case .dop: return "scempia"
        case .rs: return "breve"
        case .sz: return "sorda"
        case .ptk: return "senza soffio"
        }
    }
    var hi: String {
        switch self {
        case .eo: return "aperta"
        case .dop: return "doppia"
        case .rs: return "raddoppiata"
        case .sz: return "sonora"
        case .ptk: return "aspirata"
        }
    }
    var range: (Double, Double) {
        switch self {
        case .eo: return (-0.1, 1.1)
        case .ptk: return (0, 0.1)
        default: return (0, 1)
        }
    }
    var margin: Double {
        switch self {
        case .eo: return 0.07
        case .sz: return 0.12
        case .ptk: return 0.008
        default: return 0.06
        }
    }
    func defaultThreshold(_ f: String) -> Double {
        switch f {
        case "E": return 0.42
        case "O": return 0.33
        case "D": return 0.57
        case "R": return 0.5
        case "P": return 0.035
        default: return 0.5
        }
    }
    var fixedThreshold: Bool { self == .ptk }
    var needsCalibration: Bool { self == .eo }
    var color: Color {
        switch self {
        case .eo: return .orange
        case .dop: return .green
        case .rs: return .indigo
        case .sz: return .pink
        case .ptk: return .blue
        }
    }
    var glyph: String {
        switch self {
        case .eo: return "è"
        case .dop: return "tt"
        case .rs: return "a·k"
        case .sz: return "z"
        case .ptk: return "p"
        }
    }
    func show(_ p: Double) -> String {
        self == .ptk ? "\(Int((p * 1000).rounded())) ms" : String(format: "%.2f", p).replacingOccurrences(of: ".", with: ",")
    }
}

struct Item: Identifiable, Hashable {
    let id: String
    let m: Module
    let f: String
    let w: String
    let ipa: String
    /// true = der Messwert soll unter der Schwelle liegen (geschlossen, scempia, ohne Raddoppiamento, stimmlos, unbehaucht)
    let t: Bool
    var note: String? = nil
    var pair: String? = nil
    var v: String? = nil

    var label: String {
        switch m {
        case .eo:
            switch v { case "e": return "é chiusa"; case "E": return "è aperta"; case "o": return "ó chiusa"; default: return "ò aperta" }
        case .dop: return t ? "consonante scempia" : "consonante doppia"
        case .rs: return t ? "senza raddoppiamento" : "con raddoppiamento"
        case .sz: return f == "S" ? (t ? "s sorda" : "s sonora") : (t ? "z sorda [ts]" : "z sonora [dz]")
        case .ptk: return "senza soffio"
        }
    }

    func tip(_ v: Verdict) -> String {
        switch v {
        case .top: return "Esatto!"
        case .quasi: return "Giusto, ma al limite. Esagera un po’ di più."
        case .no: break
        }
        switch m {
        case .eo:
            if t { return f == "E" ? "Troppo aperta. Lingua più alta, verso la i: come in «perché»." : "Troppo aperta. Labbra più arrotondate, verso la u: come in «sóle»." }
            return f == "E" ? "Troppo chiusa. Abbassa la mandibola, verso la a: come in «bène»." : "Troppo chiusa. Apri la bocca, verso la a: come in «còsa»."
        case .dop:
            return t ? "Troppo lunga. Consonante breve e vocale prima più distesa: «fa-to»." : "Troppo corta. Tieni la consonante e accorcia la vocale prima: «fat-to»."
        case .rs:
            return t ? "Qui non si raddoppia: consonante breve." : "Manca il raddoppiamento: si lega e si allunga, come «akkasa»."
        case .sz:
            if f == "S" { return t ? "La s è uscita sonora, come in «rosa». Qui va sorda: solo aria, senza voce." : "Qui la s è sonora: fai vibrare la voce, come un ronzio." }
            return t ? "z sorda come in «pizza»: senza voce, solo aria." : "z sonora come in «zero»: con la voce."
        case .ptk:
            return "C’è un soffio dopo la consonante. Rilascia senza aria, quasi come una b, d, g."
        }
    }

    func detail(_ r: Measure) -> String {
        switch m {
        case .eo: return "apertura \(m.show(r.p)) · F1 \(Int(r.f1 ?? 0)) · F2 \(Int(r.f2 ?? 0))"
        case .dop, .rs: return "consonante \(Int((r.c ?? 0) * 1000)) ms · vocale prima \(Int((r.v ?? 0) * 1000)) ms"
        case .sz: return "voce nel \(Int(r.p * 100))% della consonante"
        case .ptk: return "ritardo della voce (VOT) \(Int(r.p * 1000)) ms"
        }
    }
}

enum Verdict { case top, quasi, no }

enum Catalog {
    static let items: [Item] = {
        var out: [Item] = []
        for x in Content.words {
            out.append(Item(id: "eo:" + x.w, m: .eo, f: (x.v == "e" || x.v == "E") ? "E" : "O", w: x.w, ipa: x.ipa,
                            t: x.v == "e" || x.v == "o", note: x.note, pair: x.pair.map { "eo:" + $0 }, v: x.v))
        }
        for (a, b) in Content.doppie {
            out.append(Item(id: "dop:" + a.0, m: .dop, f: "D", w: a.0, ipa: a.1, t: true, pair: "dop:" + b.0))
            out.append(Item(id: "dop:" + b.0, m: .dop, f: "D", w: b.0, ipa: b.1, t: false, pair: "dop:" + a.0))
        }
        for (i, r) in Content.radd.enumerated() {
            out.append(Item(id: "rs:" + r.0, m: .rs, f: "R", w: r.0, ipa: r.1, t: !r.2, pair: i < 10 ? "rs:" + Content.radd[i ^ 1].0 : nil))
        }
        for r in Content.sz { out.append(Item(id: "sz:" + r.0, m: .sz, f: r.3, w: r.0, ipa: r.1, t: r.2)) }
        for r in Content.ptk { out.append(Item(id: "ptk:" + r.0, m: .ptk, f: "P", w: r.0, ipa: r.1, t: true)) }
        return out
    }()
    static let byId: [String: Item] = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
    static let lexById: [String: LexEntry] = Dictionary(uniqueKeysWithValues: Content.lessico.map { ($0.id, $0) })
}
