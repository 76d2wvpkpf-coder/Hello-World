import SwiftUI

struct ContentView: View {
    enum Phase {
        case hello, game, name, greeting
    }

    @State private var phase: Phase = .hello
    @State private var showHello = false
    @State private var name = ""

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ZStack {
            switch phase {
            case .hello:
                Text("Hello World!")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .scaleEffect(showHello ? 1 : 0.3)
                    .opacity(showHello ? 1 : 0)
                    .blur(radius: showHello ? 0 : 12)
                    .transition(.move(edge: .top).combined(with: .opacity))

            case .game:
                TypingGameView(finish: finishGame)
                    .transition(.opacity)

            case .name:
                AskNameView(name: $name, submit: submit, canSubmit: !trimmedName.isEmpty)
                    .transition(.move(edge: .bottom).combined(with: .opacity))

            case .greeting:
                GreetingView(name: trimmedName, restart: restart)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { try? await intro() }
    }

    /// "Hello World!" grows in and sharpens, stays on screen for a moment,
    /// then leaves to make room for the game.
    private func intro() async throws {
        try await Task.sleep(for: .milliseconds(300))
        withAnimation(.spring(response: 0.9, dampingFraction: 0.6)) {
            showHello = true
        }
        try await Task.sleep(for: .seconds(2))
        withAnimation(.easeInOut(duration: 0.6)) {
            phase = .game
        }
    }

    private func finishGame() {
        withAnimation(.easeInOut(duration: 0.5)) {
            phase = .name
        }
    }

    private func submit() {
        guard !trimmedName.isEmpty else { return }
        withAnimation(.easeInOut(duration: 0.5)) {
            phase = .greeting
        }
    }

    private func restart() {
        name = ""
        withAnimation(.easeInOut(duration: 0.5)) {
            phase = .name
        }
    }
}

// MARK: - Ask for the name

struct AskNameView: View {
    @Binding var name: String
    let submit: () -> Void
    let canSubmit: Bool

    @FocusState private var isFieldFocused: Bool

    var body: some View {
        VStack(spacing: 24) {
            Text("Como te chamas?")
                .font(.system(size: 32, weight: .semibold, design: .rounded))

            TextField("Escreve o teu nome", text: $name)
                .textFieldStyle(.roundedBorder)
                .font(.title3)
                .textContentType(.name)
                .submitLabel(.send)
                .focused($isFieldFocused)
                .onSubmit(submit)

            Button(action: submit) {
                Text("Enviar")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!canSubmit)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            isFieldFocused = true
        }
    }
}

// MARK: - Name in several fonts + "Bem-vindo!"

struct GreetingView: View {
    let name: String
    let restart: () -> Void

    /// Fonts that come preinstalled on iOS.
    private static let styles: [(font: Font, color: Color)] = [
        (.custom("Zapfino", size: 30), .purple),
        (.custom("Chalkduster", size: 42), .orange),
        (.custom("MarkerFelt-Wide", size: 46), .pink),
        (.custom("SnellRoundhand-Bold", size: 50), .blue),
        (.custom("Papyrus", size: 44), .green),
        (.custom("AmericanTypewriter-Bold", size: 42), .red),
        (.custom("Noteworthy-Bold", size: 44), .teal),
        (.custom("BradleyHandITCTT-Bold", size: 46), .indigo),
        (.system(size: 52, weight: .heavy, design: .rounded), .accentColor),
    ]

    @State private var index = 0
    @State private var showWelcome = false

    var body: some View {
        VStack(spacing: 32) {
            ZStack {
                Text(name)
                    .font(Self.styles[index].font)
                    .foregroundStyle(Self.styles[index].color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .id(index)
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.4).combined(with: .opacity),
                            removal: .scale(scale: 1.6).combined(with: .opacity)
                        )
                    )
            }
            .frame(height: 140)

            if showWelcome {
                Text("Bem-vindo!")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .transition(.move(edge: .bottom).combined(with: .opacity))

                Button("Recomeçar", action: restart)
                    .buttonStyle(.bordered)
                    .transition(.opacity)
            }
        }
        .task { try? await animate() }
    }

    /// Shows the name in each font, one after another, and ends with "Bem-vindo!".
    private func animate() async throws {
        for i in 1..<Self.styles.count {
            try await Task.sleep(for: .milliseconds(500))
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
                index = i
            }
        }
        try await Task.sleep(for: .milliseconds(700))
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            showWelcome = true
        }
    }
}

#Preview {
    ContentView()
}
