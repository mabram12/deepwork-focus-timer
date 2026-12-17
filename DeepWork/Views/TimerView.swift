import SwiftUI

struct TimerView: View {
    @EnvironmentObject private var timer: TimerEngine
    @EnvironmentObject private var sound: SoundEngine
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var store: SessionStore
    @Environment(\.theme) private var theme
    @State private var showSounds = false
    @FocusState private var intentionFocused: Bool

    private var ringColor: Color { timer.phase == .focus ? theme.accent : theme.breakAccent }

    var body: some View {
        ZStack {
            theme.gradient.ignoresSafeArea()
                .onTapGesture { intentionFocused = false }

            VStack(spacing: 26) {
                header
                Spacer(minLength: 0)
                ring
                intentionField
                controls
                Spacer(minLength: 0)
                soundChip
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .foregroundStyle(theme.text)
        .sheet(isPresented: $showSounds) {
            SoundPickerView()
                .presentationDetents([.medium, .large])
        }
    }

    private var header: some View {
        HStack {
            Label(timer.phase.title, systemImage: timer.phase.symbol)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(ringColor.opacity(0.18), in: Capsule())
                .foregroundStyle(ringColor)
            Spacer()
            HStack(spacing: 6) {
                ForEach(0..<max(1, settings.sessionsBeforeLongBreak), id: \.self) { i in
                    Circle()
                        .fill(i < timer.focusCountInCycle ? theme.accent : theme.text.opacity(0.2))
                        .frame(width: 9, height: 9)
                }
            }
            .accessibilityLabel("\(timer.focusCountInCycle) of \(settings.sessionsBeforeLongBreak) sessions this cycle")
        }
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(theme.text.opacity(0.1), lineWidth: 18)
            Circle()
                .trim(from: 0, to: timer.progress)
                .stroke(ringColor, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: ringColor.opacity(0.5), radius: 12)
                .animation(.linear(duration: 0.25), value: timer.progress)
            VStack(spacing: 6) {
                Text(timer.timeString)
                    .font(.system(size: 68, weight: .thin, design: .rounded))
                    .monospacedDigit()
                Text("Today: \(Int(store.todayMinutes)) / \(settings.dailyGoalMinutes) min")
                    .font(.footnote)
                    .opacity(0.7)
            }
        }
        .frame(width: 290, height: 290)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(timer.phase.title), \(timer.timeString) remaining")
    }

    private var intentionField: some View {
        TextField("What are you focusing on?", text: $timer.intention)
            .multilineTextAlignment(.center)
            .submitLabel(.done)
            .focused($intentionFocused)
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .background(theme.text.opacity(0.08), in: Capsule())
            .disabled(timer.phase != .focus)
            .opacity(timer.phase == .focus ? 1 : 0.4)
    }

    private var controls: some View {
        HStack(spacing: 36) {
            circleButton("arrow.counterclockwise", size: 56) { timer.reset() }
                .accessibilityLabel("Reset")
            Button {
                intentionFocused = false
                timer.toggle()
            } label: {
                Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 34, weight: .bold))
                    .frame(width: 88, height: 88)
                    .background(ringColor, in: Circle())
                    .foregroundStyle(theme.isDark ? Color.black.opacity(0.8) : Color.white)
                    .shadow(color: ringColor.opacity(0.5), radius: 16)
            }
            .accessibilityLabel(timer.isRunning ? "Pause" : "Start")
            circleButton("forward.end.fill", size: 56) { timer.skip() }
                .accessibilityLabel("Skip to next phase")
        }
    }

    private func circleButton(_ symbol: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .semibold))
                .frame(width: size, height: size)
                .background(theme.text.opacity(0.1), in: Circle())
        }
    }

    private var soundChip: some View {
        Button { showSounds = true } label: {
            HStack(spacing: 10) {
                Image(systemName: sound.sound.symbol)
                Text(sound.sound.name)
                Image(systemName: "chevron.up").font(.caption)
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(theme.text.opacity(0.1), in: Capsule())
        }
    }
}
