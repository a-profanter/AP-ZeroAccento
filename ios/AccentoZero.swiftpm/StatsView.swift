// Accento Zero – Progressi und Impostazioni
import SwiftUI

struct StatsView: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(AudioManager.self) private var audio
    @State private var importing = false
    @State private var importText = ""
    @State private var importResult: String? = nil
    @State private var confirmReset = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        statTile("Livello", "\(store.level)")
                        statTile("Giorni di fila", "\(store.streak)")
                        statTile("Punti", "\(store.s.xp)")
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
                ForEach(Module.allCases) { m in
                    Section(m.long) {
                        ForEach(m.fams.indices, id: \.self) { i in
                            famRow(m, m.fams[i].0, m.fams[i].1)
                        }
                        let errs = store.errorIDs(m)
                        if !errs.isEmpty { ChipsView(ids: errs).padding(.vertical, 4) }
                    }
                }
                Section("Voce italiana") {
                    LabeledContent("Voce in uso", value: audio.voiceDescription)
                    Button("Prova la voce") { audio.speak("Ciao! Sono la voce di Accento Zero. Buon allenamento.") }
                    if !audio.hasHighQualityVoice {
                        Text("Per una voce più naturale scarica «Federica (Premium)» o «Alice (Migliorata)» in Impostazioni › Accessibilità › la sezione con «Voci» (in iOS 26 si chiama «Read & Speak», prima «Contenuto letto») › Voci › Italiano. L’app la usa in automatico.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section("Impostazioni") {
                    Toggle("Mostra trascrizione IPA", isOn: $store.s.showIPA)
                        .onChange(of: store.s.showIPA) { _, _ in store.save() }
                    Button("Calibra di nuovo la voce") { nav.calibrating = true }
                    Button("Diagnosi e / o") {
                        if store.calibrated { nav.session = store.makeSession(.diag) } else { nav.calibrating = true }
                    }
                    Button("Importa dati dalla web app") { importing = true }
                    ShareLink(item: store.exportJSON(), preview: SharePreview("Dati Accento Zero")) { Text("Esporta dati") }
                    Button("Cancella tutti i dati", role: .destructive) { confirmReset = true }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Progressi")
            .confirmationDialog("Cancellare tutti i dati?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Cancella", role: .destructive) { store.reset() }
            } message: { Text("Calibrazione, misure, lessico e progressi verranno eliminati.") }
            .sheet(isPresented: $importing) { importSheet }
        }
    }

    private func statTile(_ t: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(t).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            Text(v).font(.title.bold())
        }
        .card(padding: 14)
    }

    private func famRow(_ m: Module, _ f: String, _ name: String) -> some View {
        let s = store.stats(m, f)
        let t = store.threshold(m, f)
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                Group {
                    if s.acc == nil { Text("pochi dati") }
                    else if m == .ptk { Text("media \(Int((s.mean ?? 0) * 1000)) ms · obiettivo sotto 35") }
                    else if let gap = s.gap, let k = s.kons { Text("soglia \(m.show(t)) · distanza \(m.show(gap)) · costanza \(k)") }
                    else { Text("soglia \(m.show(t))") }
                }
                .font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            if let a = s.acc { Text("\(Int(a * 100))%").font(.headline) }
        }
    }

    private var importSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Nella web app apri Progressi › Copia dati, poi incolla qui il testo.").font(.subheadline).foregroundStyle(.secondary)
                TextEditor(text: $importText)
                    .font(.system(.footnote, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                if let r = importResult { Text(r).font(.subheadline.weight(.semibold)) }
            }
            .padding()
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Importa dati")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Chiudi") { importing = false; importResult = nil } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Importa") { importResult = store.importWeb(importText) }.disabled(importText.isEmpty)
                }
            }
        }
    }
}
