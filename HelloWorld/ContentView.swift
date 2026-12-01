import SwiftUI

struct ContentView: View {
    enum Fase {
        case hello, nome, saudacao
    }

    @State private var fase: Fase = .hello
    @State private var mostrarHello = false
    @State private var nome = ""

    private var nomeLimpo: String {
        nome.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ZStack {
            switch fase {
            case .hello:
                Text("Hello World!")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .scaleEffect(mostrarHello ? 1 : 0.3)
                    .opacity(mostrarHello ? 1 : 0)
                    .blur(radius: mostrarHello ? 0 : 12)
                    .transition(.move(edge: .top).combined(with: .opacity))

            case .nome:
                PedirNomeView(nome: $nome, enviar: enviar, podeEnviar: !nomeLimpo.isEmpty)
                    .transition(.move(edge: .bottom).combined(with: .opacity))

            case .saudacao:
                SaudacaoView(nome: nomeLimpo, recomecar: recomecar)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { try? await introducao() }
    }

    /// "Hello World!" aparece a crescer e a ganhar nitidez, fica um pouco no ecrã
    /// e depois sai para dar lugar ao pedido do nome.
    private func introducao() async throws {
        try await Task.sleep(for: .milliseconds(300))
        withAnimation(.spring(response: 0.9, dampingFraction: 0.6)) {
            mostrarHello = true
        }
        try await Task.sleep(for: .seconds(2))
        withAnimation(.easeInOut(duration: 0.6)) {
            fase = .nome
        }
    }

    private func enviar() {
        guard !nomeLimpo.isEmpty else { return }
        withAnimation(.easeInOut(duration: 0.5)) {
            fase = .saudacao
        }
    }

    private func recomecar() {
        nome = ""
        withAnimation(.easeInOut(duration: 0.5)) {
            fase = .nome
        }
    }
}

// MARK: - Pedir o nome

struct PedirNomeView: View {
    @Binding var nome: String
    let enviar: () -> Void
    let podeEnviar: Bool

    @FocusState private var campoEmFoco: Bool

    var body: some View {
        VStack(spacing: 24) {
            Text("Como te chamas?")
                .font(.system(size: 32, weight: .semibold, design: .rounded))

            TextField("Escreve o teu nome", text: $nome)
                .textFieldStyle(.roundedBorder)
                .font(.title3)
                .textContentType(.name)
                .submitLabel(.send)
                .focused($campoEmFoco)
                .onSubmit(enviar)

            Button(action: enviar) {
                Text("Enviar")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!podeEnviar)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            campoEmFoco = true
        }
    }
}

// MARK: - Nome com várias fontes + "Bem-vindo!"

struct SaudacaoView: View {
    let nome: String
    let recomecar: () -> Void

    /// Fontes que já vêm instaladas no iOS.
    private static let estilos: [(fonte: Font, cor: Color)] = [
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

    @State private var indice = 0
    @State private var mostrarBemVindo = false

    var body: some View {
        VStack(spacing: 32) {
            ZStack {
                Text(nome)
                    .font(Self.estilos[indice].fonte)
                    .foregroundStyle(Self.estilos[indice].cor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .id(indice)
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.4).combined(with: .opacity),
                            removal: .scale(scale: 1.6).combined(with: .opacity)
                        )
                    )
            }
            .frame(height: 140)

            if mostrarBemVindo {
                Text("Bem-vindo!")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .transition(.move(edge: .bottom).combined(with: .opacity))

                Button("Recomeçar", action: recomecar)
                    .buttonStyle(.bordered)
                    .transition(.opacity)
            }
        }
        .task { try? await animar() }
    }

    /// Mostra o nome em cada fonte, uma a seguir à outra, e termina com "Bem-vindo!".
    private func animar() async throws {
        for i in 1..<Self.estilos.count {
            try await Task.sleep(for: .milliseconds(500))
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
                indice = i
            }
        }
        try await Task.sleep(for: .milliseconds(700))
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            mostrarBemVindo = true
        }
    }
}

#Preview {
    ContentView()
}
