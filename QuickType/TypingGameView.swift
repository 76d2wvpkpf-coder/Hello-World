import SwiftUI

// MARK: - Game screen

struct TypingGameView: View {
    let finish: () -> Void

    @State private var game = TypingGame()
    @State private var input = ""
    @State private var missCount = 0
    @State private var isShowingMiss = false
    @State private var missResetTask: Task<Void, Never>?

    @FocusState private var isKeyboardFocused: Bool

    private var deadline: Date? {
        if case .playing(let deadline) = game.state { deadline } else { nil }
    }

    var body: some View {
        ZStack {
            switch game.state {
            case .ready, .playing:
                playingView

            case .levelCompleted(let summary):
                LevelCompletedView(game: game, summary: summary, nextLevel: startNextLevel)
                    .transition(.scale.combined(with: .opacity))

            case .timeUp:
                GameOverView(game: game, title: "Tempo esgotado!", playAgain: playAgain, finish: finish)
                    .transition(.scale.combined(with: .opacity))

            case .won:
                GameOverView(game: game, title: "Ganhaste o jogo!", playAgain: playAgain, finish: finish)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Kept outside the switch so it survives screen changes.
        .background { hiddenTextField }
        .sensoryFeedback(.error, trigger: missCount)
        .animation(.easeInOut(duration: 0.3), value: game.level)
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            isKeyboardFocused = true
        }
        // Ends the game when the countdown reaches zero. Cancelled whenever the deadline changes.
        .task(id: deadline) {
            guard let deadline else { return }
            try? await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            withAnimation { game.expireIfNeeded() }
            isKeyboardFocused = false
        }
    }

    private var playingView: some View {
        VStack(spacing: 20) {
            HStack {
                Text("Nível \(game.level)/\(TypingGame.wordCounts.count)")
                Spacer()
                Text("Pontos: \(game.score)")
                    .contentTransition(.numericText(value: Double(game.score)))
                    .animation(.snappy, value: game.score)
            }
            .font(.system(.headline, design: .rounded))
            .monospacedDigit()

            countdown

            Text("Palavra \(game.wordIndex + 1) de \(game.wordCount)")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))

            WordView(word: game.currentWord, typedCount: game.letterIndex, isShowingMiss: isShowingMiss)
                .id("\(game.level)-\(game.wordIndex)")
                .padding(.horizontal, 16)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
                .keycap()
                .modifier(ShakeEffect(shakes: CGFloat(missCount)))

            if game.state == .ready {
                Text("O relógio começa na primeira letra")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.85))
            }

            if !isKeyboardFocused {
                Button("Mostrar teclado") { isKeyboardFocused = true }
                    .tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { isKeyboardFocused = true }
    }

    private var countdown: some View {
        TimelineView(.animation(minimumInterval: 0.1, paused: deadline == nil)) { context in
            let timeLeft = game.timeLeft(at: context.date)
            let isRunningOut = timeLeft <= 10

            VStack(spacing: 8) {
                // Rounded up, so "0" only shows once the time is really over.
                Text("\(Int(timeLeft.rounded(.up))) s")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()

                ProgressView(value: timeLeft, total: TimeInterval(game.levelDuration))
                    .tint(isRunningOut ? Theme.warning : .white)
            }
            .foregroundStyle(isRunningOut ? Theme.warning : .white)
        }
    }

    /// Invisible field whose only job is to bring up the keyboard and receive what is typed.
    private var hiddenTextField: some View {
        TextField("", text: $input)
            .keyboardType(.asciiCapable)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($isKeyboardFocused)
            // Return would otherwise dismiss the keyboard.
            .onSubmit { isKeyboardFocused = true }
            .onChange(of: input) { oldValue, newValue in
                // Only the added characters count. The text isn't cleared while typing,
                // because resetting it on every key can drop letters when typing fast.
                guard newValue.count > oldValue.count else { return }
                handle(newValue.dropFirst(oldValue.count))
            }
            .frame(width: 1, height: 1)
            .opacity(0.01)
            .accessibilityLabel("Letra")
    }

    private func handle(_ text: Substring) {
        for character in text {
            switch game.type(character) {
            case .correct:
                clearMiss()
            case .wrong:
                showMiss()
            case .ignored:
                break
            }
        }

        if !game.isAcceptingInput { isKeyboardFocused = false }
    }

    /// Vibrates, shakes the word and keeps it red for a moment.
    private func showMiss() {
        missResetTask?.cancel()
        isShowingMiss = true
        withAnimation(.linear(duration: 0.4)) {
            missCount += 1
        }
        missResetTask = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            withAnimation { isShowingMiss = false }
        }
    }

    private func clearMiss() {
        missResetTask?.cancel()
        isShowingMiss = false
    }

    private func startNextLevel() {
        resetInput()
        withAnimation { game.startNextLevel() }
        isKeyboardFocused = true
    }

    private func playAgain() {
        resetInput()
        withAnimation { game = TypingGame() }
        isKeyboardFocused = true
    }

    private func resetInput() {
        clearMiss()
        input = ""
    }
}

// MARK: - Word being typed

struct WordView: View {
    let word: String
    let typedCount: Int
    let isShowingMiss: Bool

    private static let letterColors: [Color] = [
        .purple, .orange, .pink, .blue, .green, .teal, .indigo, .mint, .brown, .cyan,
    ]

    var body: some View {
        let characters = Array(word)

        HStack(spacing: 2) {
            ForEach(characters.indices, id: \.self) { index in
                let isTyped = index < typedCount

                Text(String(characters[index]))
                    .font(.system(size: 48, weight: .heavy, design: .rounded))
                    .foregroundStyle(color(at: index, isTyped: isTyped))
                    .scaleEffect(isTyped ? 1.15 : 1)
                    // Underlines the next letter to type.
                    .overlay(alignment: .bottom) {
                        Capsule()
                            .frame(height: 4)
                            .foregroundStyle(isShowingMiss ? .red : Theme.orange)
                            .opacity(index == typedCount ? 1 : 0)
                    }
                    .animation(.spring(response: 0.25, dampingFraction: 0.5), value: isTyped)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(word)
    }

    private func color(at index: Int, isTyped: Bool) -> Color {
        if isShowingMiss { return .red }
        guard isTyped else { return Theme.ink.opacity(0.25) }
        return Self.letterColors[index % Self.letterColors.count]
    }
}

// MARK: - End of a level

struct LevelCompletedView: View {
    let game: TypingGame
    let summary: TypingGame.LevelSummary
    let nextLevel: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text("Nível \(game.level) concluído!")
                .font(.system(size: 30, weight: .bold, design: .rounded))

            VStack(spacing: 8) {
                Text("Sobraram \(summary.secondsLeft) s: +\(summary.timeBonus) pontos")
                Text("Bónus do nível: +\(summary.levelBonus) pontos")
            }

            Text("Pontos: \(game.score)")
                .font(.system(size: 36, weight: .heavy, design: .rounded))

            Button("Próximo nível", action: nextLevel)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .multilineTextAlignment(.center)
    }
}

// MARK: - End of the game

struct GameOverView: View {
    let game: TypingGame
    let title: String
    let playAgain: () -> Void
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text(title)
                .font(.system(size: 32, weight: .bold, design: .rounded))

            Text("Níveis concluídos: \(game.levelsCompleted) de \(TypingGame.wordCounts.count)")

            VStack(spacing: 4) {
                Text("Pontuação final")
                    .font(.headline)
                Text("\(game.score)")
                    .font(.system(size: 72, weight: .heavy, design: .rounded))
                    .monospacedDigit()
            }

            Button("Jogar outra vez", action: playAgain)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

            Button("Continuar", action: finish)
                .buttonStyle(.bordered)
                .tint(.white)
        }
        .multilineTextAlignment(.center)
    }
}

/// Horizontal shake: each increment of `shakes` plays one full shake.
struct ShakeEffect: GeometryEffect {
    var shakes: CGFloat

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 12 * sin(shakes * .pi * 6), y: 0))
    }
}

#Preview {
    TypingGameView(finish: {})
}
