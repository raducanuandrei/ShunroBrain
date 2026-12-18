import SwiftData
import SwiftUI

@main
struct ShunroBrainApp: App {
    @Environment(\.scenePhase) private var scenePhase

    private let modelContainer: ModelContainer
    @State private var languageManager = LanguageManager()
    @State private var store: ShunroStore

    @MainActor
    init() {
        let schema = Schema([DailyRecord.self, PracticeBest.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            self.modelContainer = container
            _store = State(initialValue: ShunroStore(context: container.mainContext))
        } catch {
            fatalError("Failed to initialize SHUNRO local SwiftData store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(languageManager)
                .environment(store)
                .preferredColorScheme(.light)
                .onAppear {
                    ConsentAndATTManager.shared.bootstrapIfNeeded()
                    ZenSoundEngine.shared.syncAmbientPlayback(isAppActive: true)
                }
        }
        .modelContainer(modelContainer)
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                ZenSoundEngine.shared.syncAmbientPlayback(isAppActive: false)
                AdMobManager.shared.noteDidEnterBackground()
            case .inactive:
                ZenSoundEngine.shared.syncAmbientPlayback(isAppActive: false)
            case .active:
                ZenSoundEngine.shared.syncAmbientPlayback(isAppActive: true)
                AdMobManager.shared.tryShowAppOpenOnForeground()
            default:
                break
            }
        }
    }
}
