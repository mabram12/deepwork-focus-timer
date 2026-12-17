import Foundation

struct DayTotal: Identifiable {
    let day: Date
    let minutes: Double
    var id: Date { day }
}

/// Stores completed focus sessions as JSON in the app's Documents folder.
final class SessionStore: ObservableObject {
    @Published private(set) var sessions: [FocusSession] = []

    private let url: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("sessions.json")
    private let calendar = Calendar.current

    init() { load() }

    func add(_ session: FocusSession) {
        sessions.append(session)
        save()
    }

    func clearAll() {
        sessions = []
        save()
    }

    // MARK: Stats

    func minutes(on day: Date) -> Double {
        sessions.filter { calendar.isDate($0.end, inSameDayAs: day) }.reduce(0) { $0 + $1.minutes }
    }

    var todayMinutes: Double { minutes(on: Date()) }
    var totalMinutes: Double { sessions.reduce(0) { $0 + $1.minutes } }
    var todaySessions: Int { sessions.filter { calendar.isDateInToday($0.end) }.count }

    func dailyTotals(days: Int) -> [DayTotal] {
        let today = calendar.startOfDay(for: Date())
        return (0..<days).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return DayTotal(day: day, minutes: minutes(on: day))
        }
    }

    /// Consecutive days with at least one session, counting back from today
    /// (or from yesterday if nothing has been logged yet today).
    var streak: Int {
        let days = Set(sessions.map { calendar.startOfDay(for: $0.end) })
        var cursor = calendar.startOfDay(for: Date())
        if !days.contains(cursor) {
            guard let y = calendar.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = y
        }
        var count = 0
        while days.contains(cursor) {
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return count
    }

    var bestDayMinutes: Double {
        let grouped = Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.end) }
        return grouped.values.map { $0.reduce(0) { $0 + $1.minutes } }.max() ?? 0
    }

    func csv() -> String {
        let f = ISO8601DateFormatter()
        var lines = ["start,end,minutes,intention"]
        for s in sessions.sorted(by: { $0.start < $1.start }) {
            let intention = s.intention.replacingOccurrences(of: "\"", with: "\"\"")
            lines.append("\(f.string(from: s.start)),\(f.string(from: s.end)),\(String(format: "%.1f", s.minutes)),\"\(intention)\"")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: Persistence

    private func load() {
        guard let data = try? Data(contentsOf: url) else { return }
        sessions = (try? JSONDecoder().decode([FocusSession].self, from: data)) ?? []
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(sessions) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
