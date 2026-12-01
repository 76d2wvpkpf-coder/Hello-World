import AVFoundation
import SwiftUI

struct ContentView: View {
    enum Phase: Equatable {
        case intro, start, game
        case askName(GameResult)
        case leaderboard(highlighted: ScoreEntry.ID?)
    }

    @State private var phase: Phase = .intro
    @State private var showTitle = false
    @State private var scores = ScoreStore()

    @State private var music = BackgroundMusic()
    @State private var sounds = TypingSounds()
    /// Remembered between launches.
    @AppStorage("isMusicEnabled") private var isMusicEnabled = true
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            switch phase {
            case .intro:
                Text("QuickType")
                    .font(.system(size: 48, weight: .bold))
                    .scaleEffect(showTitle ? 1 : 0.3)
                    .opacity(showTitle ? 1 : 0)
                    .blur(radius: showTitle ? 0 : 12)
                    .transition(.screen)

            case .start:
                StartView(start: startGame, showScores: { show(.leaderboard(highlighted: nil)) })
                    .transition(.screen)

            case .game:
                TypingGameView(sounds: sounds) { result in show(.askName(result)) }
                    .transition(.screen)

            case .askName(let result):
                AskNameView(
                    result: result,
                    sounds: sounds,
                    save: { name in
                        let entry = scores.add(name: name, result: result)
                        show(.leaderboard(highlighted: entry?.id))
                    },
                    skip: { show(.leaderboard(highlighted: nil)) }
                )
                .transition(.screen)

            case .leaderboard(let highlighted):
                LeaderboardView(
                    store: scores,
                    highlightedID: highlighted,
                    play: startGame,
                    goHome: { show(.start) }
                )
                .transition(.screen)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topTrailing) { musicButton }
        .background { LivingBackground().ignoresSafeArea() }
        // One typeface for every screen.
        .fontDesign(.rounded)
        .tint(Theme.orange)
        // The background is always dark enough for light text.
        .preferredColorScheme(.dark)
        .task { try? await intro() }
        .onChange(of: isMusicEnabled, initial: true) { updateMusic() }
        .onChange(of: scenePhase) { updateMusic() }
        // Resumes after a phone call, an alarm or another interruption.
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: DispatchQueue.main)) { _ in updateMusic() }
    }

    private var musicButton: some View {
        Button {
            isMusicEnabled.toggle()
        } label: {
            Image(systemName: isMusicEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .contentTransition(.symbolEffect(.replace))
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.18), in: Circle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .accessibilityLabel(isMusicEnabled ? "Desligar música" : "Ligar música")
    }

    private func updateMusic() {
        music.setPlaying(isMusicEnabled && scenePhase == .active)
    }

    /// "QuickType" grows in and sharpens, stays on screen for a moment,
    /// then leaves to make room for the start screen.
    private func intro() async throws {
        try await Task.sleep(for: .milliseconds(300))
        withAnimation(.spring(response: 0.9, dampingFraction: 0.6)) {
            showTitle = true
        }
        try await Task.sleep(for: .seconds(2))
        show(.start)
    }

    private func startGame() {
        show(.game)
    }

    private func show(_ newPhase: Phase) {
        withAnimation(Theme.screenAnimation) {
            phase = newPhase
        }
    }
}

#Preview {
    ContentView()
}
