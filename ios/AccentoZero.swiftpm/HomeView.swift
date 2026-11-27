// Accento Zero – Oggi
import SwiftUI

struct HomeView: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(AudioManager.self) private var audio

    var body: some View {
        let g = store.goals
        let errs = Array(store.errorIDs().prefix(8))
        let w = store.weakest()
        let word = Content.lessico[Day.index % Content.lessico.count]
        let txt = Content.testi[Day.index % Content.testi.count]
        let due = store.dueCards().count

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "it_IT"))))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                        .padding(.top, -8)

                    // Tagesziele
                    HStack(spacing: 18) {
                        RingsView(values: [g.pron, g.lex ? 1 : 0, g.read ? 1 : 0])
                        VStack(alignment: .leading, spacing: 8) {
                            goalLine("Pronuncia", "\(g.pronN)/2 sessioni", Color(red: 0.98, green: 0.07, blue: 0.31))
                            goalLine("Lessico", g.lex ? "ripasso fatto" : "\(due) da ripassare", Color(red: 0.49, green: 0.83, blue: 0.13))
                            goalLine("Lettura", g.read ? "testo letto" : "testo da leggere", Color(red: 0, green: 0.78, blue: 0.85))
                        }
                    }
                    .card()

                    // Percorso
                    if let st = store.currentStage {
                        let p = store.progress(st)
                        HeroCard(colors: [Color(red: 1, green: 0.42, blue: 0.24), Color(red: 1, green: 0.18, blue: 0.33)]) {
                            HStack {
                                Text("Percorso · tappa \((store.stages.firstIndex(where: { $0.id == st.id }) ?? 0) + 1) di \(store.stages.count)")
                                    .font(.footnote.weight(.semibold)).opacity(0.85)
                                Spacer()
                                Text("\(p.n)/\(p.need)").font(.subheadline.weight(.semibold))
                            }
                            Text(st.title).font(.title.bold())
                            Text(store.describe(st)).font(.subheadline)
                            WhiteButton(title: buttonTitle(st)) { nav.run(st.action, store: store) }
                        }
                    }

                    // Allenamento misto
                    HeroCard(colors: [Color(red: 0.24, green: 0.55, blue: 1), Color(red: 0.37, green: 0.36, blue: 0.9)]) {
                        HStack {
                            Text("Allenamento misto").font(.footnote.weight(.semibold)).opacity(0.85)
                            Spacer()
                            Text("12 esercizi · 5 min").font(.subheadline.weight(.semibold))
                        }
                        Text("Focus: \(w.long)").font(.title2.bold())
                        Text(errs.isEmpty ? "Un mix di tutti i moduli." : "Con le tue parole difficili: " + errs.prefix(3).compactMap { Catalog.byId[$0]?.w }.joined(separator: ", "))
                            .font(.subheadline)
                        Button { nav.run(.mixed, store: store) } label: {
                            Text("Inizia").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(.white.opacity(0.22), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Text("Moduli").font(.title3.bold()).padding(.top, 4)
                    VStack(spacing: 0) {
                        ForEach(Module.allCases) { m in
                            Button { nav.run(.mod(m), store: store) } label: { moduleRow(m) }.buttonStyle(.plain)
                            if m != Module.allCases.last { Divider().padding(.leading, 62) }
                        }
                    }
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    Text("Ogni giorno").font(.title3.bold()).padding(.top, 4)
                    VStack(spacing: 0) {
                        Button { audio.speak(word.w + ". " + word.ex) } label: {
                            row(icon: "speaker.wave.2.fill", color: .purple, title: word.w, sub: word.def, chevron: false)
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 62)
                        NavigationLink { TextDetailView(text: txt) } label: {
                            row(icon: "text.alignleft", color: .cyan, title: txt.titolo, sub: "Testo del giorno · " + txt.tema, chevron: true)
                        }.buttonStyle(.plain)
                        Divider().padding(.leading, 62)
                        Button { nav.tab = 2 } label: {
                            row(icon: "book.fill", color: .green, title: "Lessico", sub: "\(due) da ripassare", chevron: true)
                        }.buttonStyle(.plain)
                    }
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    if !errs.isEmpty {
                        Text("Da sistemare").font(.title3.bold()).padding(.top, 4)
                        ChipsView(ids: errs).card()
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack { Text("Livello \(store.level)").bold(); Spacer(); Text("\(store.s.xp) punti").foregroundStyle(.secondary) }
                        ProgressView(value: max(0, min(1, store.levelProgress)))
                    }
                    .card()
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Oggi")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Label("\(store.streak)", systemImage: "flame.fill").labelStyle(.titleAndIcon).foregroundStyle(.orange)
                        .accessibilityLabel("\(store.streak) giorni di fila")
                }
            }
        }
    }

    private func buttonTitle(_ st: Stage) -> String {
        switch st.action {
        case .calib: return "Calibra"
        case .diag: return "Inizia la diagnosi"
        default: return "Inizia la sessione"
        }
    }

    private func goalLine(_ title: String, _ sub: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.footnote.weight(.semibold)).foregroundStyle(c)
            Text(sub).font(.subheadline)
        }
    }

    private func moduleRow(_ m: Module) -> some View {
        let s = store.stats(m)
        let sub = !store.available(m) ? "serve la calibrazione" : s.acc == nil ? "nuovo" : "\(Int((s.acc ?? 0) * 100))% giuste"
        return HStack(spacing: 14) {
            ModuleIcon(m: m)
            VStack(alignment: .leading, spacing: 2) {
                Text(m.long)
                Text(sub).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private func row(icon: String, color: Color, title: String, sub: String, chevron: Bool) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                .frame(width: 32, height: 32).background(color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(sub).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.leading)
            }
            Spacer()
            if chevron { Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary) }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}
