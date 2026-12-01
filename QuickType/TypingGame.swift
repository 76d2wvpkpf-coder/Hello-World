import Foundation

/// Rules of the typing game. Time is always passed in, so the rules don't depend on the real clock.
struct TypingGame {
    enum State: Equatable {
        /// Waiting for the first letter of the level; the clock is not running yet.
        case ready
        case playing(deadline: Date)
        case levelCompleted(LevelSummary)
        case timeUp
        case outOfLives
        case gaveUp
        /// Every level has been cleared.
        case won(LevelSummary)
    }

    enum Keystroke {
        case correct, wrong, ignored
    }

    struct LevelSummary: Equatable {
        let secondsLeft: Int
        let timeBonus: Int
        let levelBonus: Int
        /// Whether clearing the level gave a lost heart back.
        let recoveredLife: Bool
    }

    /// Number of words in each level: 5, 7, 9 … 29, 30.
    static let wordCounts = Array(stride(from: 5, to: 30, by: 2)) + [30]

    static let maxLives = 5
    /// Time given for each letter, which shrinks evenly from the first level to the last.
    static let firstLevelSecondsPerLetter = 0.60
    static let lastLevelSecondsPerLetter = 0.35
    static let pointsPerSecondLeft = 2
    static let pointsPerLevel = 10

    private(set) var state: State = .ready
    private(set) var level = 1
    private(set) var levelsCompleted = 0
    private(set) var score = 0
    private(set) var lives = maxLives
    private(set) var words: [String] = []
    private(set) var wordIndex = 0
    private(set) var letterIndex = 0

    private let wordPool: [String]

    init(wordPool: [String] = ITWords.all) {
        self.wordPool = wordPool
        words = pickWords()
    }

    var wordCount: Int { Self.wordCounts[level - 1] }

    var secondsPerLetter: Double {
        let progress = Double(level - 1) / Double(Self.wordCounts.count - 1)
        let range = Self.firstLevelSecondsPerLetter - Self.lastLevelSecondsPerLetter
        return Self.firstLevelSecondsPerLetter - range * progress
    }

    /// Depends on how many letters the level's words have.
    var levelDuration: Int {
        let letters = words.reduce(0) { $0 + $1.count }
        return Int((Double(letters) * secondsPerLetter).rounded(.up))
    }

    /// Words get longer as the levels go up.
    static func wordLengths(forLevel level: Int) -> ClosedRange<Int> {
        switch level {
        case ...3: 5...8
        case 4...7: 6...10
        default: 8...16
        }
    }

    var currentWord: String { words[wordIndex] }

    var isAcceptingInput: Bool {
        switch state {
        case .ready, .playing: true
        case .levelCompleted, .timeUp, .outOfLives, .gaveUp, .won: false
        }
    }

    func timeLeft(at date: Date) -> TimeInterval {
        switch state {
        case .ready: TimeInterval(levelDuration)
        case .playing(let deadline): max(0, deadline.timeIntervalSince(date))
        case .levelCompleted(let summary), .won(let summary): TimeInterval(summary.secondsLeft)
        case .timeUp, .outOfLives, .gaveUp: 0
        }
    }

    /// Handles one typed letter, ignoring case. The player only advances with the right one.
    mutating func type(_ character: Character, at date: Date = .now) -> Keystroke {
        expireIfNeeded(at: date)
        guard isAcceptingInput, character.isLetter else { return .ignored }

        if state == .ready {
            state = .playing(deadline: date.addingTimeInterval(TimeInterval(levelDuration)))
        }

        let expected = currentWord[currentWord.index(currentWord.startIndex, offsetBy: letterIndex)]
        guard character.lowercased() == expected.lowercased() else {
            score = max(0, score - 1)
            lives -= 1
            if lives == 0 { state = .outOfLives }
            return .wrong
        }

        score += 1
        advance(at: date)
        return .correct
    }

    mutating func expireIfNeeded(at date: Date = .now) {
        guard case .playing(let deadline) = state, date >= deadline else { return }
        state = .timeUp
    }

    /// Ends the game at the player's request. The score so far is kept.
    mutating func giveUp() {
        guard isAcceptingInput else { return }
        state = .gaveUp
    }

    mutating func startNextLevel() {
        guard case .levelCompleted = state else { return }
        level += 1
        wordIndex = 0
        letterIndex = 0
        words = pickWords()
        state = .ready
    }

    private mutating func advance(at date: Date) {
        letterIndex += 1
        guard letterIndex == currentWord.count else { return }

        if wordIndex + 1 < words.count {
            wordIndex += 1
            letterIndex = 0
        } else {
            completeLevel(at: date)
        }
    }

    private mutating func completeLevel(at date: Date) {
        // Only whole seconds count towards the bonus.
        let secondsLeft = Int(timeLeft(at: date))
        let summary = LevelSummary(
            secondsLeft: secondsLeft,
            timeBonus: secondsLeft * Self.pointsPerSecondLeft,
            levelBonus: level * Self.pointsPerLevel,
            recoveredLife: lives < Self.maxLives
        )
        lives = min(Self.maxLives, lives + 1)
        score += summary.timeBonus + summary.levelBonus
        levelsCompleted += 1
        state = level == Self.wordCounts.count ? .won(summary) : .levelCompleted(summary)
    }

    /// Random words of the level's lengths, without repeats within a level.
    private func pickWords() -> [String] {
        let lengths = Self.wordLengths(forLevel: level)
        let suitable = wordPool.filter { lengths.contains($0.count) }
        return Array(suitable.shuffled().prefix(wordCount))
    }
}
