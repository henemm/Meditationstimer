//
//  AudioSessionActivator.swift
//  Meditationstimer
//
//  #127: `AVAudioSession.setActive(true)` kann Sekunden blockieren. Die Klangspieler melden die
//  Session deshalb auf einer seriellen Warteschlange an und spielen dort erst danach ab.
//

import AVFoundation

enum AudioSessionActivator {
    /// Serielle Warteschlange für Anmeldung, Player-Erzeugung und Wiedergabe.
    static let queue = DispatchQueue(label: "audio.session.activator")

    /// Prüfhaken (nur für Tests): ersetzt die echte Anmeldung.
    static var activateOverride: (() -> Void)?

    /// Meldet Kategorie und Session an. Nur auf `queue` aufrufen.
    static func activateOnQueue() {
        if let override = activateOverride {
            override()
            return
        }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.mixWithOthers])
        try? session.setActive(true, options: [])
    }

    /// Führt `work` auf `queue` aus, nachdem die Session angemeldet ist; kehrt sofort zurück.
    static func activateThen(_ work: @escaping () -> Void) {
        queue.async {
            activateOnQueue()
            work()
        }
    }
}
