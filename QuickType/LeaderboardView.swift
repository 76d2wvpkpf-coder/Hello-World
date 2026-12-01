import SwiftUI

/// The saved scores, with the one just added highlighted.
struct LeaderboardView: View {
    let store: ScoreStore
    let highlightedID: ScoreEntry.ID?
    let play: () -> Void
    let goHome: () -> Void

    @State private var isConfirmingClear = false

    var body: some View {
        VStack(spacing: 16) {
            Text("Pontuações")
                .font(.system(size: 32, weight: .bold))
                .padding(.top, 28)

            if store.entries.isEmpty {
                Text("Ainda não há pontuações guardadas.")
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(maxHeight: .infinity)
                    .transition(.opacity)
            } else {
                list
                    .transition(.opacity)
            }

            Button("Jogar", action: play)
                .buttonStyle(.keycap)

            Button("Início", action: goHome)
                .buttonStyle(.glass)

            if !store.entries.isEmpty {
                Button("Limpar pontuações") { isConfirmingClear = true }
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.top, 4)
                    .transition(.opacity)
            }
        }
        .multilineTextAlignment(.center)
        .alert("Limpar todas as pontuações?", isPresented: $isConfirmingClear) {
            Button("Limpar", role: .destructive) {
                withAnimation(Theme.screenAnimation) { store.clear() }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Não é possível recuperá-las.")
        }
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(store.entries.enumerated()), id: \.element.id) { index, entry in
                        ScoreRow(position: index + 1, entry: entry, isHighlighted: entry.id == highlightedID)
                            .id(entry.id)
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .task {
                guard let highlightedID else { return }
                try? await Task.sleep(for: .milliseconds(500))
                withAnimation(.smooth) { proxy.scrollTo(highlightedID, anchor: .center) }
            }
        }
    }
}

private struct ScoreRow: View {
    let position: Int
    let entry: ScoreEntry
    let isHighlighted: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text("\(position).")
                .frame(minWidth: 32, alignment: .leading)
            Text(entry.name)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer()
            Text(Theme.pointsText(entry.score))
                .monospacedDigit()
        }
        .font(.headline)
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Theme.orange, lineWidth: isHighlighted ? 4 : 0)
        }
        .accessibilityElement(children: .combine)
    }
}
