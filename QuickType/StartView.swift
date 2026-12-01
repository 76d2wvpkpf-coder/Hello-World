import SwiftUI

struct StartView: View {
    let start: () -> Void
    let showScores: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("QuickType")
                .font(.system(size: 48, weight: .bold))

            Text("Escreve palavras de informática antes que o tempo acabe. Tens \(TypingGame.maxLives) vidas.")
                .font(.title3)
                .foregroundStyle(.white.opacity(0.85))

            Spacer()

            Button("Começar", action: start)
                .buttonStyle(.keycap)

            Button("Pontuações", action: showScores)
                .buttonStyle(.glass)
        }
        .multilineTextAlignment(.center)
    }
}

#Preview {
    StartView(start: {}, showScores: {})
        .background(Theme.background)
}
