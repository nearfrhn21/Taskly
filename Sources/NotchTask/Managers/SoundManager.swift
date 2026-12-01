import AppKit

public final class SoundManager {
    public static let shared = SoundManager()

    private init() {}

    public func playTaskComplete() {
        guard AppState.shared.soundOnTaskComplete else { return }
        NSSound(named: "Pop")?.play()
    }

    public func playNotesCopy() {
        guard AppState.shared.soundOnNotesCopy else { return }
        NSSound(named: "Tink")?.play()
    }

    public func playTimerFinish() {
        guard AppState.shared.soundOnTimerFinish else { return }
        NSSound(named: "Glass")?.play()
    }
}
