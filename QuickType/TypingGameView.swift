import SwiftUI

// MARK: - Game screen

struct TypingGameView: View {
    let sounds: TypingSounds
    let finish: (GameResult) -> Void

    @State private var game = TypingGame()
    @State private var input = ""
    @State private var missCount = 0
    @State private var isShowingMiss = false
    @State private var missResetTask: Task<Void, Never>?
    @State private var isConfirmingGiveUp = false

    @FocusState private var isKeyboardFocused: Bool

    private var deadline: Date? {
        if case .playing(let deadline) = game.state { deadline } else { nil }
    }

    var body: some View {
        ZStack {
            switch game.state {
            case .ready, .playing:
                playingView
                    .transition(.screen)

            case .levelCompleted(let summary):
                LevelCompletedView(game: game, summary: summary, nextLevel: startNextLevel)
                    .transition(.screen)

            case .timeUp:
                GameOverView(game: game, title: "Tempo esgotado!", finish: endGame)
                    .transition(.screen)

            case .outOfLives:
                GameOverView(game: game, title: "Ficaste sem vidas!", finish: endGame)
                    .transition(.screen)

            case .gaveUp:
                GameOverView(game: game, title: "Desististe do jogo", finish: endGame)
                    .transition(.screen)

            case .won:
                GameOverView(game: game, title: "Ganhaste o jogo!", finish: endGame)
                    .transition(.screen)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Kept outside the switch so it survives screen changes.
        .background { hiddenTextField }
        .sensoryFeedback(.error, trigger: missCount)
        // The clock keeps running, so the question can't be used as a pause.
        .alert("Queres desistir?", isPresented: $isConfirmingGiveUp) {
            Button("Desistir", role: .destructive, action: giveUp)
            Button("Continuar a jogar", role: .cancel) { isKeyboardFocused = true }
        } message: {
            Text("O jogo termina e ficas com os pontos que já tens.")
        }
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            isKeyboardFocused = true
        }
        // Ends the game when the countdown reaches zero. Cancelled whenever the deadline changes.
        .task(id: deadline) {
            guard let deadline else { return }
            try? await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            isConfirmingGiveUp = false
            withAnimation(Theme.screenAnimation) { game.expireIfNeeded() }
            isKeyboardFocused = false
        }
    }

    private var playingView: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Nível \(game.level)/\(TypingGame.wordCounts.count)")
                Spacer()
                Text("Pontos: \(game.score)")
                    .contentTransition(.numericText(value: Double(game.score)))
                    .animation(.snappy, value: game.score)
            }
            .font(.headline)
            .monospacedDigit()

            HeartsView(lives: game.lives)

            countdown

            Text("Palavra \(game.wordIndex + 1) de \(game.wordCount)")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))

            ZStack {
                WordView(word: game.currentWord, typedCount: game.letterIndex, isShowingMiss: isShowingMiss)
                    .id("\(game.level)-\(game.wordIndex)")
                    .transition(.asymmetric(
                        insertion: .offset(x: 40).combined(with: .opacity),
                        removal: .offset(x: -40).combined(with: .opacity)
                    ))
            }
                .animation(.smooth(duration: 0.25), value: game.wordIndex)
                .padding(.horizontal, 16)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
                .keycap()
                .modifier(ShakeEffect(shakes: CGFloat(missCount)))

            if game.state == .ready {
                Text("O relógio começa na primeira letra")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.85))
                    .transition(.opacity)
            }

            if !isKeyboardFocused {
                Button("Mostrar teclado") { isKeyboardFocused = true }
                    .buttonStyle(.glass)
                    .transition(.opacity)
            }

            Button("Desistir") { isConfirmingGiveUp = true }
                .buttonStyle(.glass)
                .frame(width: 160)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.smooth, value: game.state == .ready)
        .animation(.smooth, value: isKeyboardFocused)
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
            let letterPosition = game.letterIndex
            var keystroke = TypingGame.Keystroke.ignored
            // Animated so that finishing a level changes screen smoothly.
            withAnimation(Theme.screenAnimation) { keystroke = game.type(character) }

            switch keystroke {
            case .correct:
                sounds.playKey(at: letterPosition)
                clearMiss()
            case .wrong:
                sounds.playError()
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
        withAnimation(Theme.screenAnimation) { game.startNextLevel() }
        isKeyboardFocused = true
    }

    private func giveUp() {
        clearMiss()
        withAnimation(Theme.screenAnimation) { game.giveUp() }
        isKeyboardFocused = false
    }

    private func endGame() {
        finish(GameResult(score: game.score, levelsCompleted: game.levelsCompleted))
    }

    private func resetInput() {
        clearMiss()
        input = ""
    }
}

// MARK: - Lives

struct HeartsView: View {
    let lives: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<TypingGame.maxLives, id: \.self) { index in
                let isFull = index < lives

                Image(systemName: isFull ? "heart.fill" : "heart")
                    .foregroundStyle(isFull ? Theme.heart : Theme.ink.opacity(0.25))
                    .contentTransition(.symbolEffect(.replace))
                    .scaleEffect(isFull ? 1 : 0.85)
                    .animation(.spring(response: 0.35, dampingFraction: 0.5), value: isFull)
            }
        }
        .font(.title3)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        // A white background keeps the red readable.
        .background(.white, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Vidas: \(lives) de \(TypingGame.maxLives)")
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
                .font(.system(size: 30, weight: .bold))

            VStack(spacing: 8) {
                Text("Sobraram \(summary.secondsLeft) s: +\(Theme.pointsText(summary.timeBonus))")
                Text("Bónus do nível: +\(Theme.pointsText(summary.levelBonus))")
                if summary.recoveredLife {
                    Text("Recuperaste um coração!")
                }
            }

            HeartsView(lives: game.lives)

            Text("Pontos: \(game.score)")
                .font(.system(size: 36, weight: .heavy))

            Button("Próximo nível", action: nextLevel)
                .buttonStyle(.keycap)
        }
        .multilineTextAlignment(.center)
    }
}

// MARK: - End of the game

struct GameOverView: View {
    let game: TypingGame
    let title: String
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text(title)
                .font(.system(size: 32, weight: .bold))

            Text("Níveis concluídos: \(game.levelsCompleted) de \(TypingGame.wordCounts.count)")

            VStack(spacing: 4) {
                Text("Pontuação final")
                    .font(.headline)
                Text("\(game.score)")
                    .font(.system(size: 72, weight: .heavy))
                    .monospacedDigit()
            }

            Button("Guardar pontuação", action: finish)
                .buttonStyle(.keycap)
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
    TypingGameView(sounds: TypingSounds(), finish: { _ in })
        .background(Theme.background)
}
