// Accento Zero – Testi
import SwiftUI

struct TextsView: View {
    @Environment(Store.self) private var store

    var body: some View {
        let today = Content.testi[Day.index % Content.testi.count]
        NavigationStack {
            List {
                Section {
                    NavigationLink { TextDetailView(text: today) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Testo del giorno · \(today.tema)").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                            Text(today.titolo).font(.title2.bold())
                            Text("Leggi ad alta voce, registra e riascolta. Tocca le espressioni evidenziate.").font(.subheadline).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                }
                Section("Tutti i testi") {
                    ForEach(Content.testi) { t in
                        NavigationLink { TextDetailView(text: t) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t.titolo)
                                    Text(t.tema).font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if store.s.read.contains(t.id) {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityLabel("letto")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Testi")
        }
    }
}

struct TextDetailView: View {
    let text: TextEntry
    @Environment(Store.self) private var store
    @Environment(AudioManager.self) private var audio
    @State private var selected: LexEntry? = nil
    @State private var clip: Clip? = nil
    @State private var recording = false
    @State private var errorText: String? = nil

    private var marked: AttributedString {
        var a = AttributedString(text.testo)
        let lower = text.testo.lowercased()
        var forms: [(String, String)] = []
        for l in Content.lessico {
            forms.append((l.w, l.id))
            for f in Content.forms[l.id] ?? [] { forms.append((f, l.id)) }
        }
        forms.sort { $0.0.count > $1.0.count }
        var taken: [Range<String.Index>] = []
        for (f, id) in forms {
            var start = lower.startIndex
            while let r = lower.range(of: f.lowercased(), range: start..<lower.endIndex) {
                start = r.upperBound
                if taken.contains(where: { $0.overlaps(r) }) { continue }
                taken.append(r)
                let lo = lower.distance(from: lower.startIndex, to: r.lowerBound)
                let len = lower.distance(from: r.lowerBound, to: r.upperBound)
                let s = a.index(a.startIndex, offsetByCharacters: lo), e = a.index(s, offsetByCharacters: len)
                a[s..<e].link = URL(string: "lex://\(id)")
                a[s..<e].underlineStyle = .single
                a[s..<e].backgroundColor = Color.accentColor.opacity(0.14)
            }
        }
        return a
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(text.tema).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Text(marked)
                    .font(.title3)
                    .lineSpacing(6)
                    .tint(.primary)
                    .card(padding: 18)
                    .environment(\.openURL, OpenURLAction { url in
                        if url.scheme == "lex", let id = url.host, let l = Catalog.lexById[id] { selected = l }
                        return .handled
                    })
                if let e = errorText { Text(e).font(.subheadline).foregroundStyle(.red) }
                Text("La lettura di modello usa la voce italiana del telefono.").font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(text.titolo)
        .navigationBarTitleDisplayMode(.large)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Button { if audio.isSpeaking { audio.stopSpeaking() } else { audio.speak(text.testo) } } label: {
                        Label(audio.isSpeaking ? "Stop" : "Ascolta", systemImage: audio.isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    Button { if let c = clip { audio.play(c) } } label: {
                        Label("Riascoltati", systemImage: "play.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    .disabled(clip == nil)
                }
                .buttonStyle(.bordered).buttonBorderShape(.capsule)
                Button { toggleRecording() } label: {
                    Label(recording ? "Ferma la registrazione" : "Leggi e registra", systemImage: recording ? "stop.fill" : "mic.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(recording ? .red : .accentColor)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
        .sheet(item: $selected) { l in
            VStack(alignment: .leading, spacing: 12) {
                Text(l.w).font(.title2.bold())
                Text(l.def)
                Text(l.ex).italic().foregroundStyle(.secondary)
                HStack {
                    Button { audio.speak(l.w + ". " + l.ex) } label: { Label("Ascolta", systemImage: "speaker.wave.2.fill") }
                        .buttonStyle(.bordered).buttonBorderShape(.capsule)
                    Button { store.addToReview(l.id) } label: {
                        Label(store.s.srs[l.id] == nil ? "Aggiungi al ripasso" : "Già nel ripasso", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).disabled(store.s.srs[l.id] != nil)
                }
                Spacer()
            }
            .padding(24)
            .presentationDetents([.height(260)])
        }
        .onDisappear { audio.stopSpeaking(); audio.stopRecording(); audio.stopPlayback() }
    }

    @MainActor
    private func toggleRecording() {
        if recording { audio.stopRecording(); return }
        errorText = nil
        recording = true
        Task { @MainActor in
            do {
                let c = try await audio.record(maxSec: 120, auto: false)
                recording = false
                if c.dead { errorText = "Il microfono non ha registrato audio. Riprova."; return }
                if Double(c.data.count) / c.rate > 1.5 {
                    clip = c
                    store.markRead(text.id)
                }
            } catch {
                recording = false
                errorText = error.localizedDescription
            }
        }
    }
}
