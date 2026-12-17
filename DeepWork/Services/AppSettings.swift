import Foundation

/// User preferences, persisted to UserDefaults.
final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var focusMinutes: Int { didSet { save(focusMinutes, "focusMinutes") } }
    @Published var shortBreakMinutes: Int { didSet { save(shortBreakMinutes, "shortBreakMinutes") } }
    @Published var longBreakMinutes: Int { didSet { save(longBreakMinutes, "longBreakMinutes") } }
    @Published var sessionsBeforeLongBreak: Int { didSet { save(sessionsBeforeLongBreak, "sessionsBeforeLongBreak") } }
    @Published var presetID: String { didSet { save(presetID, "presetID") } }
    @Published var autoStartBreaks: Bool { didSet { save(autoStartBreaks, "autoStartBreaks") } }
    @Published var autoStartFocus: Bool { didSet { save(autoStartFocus, "autoStartFocus") } }
    @Published var dailyGoalMinutes: Int { didSet { save(dailyGoalMinutes, "dailyGoalMinutes") } }
    @Published var themeID: String { didSet { save(themeID, "themeID") } }
    @Published var hapticsEnabled: Bool { didSet { save(hapticsEnabled, "hapticsEnabled") } }
    @Published var notificationsEnabled: Bool { didSet { save(notificationsEnabled, "notificationsEnabled") } }
    @Published var chimeEnabled: Bool { didSet { save(chimeEnabled, "chimeEnabled") } }

    init() {
        defaults.register(defaults: [
            "focusMinutes": 25,
            "shortBreakMinutes": 5,
            "longBreakMinutes": 15,
            "sessionsBeforeLongBreak": 4,
            "presetID": "classic",
            "autoStartBreaks": true,
            "autoStartFocus": false,
            "dailyGoalMinutes": 120,
            "themeID": "midnight",
            "hapticsEnabled": true,
            "notificationsEnabled": true,
            "chimeEnabled": true
        ])
        focusMinutes = defaults.integer(forKey: "focusMinutes")
        shortBreakMinutes = defaults.integer(forKey: "shortBreakMinutes")
        longBreakMinutes = defaults.integer(forKey: "longBreakMinutes")
        sessionsBeforeLongBreak = defaults.integer(forKey: "sessionsBeforeLongBreak")
        presetID = defaults.string(forKey: "presetID") ?? "classic"
        autoStartBreaks = defaults.bool(forKey: "autoStartBreaks")
        autoStartFocus = defaults.bool(forKey: "autoStartFocus")
        dailyGoalMinutes = defaults.integer(forKey: "dailyGoalMinutes")
        themeID = defaults.string(forKey: "themeID") ?? "midnight"
        hapticsEnabled = defaults.bool(forKey: "hapticsEnabled")
        notificationsEnabled = defaults.bool(forKey: "notificationsEnabled")
        chimeEnabled = defaults.bool(forKey: "chimeEnabled")
    }

    func duration(for phase: Phase) -> TimeInterval {
        switch phase {
        case .focus: return TimeInterval(max(1, focusMinutes) * 60)
        case .shortBreak: return TimeInterval(max(1, shortBreakMinutes) * 60)
        case .longBreak: return TimeInterval(max(1, longBreakMinutes) * 60)
        }
    }

    func apply(_ preset: TimerPreset) {
        presetID = preset.id
        focusMinutes = preset.focus
        shortBreakMinutes = preset.shortBreak
        longBreakMinutes = preset.longBreak
    }

    private func save(_ value: Any, _ key: String) {
        defaults.set(value, forKey: key)
    }
}
