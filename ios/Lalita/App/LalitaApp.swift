import SwiftUI

@main
struct LalitaApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
        .onChange(of: scenePhase) { _, phase in
            model.scenePhaseChanged(phase)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        if let error = model.libraryError {
            ContentUnavailableView("Shlokas unavailable", systemImage: "exclamationmark.triangle", description: Text(error))
        } else {
            TabView(selection: $model.selectedTab) {
                ShlokaBrowserView()
                    .tabItem { Label("Shlokas", systemImage: "book") }
                    .tag(AppTab.shlokas)
                PracticeTab()
                    .tabItem { Label("Chant", systemImage: "waveform") }
                    .tag(AppTab.practice)
            }
        }
    }
}
