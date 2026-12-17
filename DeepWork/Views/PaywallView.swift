import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var premium: PremiumStore
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    private struct Feature: Identifiable {
        let symbol: String
        let title: String
        let detail: String
        var id: String { title }
    }

    private let features: [Feature] = [
        Feature(symbol: "paintpalette.fill", title: "5 extra themes", detail: "Forest, Sunset, Ocean, Mono and Sakura"),
        Feature(symbol: "waveform.circle.fill", title: "5 more ambient sounds", detail: "Pink noise, rain, ocean, fireplace and binaural beats"),
        Feature(symbol: "slider.horizontal.3", title: "Custom timers", detail: "Deep Work and Ultradian presets, or set your own"),
        Feature(symbol: "chart.xyaxis.line", title: "Full stats", detail: "30-day history and CSV export"),
        Feature(symbol: "heart.fill", title: "Support an indie developer", detail: "One payment, yours forever")
    ]

    var body: some View {
        ZStack {
            theme.gradient.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(theme.accent)
                        .padding(.top, 36)
                    VStack(spacing: 6) {
                        Text("Deep Work Premium").font(.largeTitle.bold())
                        Text("Everything you need to get into flow.")
                            .opacity(0.75)
                    }
                    .multilineTextAlignment(.center)

                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(features) { f in
                            HStack(alignment: .top, spacing: 14) {
                                Image(systemName: f.symbol)
                                    .font(.title3)
                                    .foregroundStyle(theme.accent)
                                    .frame(width: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.title).font(.headline)
                                    Text(f.detail).font(.subheadline).opacity(0.7)
                                }
                            }
                        }
                    }
                    .padding(20)
                    .background(theme.text.opacity(0.07), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    Button {
                        Task {
                            await premium.purchase()
                            if premium.isPremium { dismiss() }
                        }
                    } label: {
                        HStack {
                            if premium.isBusy { ProgressView().tint(.black) }
                            Text("Unlock for \(premium.priceText)").font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(theme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(theme.isDark ? Color.black : Color.white)
                    }
                    .disabled(premium.isBusy)

                    Button("Restore purchase") { Task { await premium.restore() } }
                        .font(.subheadline)
                    Text("One-time purchase. No subscription.")
                        .font(.caption)
                        .opacity(0.6)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
            VStack {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .padding()
                }
                Spacer()
            }
        }
        .foregroundStyle(theme.text)
        .onChange(of: premium.isPremium) { unlocked in
            if unlocked { dismiss() }
        }
        .alert("Deep Work", isPresented: Binding(get: { premium.message != nil },
                                                 set: { if !$0 { premium.message = nil } })) {
            Button("OK", role: .cancel) { premium.message = nil }
        } message: {
            Text(premium.message ?? "")
        }
    }
}
