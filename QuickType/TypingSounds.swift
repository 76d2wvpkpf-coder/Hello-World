import AVFoundation

/// The little notes played while typing. Letter after letter, they form a short tune.
@MainActor
final class TypingSounds {
    private static let noteCount = 8

    private let notes: [AVAudioPlayer]
    private let error: AVAudioPlayer?

    init() {
        notes = (0..<Self.noteCount).compactMap { Self.load("Key\($0)") }
        error = Self.load("KeyError")
    }

    func playKey(at position: Int) {
        guard !notes.isEmpty else { return }
        play(notes[position % notes.count])
    }

    func playError() {
        play(error)
    }

    private static func load(_ name: String) -> AVAudioPlayer? {
        let url = Bundle.main.url(forResource: name, withExtension: "wav")
        let player = url.flatMap { try? AVAudioPlayer(contentsOf: $0) }
        player?.volume = 0.6
        // Loaded ahead of time, so the first key has no delay.
        player?.prepareToPlay()
        return player
    }

    private func play(_ player: AVAudioPlayer?) {
        player?.currentTime = 0
        player?.play()
    }
}
