import Foundation
import Combine
import UIKit
import AudioToolbox

/// Drives the focus / break cycle. Uses an absolute end date so the timer stays
/// correct when the app is backgrounded or suspended.
final class TimerEngine: ObservableObject {
    @Published private(set) var phase: Phase = .focus
    @Published private(set) var remaining: TimeInterval
    @Published private(set) var duration: TimeInterval
    @Published private(set) var isRunning = false
    @Published private(set) var focusCountInCycle = 0
    @Published var intention = ""

    private let settings: AppSettings
    private let store: SessionStore
    private var endDate: Date?
    private var startedAt: Date?
    private var ticker: AnyCancellable?
    private var settingsSub: AnyCancellable?

    var progress: Double { duration > 0 ? min(1, max(0, 1 - remaining / duration)) : 0 }
    var isFresh: Bool { !isRunning && remaining == duration }

    var timeString: String {
        let total = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    init(settings: AppSettings, store: SessionStore) {
        self.settings = settings
        self.store = store
        let d = settings.duration(for: .focus)
        duration = d
        remaining = d
        settingsSub = settings.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.settingsChanged() }
    }

    // MARK: Controls

    func toggle() { isRunning ? pause() : start() }

    func start() {
        if remaining <= 0 { remaining = duration }
        let now = Date()
        endDate = now.addingTimeInterval(remaining)
        if startedAt == nil { startedAt = now }
        isRunning = true
        startTicker()
        if settings.notificationsEnabled, let endDate {
            Notifier.requestAuthorizationIfNeeded()
            Notifier.schedule(at: endDate, finishing: phase)
        }
        haptic(.light)
    }

    func pause() {
        guard isRunning else { return }
        if let endDate { remaining = max(0, endDate.timeIntervalSinceNow) }
        isRunning = false
        endDate = nil
        ticker = nil
        Notifier.cancel()
        haptic(.light)
    }

    func reset() {
        pause()
        remaining = duration
        startedAt = nil
    }

    func skip() {
        pause()
        advance(completed: false)
    }

    /// Call when the app returns to the foreground.
    func refresh() { tick() }

    // MARK: Internals

    private func startTicker() {
        ticker = Timer.publish(every: 0.25, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    private func tick() {
        guard isRunning, let endDate else { return }
        remaining = max(0, endDate.timeIntervalSinceNow)
        if remaining <= 0 { finishPhase(endedAt: endDate) }
    }

    private func finishPhase(endedAt end: Date) {
        ticker = nil
        isRunning = false
        endDate = nil
        if phase == .focus {
            let start = startedAt ?? end.addingTimeInterval(-duration)
            store.add(FocusSession(start: start, end: end, duration: duration,
                                   intention: intention.trimmingCharacters(in: .whitespacesAndNewlines)))
        }
        if settings.chimeEnabled { AudioServicesPlaySystemSound(1013) }
        if settings.hapticsEnabled { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        advance(completed: true)
    }

    private func advance(completed: Bool) {
        switch phase {
        case .focus:
            if completed { focusCountInCycle += 1 }
            phase = focusCountInCycle >= settings.sessionsBeforeLongBreak ? .longBreak : .shortBreak
        case .longBreak:
            focusCountInCycle = 0
            phase = .focus
        case .shortBreak:
            phase = .focus
        }
        duration = settings.duration(for: phase)
        remaining = duration
        startedAt = nil
        let auto = phase == .focus ? settings.autoStartFocus : settings.autoStartBreaks
        if completed && auto { start() }
    }

    private func settingsChanged() {
        let newDuration = settings.duration(for: phase)
        guard newDuration != duration else { return }
        if isFresh {
            duration = newDuration
            remaining = newDuration
        }
    }

    private func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard settings.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
