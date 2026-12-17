import Foundation

struct FocusSession: Codable, Identifiable, Hashable {
    var id = UUID()
    var start: Date
    var end: Date
    var duration: TimeInterval
    var intention: String

    var minutes: Double { duration / 60 }
}

enum Phase: String, Codable, CaseIterable {
    case focus, shortBreak, longBreak

    var title: String {
        switch self {
        case .focus: return "Focus"
        case .shortBreak: return "Short break"
        case .longBreak: return "Long break"
        }
    }

    var symbol: String {
        switch self {
        case .focus: return "brain.head.profile"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak: return "figure.walk"
        }
    }
}

struct TimerPreset: Identifiable, Equatable {
    let id: String
    let name: String
    let focus: Int
    let shortBreak: Int
    let longBreak: Int
    let isPremium: Bool

    var summary: String { "\(focus) / \(shortBreak) / \(longBreak) min" }

    static let all: [TimerPreset] = [
        TimerPreset(id: "classic", name: "Classic Pomodoro", focus: 25, shortBreak: 5, longBreak: 15, isPremium: false),
        TimerPreset(id: "sprint", name: "Sprint", focus: 15, shortBreak: 3, longBreak: 10, isPremium: false),
        TimerPreset(id: "deep", name: "Deep Work", focus: 50, shortBreak: 10, longBreak: 30, isPremium: true),
        TimerPreset(id: "ultra", name: "Ultradian", focus: 90, shortBreak: 20, longBreak: 30, isPremium: true)
    ]
}

enum AmbientSound: String, CaseIterable, Identifiable {
    case off, white, pink, brown, rain, ocean, fire, binaural

    var id: String { rawValue }

    var name: String {
        switch self {
        case .off: return "Silence"
        case .white: return "White noise"
        case .pink: return "Pink noise"
        case .brown: return "Brown noise"
        case .rain: return "Rain"
        case .ocean: return "Ocean waves"
        case .fire: return "Fireplace"
        case .binaural: return "Alpha binaural"
        }
    }

    var symbol: String {
        switch self {
        case .off: return "speaker.slash.fill"
        case .white: return "waveform"
        case .pink: return "waveform.path"
        case .brown: return "waveform.path.ecg"
        case .rain: return "cloud.rain.fill"
        case .ocean: return "water.waves"
        case .fire: return "flame.fill"
        case .binaural: return "headphones"
        }
    }

    var isPremium: Bool {
        switch self {
        case .off, .white, .brown: return false
        default: return true
        }
    }
}
