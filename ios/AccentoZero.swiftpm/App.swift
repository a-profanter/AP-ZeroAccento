// Accento Zero – Einstieg und Navigation
import SwiftUI
import Observation

@Observable
final class Nav {
    var tab = 0
    var session: SessionConfig? = nil
    var calibrating = false
    var flash = false

    func run(_ a: Stage.Action, store: Store) {
        switch a {
        case .calib: calibrating = true
        case .diag: session = store.makeSession(.diag)
        case .mod(let m):
            if store.available(m) { session = store.makeSession(.mod, m) } else { calibrating = true }
        case .mixed: session = store.makeSession(.mixed)
        }
    }
}

@main
struct AccentoZeroApp: App {
    @State private var store = Store()
    @State private var nav = Nav()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(nav)
                .environment(AudioManager.shared)
                .onAppear { AudioManager.shared.configureInBackground() }
        }
    }
}

struct RootView: View {
    @Environment(Nav.self) private var nav

    var body: some View {
        @Bindable var nav = nav
        TabView(selection: $nav.tab) {
            HomeView().tabItem { Label("Oggi", systemImage: "house.fill") }.tag(0)
            PathView().tabItem { Label("Percorso", systemImage: "flag.fill") }.tag(1)
            LexiconView().tabItem { Label("Lessico", systemImage: "book.fill") }.tag(2)
            TextsView().tabItem { Label("Testi", systemImage: "text.alignleft") }.tag(3)
            StatsView().tabItem { Label("Progressi", systemImage: "chart.bar.fill") }.tag(4)
        }
        .fullScreenCover(item: $nav.session) { cfg in PracticeView(config: cfg) }
        .fullScreenCover(isPresented: $nav.calibrating) { CalibrationView() }
        .fullScreenCover(isPresented: $nav.flash) { FlashcardView() }
    }
}
