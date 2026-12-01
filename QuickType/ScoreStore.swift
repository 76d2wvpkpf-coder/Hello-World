import Foundation
import Observation

/// How a game ended.
struct GameResult: Equatable {
    let score: Int
    let levelsCompleted: Int
}

struct ScoreEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    let name: String
    let score: Int
    let levelsCompleted: Int
    let date: Date
}

/// The saved scores, best first. They stay on the device between launches.
@Observable
final class ScoreStore {
    static let maxNameLength = 15

    private(set) var entries: [ScoreEntry]

    private let defaults: UserDefaults
    private let key = "scores"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([ScoreEntry].self, from: $0) }
        entries = saved ?? []
    }

    /// Saves a score and returns its entry, or `nil` if the name is blank.
    @discardableResult
    func add(name: String, result: GameResult, date: Date = .now) -> ScoreEntry? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let entry = ScoreEntry(
            name: String(trimmed.prefix(Self.maxNameLength)),
            score: result.score,
            levelsCompleted: result.levelsCompleted,
            date: date
        )
        // On a tie, the score that got there first stays ahead.
        let position = entries.firstIndex { $0.score < entry.score } ?? entries.endIndex
        entries.insert(entry, at: position)
        save()
        return entry
    }

    func clear() {
        entries = []
        defaults.removeObject(forKey: key)
    }

    private func save() {
        defaults.set(try? JSONEncoder().encode(entries), forKey: key)
    }
}
