import SwiftUI
import Charts

struct StatsView: View {
    @EnvironmentObject private var store: SessionStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var premium: PremiumStore
    @Environment(\.theme) private var theme
    @State private var range = 7
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    goalCard
                    tiles
                    chartCard
                    recentCard
                }
                .padding()
            }
            .background(theme.gradient.ignoresSafeArea())
            .navigationTitle("Stats")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { exportButton }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private var goalCard: some View {
        let goal = Double(max(1, settings.dailyGoalMinutes))
        let today = store.todayMinutes
        return card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Daily goal").font(.headline)
                    Spacer()
                    Text("\(Int(today)) / \(Int(goal)) min").monospacedDigit()
                }
                ProgressView(value: min(today, goal), total: goal)
                    .tint(theme.accent)
                    .scaleEffect(x: 1, y: 2, anchor: .center)
                if today >= goal {
                    Label("Goal reached. Great work!", systemImage: "checkmark.seal.fill")
                        .font(.footnote)
                        .foregroundStyle(theme.breakAccent)
                }
            }
        }
    }

    private var tiles: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            tile("Streak", "\(store.streak) days", "flame.fill")
            tile("Today", "\(store.todaySessions) sessions", "checkmark.circle.fill")
            tile("Total focus", String(format: "%.1f h", store.totalMinutes / 60), "hourglass")
            tile("Best day", "\(Int(store.bestDayMinutes)) min", "trophy.fill")
        }
    }

    private func tile(_ title: String, _ value: String, _ symbol: String) -> some View {
        card {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: symbol).foregroundStyle(theme.accent)
                Text(value).font(.title3.weight(.semibold)).monospacedDigit()
                Text(title).font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var chartCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Focus minutes").font(.headline)
                    Spacer()
                    Picker("Range", selection: rangeBinding) {
                        Text("7 days").tag(7)
                        Text(premium.isPremium ? "30 days" : "30 days 🔒").tag(30)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 180)
                }
                Chart {
                    ForEach(store.dailyTotals(days: range)) { day in
                        BarMark(x: .value("Day", day.day, unit: .day),
                                y: .value("Minutes", day.minutes))
                            .foregroundStyle(theme.accent.gradient)
                            .cornerRadius(4)
                    }
                    RuleMark(y: .value("Goal", Double(settings.dailyGoalMinutes)))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .foregroundStyle(theme.breakAccent)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: range == 7 ? 1 : 7)) { _ in
                        AxisValueLabel(format: .dateTime.weekday(.narrow).day(), centered: true)
                    }
                }
                .frame(height: 190)
            }
        }
    }

    private var rangeBinding: Binding<Int> {
        Binding(get: { range }, set: { newValue in
            if newValue == 30 && !premium.isPremium {
                showPaywall = true
            } else {
                range = newValue
            }
        })
    }

    private var recentCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Recent sessions").font(.headline)
                let recent = Array(store.sessions.suffix(10).reversed())
                if recent.isEmpty {
                    Text("Finish your first focus session to see it here.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(recent) { s in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.intention.isEmpty ? "Focus session" : s.intention)
                                    .lineLimit(1)
                                Text(s.end, format: .dateTime.weekday().hour().minute())
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(Int(s.minutes.rounded())) min")
                                .monospacedDigit()
                                .foregroundStyle(theme.accent)
                        }
                        if s.id != recent.last?.id { Divider() }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var exportButton: some View {
        if premium.isPremium {
            ShareLink(item: store.csv()) {
                Image(systemName: "square.and.arrow.up")
            }
        } else {
            Button { showPaywall = true } label: {
                Image(systemName: "square.and.arrow.up")
            }
        }
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
