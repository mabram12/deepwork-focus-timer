import SwiftUI

struct Theme: Identifiable, Equatable {
    let id: String
    let name: String
    let top: Color
    let bottom: Color
    let accent: Color
    let breakAccent: Color
    let text: Color
    let isDark: Bool
    let isPremium: Bool

    var gradient: LinearGradient {
        LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
    }

    static let midnight = Theme(id: "midnight", name: "Midnight",
                                top: Color(hex: 0x18163A), bottom: Color(hex: 0x3E2C78),
                                accent: Color(hex: 0x7C94FF), breakAccent: Color(hex: 0x5EE6B5),
                                text: .white, isDark: true, isPremium: false)

    static let all: [Theme] = [
        midnight,
        Theme(id: "paper", name: "Paper",
              top: Color(hex: 0xFBF8F2), bottom: Color(hex: 0xEDE6D8),
              accent: Color(hex: 0xE2553F), breakAccent: Color(hex: 0x3A8F6B),
              text: Color(hex: 0x2B2622), isDark: false, isPremium: false),
        Theme(id: "forest", name: "Forest",
              top: Color(hex: 0x0E2219), bottom: Color(hex: 0x1F4A35),
              accent: Color(hex: 0x8BE08F), breakAccent: Color(hex: 0xF4D35E),
              text: .white, isDark: true, isPremium: true),
        Theme(id: "sunset", name: "Sunset",
              top: Color(hex: 0x2B1036), bottom: Color(hex: 0xC2475A),
              accent: Color(hex: 0xFFB36B), breakAccent: Color(hex: 0x9EE7FF),
              text: .white, isDark: true, isPremium: true),
        Theme(id: "ocean", name: "Ocean",
              top: Color(hex: 0x05233F), bottom: Color(hex: 0x0B6E8E),
              accent: Color(hex: 0x6FF2E8), breakAccent: Color(hex: 0xFFD166),
              text: .white, isDark: true, isPremium: true),
        Theme(id: "mono", name: "Mono",
              top: Color(hex: 0x000000), bottom: Color(hex: 0x1C1C1E),
              accent: Color(hex: 0xFFFFFF), breakAccent: Color(hex: 0x8E8E93),
              text: .white, isDark: true, isPremium: true),
        Theme(id: "sakura", name: "Sakura",
              top: Color(hex: 0xFFF1F4), bottom: Color(hex: 0xF7D3DE),
              accent: Color(hex: 0xD6457A), breakAccent: Color(hex: 0x5A8DD6),
              text: Color(hex: 0x3A1E2A), isDark: false, isPremium: true)
    ]

    /// Returns the saved theme, falling back to Midnight if it is locked.
    static func resolve(_ id: String, premium: Bool) -> Theme {
        guard let t = all.first(where: { $0.id == id }) else { return midnight }
        return (t.isPremium && !premium) ? midnight : t
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue: Theme = .midnight
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}
