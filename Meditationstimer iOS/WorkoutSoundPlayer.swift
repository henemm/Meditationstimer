//
//  WorkoutSoundPlayer.swift
//  Meditationstimer
//
//  Extrahiert aus WorkoutsView.swift für Testbarkeit.
//  Spielt Workout-spezifische Sounds: Auftakt, Ausklang, Countdown, TTS-Ansagen.
//
//  WICHTIG: Verwendet die gleiche Audio-Session-Konfiguration wie GongPlayer!
//

import AVFoundation

// MARK: - Sound Cues for Workout

public enum WorkoutCue: String {
    case countdownTransition = "countdown-transition"
    case auftakt
    case ausklang
    case lastRound = "last-round"
    case kurz  // #341: Ende der ersten Seite
}

// MARK: - WorkoutSoundPlayer

public final class WorkoutSoundPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {

    // MARK: - Singleton (for backward compatibility with tests)
    public static let shared = WorkoutSoundPlayer()

    // MARK: - Init (public for @StateObject usage in SwiftUI)
    public override init() {
        super.init()
    }

    // MARK: - Properties
    private var urls: [WorkoutCue: URL] = [:]
    private var activePlayers: [AVAudioPlayer] = []
    private var prepared = false
    private let speech = AVSpeechSynthesizer()

    // MARK: - Testability
    public var isPrepared: Bool { prepared }
    public var cachedUrls: [WorkoutCue: URL] { urls }
    /// Liest über die Warteschlange (#127: `activePlayers` nur auf `AudioSessionActivator.queue`).
    public var activePlayerCount: Int { AudioSessionActivator.queue.sync { activePlayers.count } }

    // MARK: - Audio Session (GLEICH wie GongPlayer, #127: über AudioSessionActivator auf der Warteschlange)

    // MARK: - Prepare

    public func prepare() {
        guard !prepared else { return }
        AudioSessionActivator.activateThen { }
        print("[WorkoutSound] Audio session configured successfully")
        loadUrls()
    }

    /// Sucht die Klangdateien (ohne Tonanmeldung; play/speak melden selbst an).
    private func loadUrls() {
        guard !prepared else { return }
        for cue in [WorkoutCue.countdownTransition, .auftakt, .ausklang, .lastRound, .kurz] {
            let name = cue.rawValue
            let exts = ["caff", "caf", "wav", "mp3", "aiff"]

            for ext in exts {
                if let url = Bundle.main.url(forResource: name, withExtension: ext) {
                    urls[cue] = url
                    print("[WorkoutSound] found \(name).\(ext)")
                    break
                }
            }

            if urls[cue] == nil {
                print("[WorkoutSound] MISSING \(name)")
            }
        }
        prepared = true
    }

    public func reset() {
        stopAll()
        urls.removeAll()
        prepared = false
    }

    // MARK: - Play

    public func play(_ cue: WorkoutCue) {
        loadUrls()

        guard let url = urls[cue] else {
            print("[WorkoutSound] cannot play \(cue.rawValue): URL not found")
            return
        }
        AudioSessionActivator.activateThen { [self] in playOnQueue(cue, url: url) }
    }

    /// Nur auf `AudioSessionActivator.queue` aufrufen.
    private func playOnQueue(_ cue: WorkoutCue, url: URL) {
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.delegate = self
            p.volume = AudioTestMode.volumeFactor()
            AudioTestMode.logVolume("WorkoutSound", p.volume)
            p.prepareToPlay()
            p.play()
            activePlayers.append(p)
            print("[WorkoutSound] play \(cue.rawValue) (active: \(activePlayers.count))")
        } catch {
            print("[WorkoutSound] failed: \(error)")
        }
    }

    public func play(_ cue: WorkoutCue, after delay: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.play(cue)
        }
    }

    // MARK: - Duration

    public func duration(of cue: WorkoutCue) -> TimeInterval {
        loadUrls()
        guard let url = urls[cue] else { return 0 }
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return 0 }
        return p.duration
    }

    // MARK: - TTS

    private var currentTTSLanguage: String {
        let languageCode = Locale.current.language.languageCode?.identifier ?? "de"
        return languageCode == "en" ? "en-US" : "de-DE"
    }

    public func speak(_ text: String, language: String? = nil) {
        loadUrls()
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: language ?? currentTTSLanguage)
        u.rate = AVSpeechUtteranceDefaultSpeechRate
        u.volume *= AudioTestMode.volumeFactor()
        AudioTestMode.logVolume("WorkoutSpeech", u.volume)
        AudioSessionActivator.activateThen { [speech] in speech.speak(u) }
    }

    public func speak(_ text: String, after delay: TimeInterval, language: String? = nil) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.speak(text, language: language)
        }
    }

    // MARK: - Round Announcement (TTS: "Round X of Y")

    public func playRound(_ number: Int, of total: Int) {
        guard number >= 1 && number <= 99 else { return }
        guard total >= 1 && total <= 99 else { return }
        let text = String(format: NSLocalizedString("Round %d of %d", comment: "TTS for round X of Y"), number, total)
        speak(text)
    }

    // MARK: - Stop

    public func stopAll() {
        AudioSessionActivator.queue.async { [self] in
            activePlayers.forEach { $0.stop() }
            activePlayers.removeAll()
            speech.stopSpeaking(at: .immediate)
        }
    }

    // MARK: - AVAudioPlayerDelegate

    public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        AudioSessionActivator.queue.async { [self] in
            if let idx = activePlayers.firstIndex(where: { $0 === player }) {
                activePlayers.remove(at: idx)
            }
        }
    }
}
