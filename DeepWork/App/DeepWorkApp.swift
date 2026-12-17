import SwiftUI

@main
struct DeepWorkApp: App {
    @StateObject private var settings: AppSettings
    @StateObject private var store: SessionStore
    @StateObject private var timer: TimerEngine
    @StateObject private var sound: SoundEngine
    @StateObject private var premium: PremiumStore

    init() {
        let settings = AppSettings()
        let store = SessionStore()
        _settings = StateObject(wrappedValue: settings)
        _store = StateObject(wrappedValue: store)
        _timer = StateObject(wrappedValue: TimerEngine(settings: settings, store: store))
        _sound = StateObject(wrappedValue: SoundEngine())
        _premium = StateObject(wrappedValue: PremiumStore())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(store)
                .environmentObject(timer)
                .environmentObject(sound)
                .environmentObject(premium)
        }
    }
}
