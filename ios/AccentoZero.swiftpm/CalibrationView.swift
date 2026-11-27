// Accento Zero – Kalibrierung mit i, a, u
import SwiftUI
import UIKit

struct CalibrationView: View {
    @Environment(Store.self) private var store
    @Environment(AudioManager.self) private var audio
    @Environment(\.dismiss) private var dismiss

    private let steps: [(String, String)] = [("iii", "come in «vino», tenuta"), ("aaa", "come in «casa», tenuta"), ("uuu", "come in «luna», tenuta")]
    @State private var step = 0
    @State private var got: [Formant] = []
    @State private var recording = false
    @State private var busy = false
    @State private var message: String? = nil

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
            Text(steps[step].0).font(.system(size: 72, weight: .bold, design: .rounded))
            Text(steps[step].1 + " · circa 1 secondo").foregroundStyle(.secondary)
            Spacer()
            if let m = message { Text(m).multilineTextAlignment(.center).card() }
            if busy { ProgressView().frame(height: 92) } else { MicButton(recording: recording) { tap() } }
            Text("Tocca e parla. Si ferma da solo.").font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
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
                let f = await Task.detached(priority: .userInitiated) { () -> Formant? in
                    if clip.dead || !clip.started { return nil }
                    return DSP.calibVowel(DSP.resample(clip.data, from: clip.rate))
                }.value
                busy = false
                guard let f = f else {
                    message = clip.dead ? "Il microfono non ha registrato audio. Riprova." : "Non ho misurato la vocale. Tienila più a lungo e più forte."
                    return
                }
                got.append(f)
                if step < 2 { step += 1; return }
                let cal = Calib(i: got[0], a: got[1], u: got[2])
                if !cal.isValid {
                    got = []; step = 0
                    message = "Le tre vocali non tornano. Riproviamo, con vocali ben distinte."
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
