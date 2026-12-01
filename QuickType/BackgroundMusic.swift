import AVFoundation

/// Plays the background music in a loop.
@MainActor
final class BackgroundMusic {
    private let player: AVAudioPlayer?

    init() {
        // Respects the silent switch and doesn't interrupt audio from other apps.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)

        let url = Bundle.main.url(forResource: "BackgroundMusic", withExtension: "wav")
        player = url.flatMap { try? AVAudioPlayer(contentsOf: $0) }
        player?.numberOfLoops = -1
        player?.volume = 0.35
    }

    func setPlaying(_ shouldPlay: Bool) {
        if shouldPlay {
            player?.play()
        } else {
            player?.pause()
        }
    }
}
