// Accento Zero – Percorso guidato
import SwiftUI

struct PathView: View {
    @Environment(Store.self) private var store
    @Environment(Nav.self) private var nav

    var body: some View {
        let cur = store.currentStage
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Nove tappe, dall’accento al livello professionale. Ogni tappa si sblocca completando la precedente.")
                        .font(.subheadline).foregroundStyle(.secondary).padding(.bottom, 16)
                    ForEach(Array(store.stages.enumerated()), id: \.element.id) { i, st in
                        if i > 0 {
                            Rectangle().fill(Color(.separator)).frame(width: 2, height: 18).padding(.leading, 17)
                        }
                        stageRow(i, st, isCurrent: st.id == cur?.id)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Percorso")
        }
    }

    private func stageRow(_ i: Int, _ st: Stage, isCurrent: Bool) -> some View {
        let done = store.done(st), p = store.progress(st)
        return HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle().fill(done ? Color.green : isCurrent ? Color.accentColor : Color(.tertiarySystemFill)).frame(width: 36, height: 36)
                if done { Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(.white) }
                else if isCurrent { Text("\(i + 1)").font(.subheadline.bold()).foregroundStyle(.white) }
                else { Image(systemName: "lock.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary) }
            }
            .overlay(Circle().stroke(Color.accentColor.opacity(isCurrent ? 0.25 : 0), lineWidth: 5).padding(-3))
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(st.title).font(.headline)
                    Spacer()
                    if st.need > 1 || done {
                        Text(st.need > 1 ? "\(p.n)/\(p.need)" : "fatto")
                            .font(.footnote.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 4)
                            .background((done ? Color.green : isCurrent ? Color.accentColor : Color.gray).opacity(0.18), in: Capsule())
                            .foregroundStyle(done ? Color.green : isCurrent ? Color.accentColor : Color.secondary)
                    }
                }
                Text(store.describe(st)).font(.subheadline).foregroundStyle(.secondary)
                if isCurrent {
                    Button { nav.run(st.action, store: store) } label: {
                        Text("Inizia").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).padding(.top, 6)
                }
            }
            .card()
            .opacity(done || isCurrent ? 1 : 0.6)
        }
    }
}
