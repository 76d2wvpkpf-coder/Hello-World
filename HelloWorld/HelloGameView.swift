import SwiftUI

// MARK: - Game rules

struct HelloGame {
    enum Result {
        /// The letter is in the phrase and has just been revealed.
        case hit
        /// The letter is in the phrase but was already revealed.
        case repeated
        /// The letter is not in the phrase.
        case miss
    }

    static let phrase = "Hello World"

    private(set) var foundLetters: Set<Character> = []
    private(set) var startDate: Date?
    private(set) var endDate: Date?

    private static let targetLetters = Set(phrase.lowercased().filter(\.isLetter))

    var isFinished: Bool { endDate != nil }

    func elapsedTime(at date: Date) -> TimeInterval {
        guard let startDate else { return 0 }
        return (endDate ?? date).timeIntervalSince(startDate)
    }

    func isFound(_ character: Character) -> Bool {
        foundLetters.contains(Character(character.lowercased()))
    }

    /// Registers a typed letter, ignoring case. The clock starts on the first one.
    mutating func guess(_ character: Character, at date: Date = .now) -> Result {
        let letter = Character(character.lowercased())
        if startDate == nil { startDate = date }

        guard Self.targetLetters.contains(letter) else { return .miss }
        guard foundLetters.insert(letter).inserted else { return .repeated }

        if foundLetters == Self.targetLetters { endDate = date }
        return .hit
    }
}

// MARK: - Game screen

struct HelloGameView: View {
    let finish: () -> Void

    @State private var game = HelloGame()
    @State private var input = ""
    @State private var missCount = 0
    @State private var isShowingMiss = false
    @State private var missResetTask: Task<Void, Never>?

    @FocusState private var isKeyboardFocused: Bool

    private static let letterColors: [Color] = [
        .purple, .orange, .pink, .blue, .green, .teal, .indigo, .mint, .brown, .cyan,
    ]

    var body: some View {
        VStack(spacing: 32) {
            Text(game.isFinished ? "Conseguiste!" : "Escreve as letras")
                .font(.system(size: 28, weight: .semibold, design: .rounded))

            phraseView
                .modifier(ShakeEffect(shakes: CGFloat(missCount)))

            TimelineView(.animation(minimumInterval: 0.1, paused: game.startDate == nil || game.isFinished)) { context in
                Text(formattedTime(game.elapsedTime(at: context.date)))
                    .font(.system(size: game.isFinished ? 56 : 28, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }

            if game.isFinished {
                Button("Jogar outra vez", action: playAgain)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                Button("Continuar", action: finish)
                    .buttonStyle(.bordered)
            } else {
                Button("Mostrar teclado") { isKeyboardFocused = true }
                    .opacity(isKeyboardFocused ? 0 : 1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { isKeyboardFocused = !game.isFinished }
        .background { hiddenTextField }
        .sensoryFeedback(.error, trigger: missCount)
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            isKeyboardFocused = true
        }
    }

    private var phraseView: some View {
        let characters = Array(HelloGame.phrase)

        return HStack(spacing: 2) {
            ForEach(characters.indices, id: \.self) { index in
                let character = characters[index]
                let isFound = game.isFound(character)

                Text(String(character))
                    .font(.system(size: 48, weight: .heavy, design: .rounded))
                    .foregroundStyle(color(at: index, isFound: isFound))
                    .scaleEffect(isFound ? 1.15 : 1)
                    .frame(minWidth: character == " " ? 14 : nil)
                    .animation(.spring(response: 0.35, dampingFraction: 0.5), value: isFound)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(HelloGame.phrase)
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
            .onChange(of: input) { _, newValue in handle(newValue) }
            .frame(width: 1, height: 1)
            .opacity(0.01)
            .accessibilityLabel("Letra")
    }

    private func color(at index: Int, isFound: Bool) -> Color {
        if isShowingMiss { return .red }
        guard isFound else { return .gray.opacity(0.35) }
        return Self.letterColors[index % Self.letterColors.count]
    }

    private func handle(_ text: String) {
        guard !text.isEmpty else { return }
        input = ""

        for character in text where character.isLetter && !game.isFinished {
            switch game.guess(character) {
            case .hit:
                clearMiss()
            case .repeated:
                break
            case .miss:
                showMiss()
            }
        }

        if game.isFinished { isKeyboardFocused = false }
    }

    /// Vibrates, shakes the phrase and keeps it red for a moment.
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

    private func playAgain() {
        clearMiss()
        game = HelloGame()
        isKeyboardFocused = true
    }

    private func formattedTime(_ time: TimeInterval) -> String {
        time.formatted(.number.precision(.fractionLength(1))) + " s"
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
    HelloGameView(finish: {})
}
