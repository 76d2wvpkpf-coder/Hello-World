import SwiftUI

struct ContentView: View {
    @State private var nome = ""
    @State private var nomeConfirmado: String?
    @FocusState private var campoEmFoco: Bool

    private var nomeLimpo: String {
        nome.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(spacing: 24) {
            if let nomeConfirmado {
                Text("Bem-vindo, \(nomeConfirmado)!")
                    .font(.largeTitle)
                    .multilineTextAlignment(.center)

                Button("Mudar nome") {
                    self.nomeConfirmado = nil
                    nome = ""
                    campoEmFoco = true
                }
            } else {
                Text("Hello World!")
                    .font(.largeTitle)

                Text("Como te chamas?")
                    .font(.title3)

                TextField("Escreve o teu nome", text: $nome)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.name)
                    .submitLabel(.done)
                    .focused($campoEmFoco)
                    .onSubmit(confirmar)

                Button("Continuar", action: confirmar)
                    .buttonStyle(.borderedProminent)
                    .disabled(nomeLimpo.isEmpty)
            }
        }
        .padding(32)
        .animation(.default, value: nomeConfirmado)
    }

    private func confirmar() {
        guard !nomeLimpo.isEmpty else { return }
        nomeConfirmado = nomeLimpo
        campoEmFoco = false
    }
}

#Preview {
    ContentView()
}
