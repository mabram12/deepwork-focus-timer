import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var timer: TimerEngine
    @EnvironmentObject private var sound: SoundEngine
    @EnvironmentObject private var premium: PremiumStore
    @Environment(\.scenePhase) private var scenePhase

    private var theme: Theme { Theme.resolve(settings.themeID, premium: premium.isPremium) }

    var body: some View {
        TabView {
            TimerView()
                .tabItem { Label("Focus", systemImage: "timer") }
            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar.fill") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .environment(\.theme, theme)
        .tint(theme.accent)
        .preferredColorScheme(theme.isDark ? .dark : .light)
        .onAppear { sound.timerActive = timer.isRunning }
        .onChange(of: timer.isRunning) { running in
            sound.timerActive = running
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active { timer.refresh() }
        }
    }
}

/// Small "PRO" capsule used next to locked items.
struct ProBadge: View {
    @Environment(\.theme) private var theme
    var body: some View {
        Text("PRO")
            .font(.caption2.weight(.heavy))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(theme.accent.opacity(0.2), in: Capsule())
            .foregroundStyle(theme.accent)
    }
}
