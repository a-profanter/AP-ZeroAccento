// Accento Zero – Übungssession
import SwiftUI
import UIKit

struct PracticeView: View {
    let config: SessionConfig
    @Environment(Store.self) private var store
    @Environment(AudioManager.self) private var audio
    @Environment(\.dismiss) private var dismiss

    enum Phase { case ask, recording, analyzing, feedback, end }
    @State private var idx = 0
    @State private var phase: Phase = .ask
    @State private var measure: Measure? = nil
    @State private var verdict: Verdict = .no
    @State private var errorText: String? = nil
    @State private var lastClip: Clip? = nil
    @State private var results: [Int: Verdict] = [:]
    @State private var points = 0
    @State private var combo = 0

    private var item: Item { config.items[min(idx, config.items.count - 1)] }
    private var isDiag: Bool { config.kind == .diag }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if config.items.isEmpty {
                Spacer(); Text("Nessun esercizio disponibile.").frame(maxWidth: .infinity); Spacer()
            } else if phase == .end {
                endView
            } else if phase == .feedback, let m = measure {
                feedbackView(m)
            } else {
                askView
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .onDisappear { audio.stopRecording(); audio.stopSpeaking(); audio.stopPlayback() }
    }

    // MARK: Teile

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Button { close() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Chiudi")
                if phase != .end && !config.items.isEmpty {
                    if config.items.count <= 14 { SegmentBar(count: config.items.count, index: idx) }
                    else { ProgressView(value: Double(idx + 1), total: Double(config.items.count)) }
                    Text("\(idx + 1)/\(config.items.count)").font(.footnote).foregroundStyle(.secondary).monospacedDigit()
                } else { Spacer() }
            }
            if phase != .end && !config.items.isEmpty {
                Text("\(config.title) · \(item.m.name)" + (isDiag ? "" : " · \(points) punti"))
                    .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            }
        }
        .padding(.top, 8)
    }

    private var askView: some View {
        VStack(spacing: 14) {
            Spacer()
            if let pair = item.pair, isPairAdjacent(pair) {
                Text("coppia minima").font(.footnote.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill), in: Capsule())
            }
            Text(item.w).font(.system(size: item.w.count > 9 ? 50 : 66, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center).minimumScaleFactor(0.6).lineLimit(2)
            Text(subtitle).font(.body).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if !isDiag {
                Button { audio.speak(item.w) } label: {
                    Label(item.m == .eo || item.m == .sz ? "Ascolta (voce sintetica)" : "Ascolta", systemImage: "speaker.wave.2.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered).buttonBorderShape(.capsule).disabled(phase != .ask)
            }
            Spacer()
            if let e = errorText {
                Text(e).multilineTextAlignment(.center).card().transition(.opacity)
            }
            if phase == .analyzing {
                ProgressView("Analizzo…").frame(height: 92)
            } else {
                MicButton(recording: phase == .recording) { tapMic() }
            }
            Text(phase == .recording ? "Sto ascoltando…" : "Tocca e pronuncia").font(.subheadline).foregroundStyle(.secondary)
            if !isDiag {
                Button { advance() } label: { Text("Salta").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule).disabled(phase != .ask)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var subtitle: String {
        if isDiag { return "leggi come in dizione" }
        let ipa = store.s.showIPA ? "[\(item.ipa)] · " : ""
        return ipa + (item.note ?? item.label)
    }

    private func feedbackView(_ m: Measure) -> some View {
        let t = store.threshold(item.m, item.f)
        return ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 4) {
                    Text(item.w).font(.system(size: 44, weight: .bold, design: .rounded)).minimumScaleFactor(0.6).lineLimit(1)
                    Text("[\(item.ipa)] · \(item.label)").foregroundStyle(.secondary)
                }
                .padding(.top, 6)
                VStack(alignment: .leading, spacing: 10) {
                    Text(verdict == .top ? "Perfetto!" : verdict == .quasi ? "Quasi." : "Non ancora.")
                        .font(.title.bold())
                        .foregroundStyle(verdict == .top ? Color.green : verdict == .quasi ? Color.orange : Color.red)
                    MeterView(item: item, p: m.p, threshold: t, verdict: verdict)
                    Text(item.tip(verdict))
                    Text("\(item.detail(m)) · soglia \(item.m.show(t))").font(.caption).foregroundStyle(.secondary)
                    if let t0 = m.t0, let t1 = m.t1, let clip = lastClip {
                        Button { audio.playSegment(clip, t0: t0, t1: t1) } label: {
                            Label("Ascolta il suono misurato", systemImage: "play.fill").font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.bordered).buttonBorderShape(.capsule)
                    }
                }
                .card(padding: 18)
                if combo >= 3 {
                    Label("\(combo) di fila", systemImage: "flame.fill").font(.headline).foregroundStyle(.orange)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Button { if let c = lastClip { audio.play(c) } } label: {
                        Label("La tua voce", systemImage: "play.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    Button { audio.speak(item.w) } label: {
                        Label("Modello", systemImage: "speaker.wave.2.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                }
                .buttonStyle(.bordered).buttonBorderShape(.capsule)
                Button { retry() } label: { Text("Riprova").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule)
                Button { advance() } label: {
                    Text(idx + 1 < config.items.count ? "Avanti" : "Fine").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
            }
            .padding(.top, 8)
            .background(Color(.systemGroupedBackground))
        }
    }

    private var endView: some View {
        let vs = Array(results.values)
        let ok = vs.filter { $0 != .no }.count
        let bad = results.filter { $0.value == .no }.map { config.items[$0.key].id }
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if isDiag {
                    Text("Diagnosi fatta").font(.largeTitle.bold())
                    HStack(spacing: 12) {
                        statCard("e · é / è", store.stats(.eo, "E"))
                        statCard("o · ó / ò", store.stats(.eo, "O"))
                    }
                    let errs = store.errorIDs(.eo)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(errs.isEmpty ? "Nessuna parola sbagliata" : "Le tue parole sbagliate").font(.headline)
                        if !errs.isEmpty { ChipsView(ids: errs) }
                    }
                    .card()
                    Text("La soglia tra chiusa e aperta viene dalla tua voce. Più ti alleni, più diventa precisa.")
                        .font(.subheadline).foregroundStyle(.secondary)
                } else {
                    Text(!vs.isEmpty && Double(ok) / Double(vs.count) >= 0.8 ? "Bravissimo!" : "Fatto!").font(.largeTitle.bold())
                    HStack(spacing: 12) {
                        VStack(alignment: .leading) { Text("Punti").font(.footnote.weight(.semibold)).foregroundStyle(.secondary); Text("+\(points)").font(.title.bold()) }.card()
                        VStack(alignment: .leading) { Text("Giuste").font(.footnote.weight(.semibold)).foregroundStyle(.secondary); Text("\(ok)/\(vs.count)").font(.title.bold()) }.card()
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack { Text("Livello \(store.level)").bold(); Spacer(); Text("\(store.s.xp) punti").foregroundStyle(.secondary) }
                        ProgressView(value: max(0, min(1, store.levelProgress)))
                    }
                    .card()
                    if !bad.isEmpty {
                        VStack(alignment: .leading, spacing: 10) { Text("Da ripetere").font(.headline); ChipsView(ids: bad) }.card()
                    }
                }
                if let st = store.currentStage {
                    let p = store.progress(st)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Percorso · prossima tappa").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        HStack { Text(st.title).bold(); Spacer(); Text("\(p.n)/\(p.need)").foregroundStyle(Color.accentColor) }
                    }
                    .card()
                }
            }
            .padding(.top, 8)
        }
        .safeAreaInset(edge: .bottom) {
            Button { close() } label: { Text("Torna a Oggi").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                .padding(.top, 8)
        }
    }

    private func statCard(_ title: String, _ s: Stats) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            Text(s.acc.map { "\(Int($0 * 100))%" } ?? "–").font(.title.bold())
            Text(s.kons.map { "costanza " + $0 } ?? " ").font(.caption).foregroundStyle(.secondary)
        }
        .card()
    }

    // MARK: Ablauf

    private func isPairAdjacent(_ pair: String) -> Bool {
        (idx > 0 && config.items[idx - 1].id == pair) || (idx + 1 < config.items.count && config.items[idx + 1].id == pair)
    }

    @MainActor
    private func tapMic() {
        if phase == .recording { audio.stopRecording(); return }
        guard phase == .ask else { return }
        errorText = nil
        phase = .recording
        let it = item, cal = store.s.cal
        Task { @MainActor in
            do {
                let clip = try await audio.record(maxSec: 3.5)
                lastClip = clip
                phase = .analyzing
                let res = await Task.detached(priority: .userInitiated) { Analyzer.measure(it, clip, cal: cal) }.value
                switch res {
                case .failure(let e):
                    errorText = message(e)
                    phase = .ask
                case .success(let m):
                    measure = m
                    let (v, pts) = store.record(it, m, kind: config.kind)
                    if isDiag { results[idx] = .top; advance(); return }
                    verdict = v
                    results[idx] = v
                    points += pts
                    combo = v == .no ? 0 : combo + 1
                    UINotificationFeedbackGenerator().notificationOccurred(v == .top ? .success : v == .quasi ? .warning : .error)
                    phase = .feedback
                }
            } catch {
                errorText = error.localizedDescription
                phase = .ask
            }
        }
    }

    private func message(_ e: MeasureError) -> String {
        switch e {
        case .dead: return "Il microfono non ha registrato audio. Riprova."
        case .silence: return "Non ho sentito niente. Avvicina il telefono e riprova."
        case .novowel: return "Non riesco a misurare bene. Parla chiaro e un po’ più lentamente."
        }
    }

    private func retry() {
        audio.stopPlayback(); audio.stopSpeaking()
        measure = nil; errorText = nil; phase = .ask
    }

    private func advance() {
        audio.stopSpeaking(); audio.stopPlayback()
        measure = nil; errorText = nil
        if idx + 1 < config.items.count {
            idx += 1
            phase = .ask
        } else {
            store.finishSession(config, verdicts: Array(results.values))
            phase = .end
        }
    }

    private func close() {
        audio.stopRecording(); audio.stopSpeaking(); audio.stopPlayback()
        dismiss()
    }
}
