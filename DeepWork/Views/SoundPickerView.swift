import SwiftUI

struct SoundPickerView: View {
    @EnvironmentObject private var sound: SoundEngine
    @EnvironmentObject private var premium: PremiumStore
    @Environment(\.theme) private var theme
    @State private var showPaywall = false

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(AmbientSound.allCases) { item in
                        tile(item)
                    }
                }
                .padding()

                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image(systemName: "speaker.fill")
                        Slider(value: $sound.volume, in: 0...1)
                        Image(systemName: "speaker.wave.3.fill")
                    }
                    Toggle("Only play while the timer runs", isOn: $sound.followTimer)
                    if sound.sound == .binaural {
                        Label("Binaural beats need headphones.", systemImage: "headphones")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Text("All sounds are generated live on your device.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
            }
            .navigationTitle("Ambient sound")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { sound.preview() }
            .onDisappear { sound.stopPreview() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
        .tint(theme.accent)
    }

    private func tile(_ item: AmbientSound) -> some View {
        let locked = item.isPremium && !premium.isPremium
        let selected = sound.sound == item
        return Button {
            if locked {
                showPaywall = true
            } else {
                sound.sound = item
                sound.preview()
            }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: item.symbol).font(.title2)
                Text(item.name).font(.caption.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
                if locked { ProBadge() }
            }
            .frame(maxWidth: .infinity, minHeight: 92)
            .background(selected ? theme.accent.opacity(0.25) : Color.primary.opacity(0.06),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(selected ? theme.accent : .clear, lineWidth: 2))
            .opacity(locked ? 0.6 : 1)
        }
        .buttonStyle(.plain)
    }
}
