// Accento Zero – Kalibrierung mit i, a, u
import SwiftUI
import UIKit

struct CalibrationView: View {
    @Environment(Store.self) private var store
    @Environment(AudioManager.self) private var audio
    @Environment(\.dismiss) private var dismiss

    private let steps: [(key: String, big: String, sub: String)] = [
        ("i", "iii", "come in «vino», tenuta"), ("a", "aaa", "come in «casa», tenuta"), ("u", "uuu", "come in «luna», tenuta")
    ]
    @State private var step = 0
    @State private var got: [String: Formant] = [:]
    @State private var recording = false
    @State private var busy = false
    @State private var message: String? = nil
    @State private var failed = false
    @State private var aBack: Formant? = nil

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                Button { audio.stopRecording(); dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Chiudi")
                SegmentBar(count: 3, index: step)
                Text("\(step + 1)/3").font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.top, 8)
            Text("Calibrazione").font(.footnote.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            Text(steps[step].big).font(.system(size: 72, weight: .bold, design: .rounded))
            Text(steps[step].sub + " · circa 1 secondo").foregroundStyle(.secondary)
            if !got.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(steps, id: \.key) { s in
                        if let f = got[s.key] {
                            Text("\(s.key): F1 \(Int(f.f1)) · F2 \(Int(f.f2))").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Spacer()
            if let m = message { Text(m).multilineTextAlignment(.center).card() }
            if failed {
                HStack(spacing: 8) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                        Button("Ripeti \(s.key)") { redo(i) }.buttonStyle(.bordered).buttonBorderShape(.capsule)
                    }
                }
                Button("Ricomincia da capo") { got = [:]; step = 0; failed = false; message = nil }
                    .font(.subheadline)
            } else {
                if busy { ProgressView().frame(height: 92) } else { MicButton(recording: recording) { tap() } }
                Text("Tocca e parla. Si ferma da solo.").font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private func redo(_ i: Int) {
        got[steps[i].key] = nil
        step = i
        failed = false
        message = nil
    }

    @MainActor
    private func tap() {
        if recording { audio.stopRecording(); return }
        message = nil
        recording = true
        Task { @MainActor in
            do {
                let clip = try await audio.record(maxSec: 2.5)
                recording = false
                busy = true
                let key = steps[step].key
                let res = await Task.detached(priority: .userInitiated) { () -> (Formant?, Formant?) in
                    if clip.dead || !clip.started { return (nil, nil) }
                    let x = DSP.resample(clip.data, from: clip.rate)
                    switch key {
                    case "u": return (DSP.calibVowel(x, back: true), nil)
                    case "a": return (DSP.calibVowel(x), DSP.calibVowel(x, back: true))
                    default: return (DSP.calibVowel(x), nil)
                    }
                }.value
                let f = res.0
                if key == "a" { aBack = res.1 }
                busy = false
                guard let f = f else {
                    message = clip.dead ? "Il microfono non ha registrato audio. Riprova." : "Non ho misurato la vocale. Tienila più a lungo e più forte."
                    return
                }
                got[steps[step].key] = f
                if let next = steps.indices.first(where: { got[steps[$0].key] == nil }) { step = next; return }
                guard let i = got["i"], let a = got["a"], let u = got["u"] else { return }
                let cal = Calib(i: i, a: a, u: u, aBack: aBack)
                if !cal.isValid {
                    failed = true
                    message = "Le vocali non tornano: " + cal.problems.joined(separator: "; ") + ". Ripeti quella che ti sembra meno netta."
                    return
                }
                store.s.cal = cal
                store.save()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                dismiss()
            } catch {
                recording = false; busy = false
                message = error.localizedDescription
            }
        }
    }
}
