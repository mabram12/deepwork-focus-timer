import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var premium: PremiumStore
    @EnvironmentObject private var store: SessionStore
    @Environment(\.theme) private var theme
    @State private var showPaywall = false
    @State private var confirmReset = false
    @State private var versionTaps = 0

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            Form {
                premiumSection
                timerSection
                goalSection
                themeSection
                feedbackSection
                aboutSection
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .confirmationDialog("Delete all focus history?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Delete history", role: .destructive) { store.clearAll() }
            } message: {
                Text("This can't be undone.")
            }
        }
    }

    @ViewBuilder
    private var premiumSection: some View {
        Section {
            if premium.isPremium {
                Label("Premium unlocked. Thank you!", systemImage: "crown.fill")
                    .foregroundStyle(theme.accent)
            } else {
                Button { showPaywall = true } label: {
                    HStack {
                        Label("Unlock Premium", systemImage: "crown.fill")
                        Spacer()
                        Text(premium.priceText).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var timerSection: some View {
        Section("Timer") {
            ForEach(TimerPreset.all) { preset in
                let locked = preset.isPremium && !premium.isPremium
                Button {
                    if locked { showPaywall = true } else { settings.apply(preset) }
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(preset.name).foregroundStyle(.primary)
                            Text(preset.summary).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if locked { ProBadge() }
                        if settings.presetID == preset.id {
                            Image(systemName: "checkmark").foregroundStyle(theme.accent)
                        }
                    }
                }
            }

            if premium.isPremium {
                Stepper("Focus: \(settings.focusMinutes) min", value: customBinding(\.focusMinutes), in: 5...180, step: 5)
                Stepper("Short break: \(settings.shortBreakMinutes) min", value: customBinding(\.shortBreakMinutes), in: 1...60)
                Stepper("Long break: \(settings.longBreakMinutes) min", value: customBinding(\.longBreakMinutes), in: 5...90, step: 5)
            } else {
                Button { showPaywall = true } label: {
                    HStack {
                        Text("Custom durations").foregroundStyle(.primary)
                        Spacer()
                        ProBadge()
                    }
                }
            }

            Stepper("Long break every \(settings.sessionsBeforeLongBreak) sessions",
                    value: $settings.sessionsBeforeLongBreak, in: 2...8)
            Toggle("Auto-start breaks", isOn: $settings.autoStartBreaks)
            Toggle("Auto-start focus", isOn: $settings.autoStartFocus)
        }
    }

    /// Editing a duration by hand switches the preset to "custom".
    private func customBinding(_ keyPath: ReferenceWritableKeyPath<AppSettings, Int>) -> Binding<Int> {
        Binding(get: { settings[keyPath: keyPath] },
                set: { settings[keyPath: keyPath] = $0; settings.presetID = "custom" })
    }

    private var goalSection: some View {
        Section("Daily goal") {
            Stepper("\(settings.dailyGoalMinutes) minutes a day", value: $settings.dailyGoalMinutes, in: 15...600, step: 15)
        }
    }

    private var themeSection: some View {
        Section("Theme") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(Theme.all) { t in
                        themeSwatch(t)
                    }
                }
                .padding(.vertical, 6)
            }
        }
    }

    private func themeSwatch(_ t: Theme) -> some View {
        let locked = t.isPremium && !premium.isPremium
        let selected = theme.id == t.id
        return Button {
            if locked { showPaywall = true } else { settings.themeID = t.id }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(t.gradient)
                        .frame(width: 64, height: 84)
                    Circle().stroke(t.accent, lineWidth: 5).frame(width: 30, height: 30)
                    if locked {
                        Image(systemName: "lock.fill").font(.caption).foregroundStyle(t.text)
                            .offset(y: 30)
                    }
                }
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(selected ? theme.accent : Color.primary.opacity(0.1), lineWidth: selected ? 3 : 1))
                Text(t.name).font(.caption).foregroundStyle(.primary)
            }
        }
        .buttonStyle(.plain)
    }

    private var feedbackSection: some View {
        Section("Alerts") {
            Toggle("Notifications when a phase ends", isOn: $settings.notificationsEnabled)
            Toggle("Chime", isOn: $settings.chimeEnabled)
            Toggle("Haptics", isOn: $settings.hapticsEnabled)
        }
    }

    private var aboutSection: some View {
        Section {
            if !premium.isPremium || premium.devUnlock {
                Button("Restore purchases") { Task { await premium.restore() } }
            }
            Button("Delete focus history", role: .destructive) { confirmReset = true }
            HStack {
                Text("Version")
                Spacer()
                Text(version).foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                versionTaps += 1
                if versionTaps >= 7 {
                    versionTaps = 0
                    premium.devUnlock.toggle()
                    premium.message = premium.devUnlock
                        ? "Developer unlock on: Premium features enabled for testing."
                        : "Developer unlock off."
                }
            }
        } footer: {
            Text("Deep Work keeps all your data on this device.")
        }
        .alert("Deep Work", isPresented: messageBinding) {
            Button("OK", role: .cancel) { premium.message = nil }
        } message: {
            Text(premium.message ?? "")
        }
    }

    private var messageBinding: Binding<Bool> {
        Binding(get: { premium.message != nil && !showPaywall }, set: { if !$0 { premium.message = nil } })
    }
}
