// Accento Zero – Lessico und Karteikarten
import SwiftUI

struct LexiconView: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(AudioManager.self) private var audio
    @State private var open: String? = nil

    var body: some View {
        let due = store.dueCards()
        let learned = Content.lessico.filter { (store.s.srs[$0.id]?.lv ?? 0) >= 4 }.count
        NavigationStack {
            List {
                Section {
                    HeroCard(colors: [Color(red: 0.49, green: 0.83, blue: 0.13), Color(red: 0.2, green: 0.78, blue: 0.35)]) {
                        Text("\(due.count) da ripassare").font(.title2.bold())
                        Text("\(learned) imparate · \(store.s.srs.count) viste · \(Content.lessico.count) in tutto").font(.subheadline).opacity(0.9)
                        WhiteButton(title: "Ripassa") { nav.flash = true }
                            .disabled(due.isEmpty).opacity(due.isEmpty ? 0.5 : 1)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
                Section {
                    ForEach(Content.lessico) { l in
                        Button { withAnimation { open = open == l.id ? nil : l.id } } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(l.w).fontWeight(.semibold)
                                    Spacer()
                                    tag(for: l.id)
                                }
                                if open == l.id {
                                    Text(l.def).font(.subheadline)
                                    Text(l.ex).font(.subheadline).italic().foregroundStyle(.secondary)
                                    HStack {
                                        Button { audio.speak(l.w + ". " + l.ex) } label: { Label("Ascolta", systemImage: "speaker.wave.2.fill") }
                                            .buttonStyle(.bordered).buttonBorderShape(.capsule)
                                        if store.s.srs[l.id] == nil {
                                            Button { store.addToReview(l.id) } label: { Label("Al ripasso", systemImage: "plus") }
                                                .buttonStyle(.bordered).buttonBorderShape(.capsule)
                                        }
                                    }
                                    .font(.subheadline)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Lessico")
        }
    }

    private func tag(for id: String) -> some View {
        var text = "nuova"
        var color = Color.gray
        if let st = store.s.srs[id] {
            if st.lv >= 4 { text = "imparata"; color = .green } else { text = "liv. \(st.lv)"; color = .blue }
        }
        return Text(text).font(.caption.weight(.semibold)).padding(.horizontal, 9).padding(.vertical, 3)
            .background(color.opacity(0.16), in: Capsule()).foregroundStyle(color)
    }
}

struct FlashcardView: View {
    @Environment(Store.self) private var store
    @Environment(AudioManager.self) private var audio
    @Environment(\.dismiss) private var dismiss
    @State private var queue: [String] = []
    @State private var shown = false
    @State private var done = 0
    @State private var again: Set<String> = []
    @State private var started = false

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Chiudi")
                Spacer()
                if !queue.isEmpty { Text("ancora \(queue.count)").font(.footnote).foregroundStyle(.secondary) }
            }
            .padding(.top, 8)
            if started && queue.isEmpty {
                Spacer()
                Text("Ripasso finito").font(.largeTitle.bold())
                Text("\(done) carte ripassate").foregroundStyle(.secondary)
                Spacer()
                Button { dismiss() } label: { Text("Torna al lessico").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
            } else if let id = queue.first, let l = Catalog.lexById[id] {
                Spacer()
                Text(l.w).font(.system(size: 40, weight: .bold, design: .rounded)).multilineTextAlignment(.center)
                Button { audio.speak(l.w) } label: { Label("Ascolta", systemImage: "speaker.wave.2.fill") }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule)
                if shown {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(l.def).font(.title3)
                        Text(l.ex).italic().foregroundStyle(.secondary)
                        Button { audio.speak(l.ex) } label: { Label("Ascolta l’esempio", systemImage: "speaker.wave.2") }
                            .font(.subheadline)
                    }
                    .card()
                }
                Spacer()
                if shown {
                    HStack(spacing: 10) {
                        gradeButton("Ancora", 0, prominent: false)
                        gradeButton("Difficile", 1, prominent: false)
                        gradeButton("Facile", 2, prominent: true)
                    }
                } else {
                    Button { withAnimation { shown = true } } label: {
                        Text("Mostra il significato").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .onAppear {
            if !started { queue = store.dueCards().shuffled(); started = true }
        }
        .onChange(of: queue.isEmpty) { _, empty in if empty && started { store.markLexDone() } }
    }

    @ViewBuilder private func gradeButton(_ title: String, _ g: Int, prominent: Bool) -> some View {
        if prominent {
            Button { grade(g) } label: { Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
        } else {
            Button { grade(g) } label: { Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
                .buttonStyle(.bordered).buttonBorderShape(.capsule)
        }
    }

    private func grade(_ g: Int) {
        guard let id = queue.first else { return }
        queue.removeFirst()
        store.grade(id, g)
        if g == 0 && !again.contains(id) { again.insert(id); queue.append(id) }
        done += 1
        shown = false
    }
}
