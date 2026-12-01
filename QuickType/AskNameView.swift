import SwiftUI

/// Asks who played, to save the score.
struct AskNameView: View {
    let result: GameResult
    let sounds: TypingSounds
    let save: (String) -> Void
    let skip: () -> Void

    @State private var name = ""
    @FocusState private var isFieldFocused: Bool

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Fizeste \(Theme.pointsText(result.score))!")
                .font(.system(size: 30, weight: .bold))

            Text("Como te chamas?")
                .font(.title3)
                .foregroundStyle(.white.opacity(0.85))

            TextField("Escreve o teu nome", text: $name)
                .font(.title3)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .padding(14)
                .keycap()
                // Keeps the placeholder readable on the white field.
                .environment(\.colorScheme, .light)
                .textContentType(.name)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isFieldFocused)
                .onSubmit(submit)
                .onChange(of: name) { oldValue, newValue in
                    if newValue.count > ScoreStore.maxNameLength {
                        name = String(newValue.prefix(ScoreStore.maxNameLength))
                    } else if newValue != oldValue {
                        sounds.playKey(at: newValue.count)
                    }
                }

            Button("Guardar", action: submit)
                .buttonStyle(.keycap)
                .disabled(!canSave)
                .padding(.top, 8)

            Button("Não guardar", action: skip)
                .buttonStyle(.glass)
        }
        .multilineTextAlignment(.center)
        .frame(maxHeight: .infinity)
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            isFieldFocused = true
        }
    }

    private func submit() {
        guard canSave else { return }
        save(name)
    }
}

#Preview {
    AskNameView(result: GameResult(score: 120, levelsCompleted: 2), sounds: TypingSounds(), save: { _ in }, skip: {})
        .background(Theme.background)
}
