//
//  AudioSessionOffMainTests.swift
//  LeanHealthTimerTests
//
//  #127: Die Tonanmeldung (setActive) darf den Hauptablauf nie blockieren.
//  TDD RED: schlägt fehl (Kompilierfehler), bis `AudioSessionActivator` existiert.
//

import XCTest
import AVFoundation
@testable import Lean_Health_Timer

final class AudioSessionOffMainTests: XCTestCase {

    private let blockSeconds: TimeInterval = 0.5
    private let maxMainSeconds: TimeInterval = 0.1

    override func tearDown() {
        AudioSessionActivator.activateOverride = nil
        super.tearDown()
    }

    // MARK: - Hilfen

    private func requireGongFile() throws {
        let found = ["caf", "wav", "mp3"].contains { Bundle.main.url(forResource: "gong-ende", withExtension: $0) != nil }
        try XCTSkipUnless(found, "gong-ende liegt nicht im Test-Bundle")
    }

    private func blockingOverride() {
        AudioSessionActivator.activateOverride = { Thread.sleep(forTimeInterval: 0.5) }
    }

    private func elapsed(_ block: () -> Void) -> TimeInterval {
        let start = Date()
        block()
        return Date().timeIntervalSince(start)
    }

    // MARK: - AC-2: Aufruf kehrt sofort zurück

    /// Verhalten: Meditations-Gong blockiert die Oberfläche nicht, auch wenn die Tonanmeldung 0,5 s dauert.
    func test_gongPlayer_play_kehrtSofortZurueck() {
        blockingOverride()
        let gong = GongPlayer(volumeFactor: 0)
        let t = elapsed { gong.play(named: "gong-ende") }
        XCTAssertLessThan(t, maxMainSeconds, "GongPlayer.play blockierte den Hauptablauf \(t) s")
    }

    /// Verhalten: Gong im Atem-Ablauf blockiert die Oberfläche nicht.
    func test_atemGongPlayer_play_kehrtSofortZurueck() {
        blockingOverride()
        let gong = AtemView.GongPlayer()
        let t = elapsed { gong.play(named: "gong-ende", soft: false) }
        XCTAssertLessThan(t, maxMainSeconds, "AtemView.GongPlayer.play blockierte den Hauptablauf \(t) s")
    }

    /// Verhalten: Workout-Klang (play) blockiert die Oberfläche nicht.
    func test_workoutSoundPlayer_play_kehrtSofortZurueck() {
        blockingOverride()
        let player = WorkoutSoundPlayer()
        let t = elapsed { player.play(.auftakt) }
        XCTAssertLessThan(t, maxMainSeconds, "WorkoutSoundPlayer.play blockierte den Hauptablauf \(t) s")
    }

    /// Verhalten: Workout-Klang (prepare) blockiert die Oberfläche nicht.
    func test_workoutSoundPlayer_prepare_kehrtSofortZurueck() {
        blockingOverride()
        let player = WorkoutSoundPlayer()
        let t = elapsed { player.prepare() }
        XCTAssertLessThan(t, maxMainSeconds, "WorkoutSoundPlayer.prepare blockierte den Hauptablauf \(t) s")
    }

    // MARK: - AC-3: Klang kommt trotzdem

    /// Verhalten: Nach der (langsamen) Anmeldung liegt beim Meditations-Gong ein aktiver Player vor.
    func test_gongPlayer_spieltNachAnmeldung() throws {
        try requireGongFile()
        blockingOverride()
        let gong = GongPlayer(volumeFactor: 0)
        gong.play(named: "gong-ende")
        XCTAssertFalse(gong.currentVolumes.isEmpty, "Nach der Anmeldung muss ein aktiver Player da sein")
    }

    /// Verhalten: Nach der (langsamen) Anmeldung liegt beim Atem-Gong ein aktiver Player vor.
    func test_atemGongPlayer_spieltNachAnmeldung() throws {
        try requireGongFile()
        blockingOverride()
        let gong = AtemView.GongPlayer()
        gong.play(named: "gong-ende", soft: false)
        XCTAssertGreaterThan(gong.activePlayerCount, 0, "Nach der Anmeldung muss ein aktiver Player da sein")
    }

    /// Verhalten: Nach der (langsamen) Anmeldung liegt beim Workout-Klang ein aktiver Player vor.
    func test_workoutSoundPlayer_spieltNachAnmeldung() {
        blockingOverride()
        let player = WorkoutSoundPlayer()
        player.reset()
        player.play(.auftakt)
        XCTAssertGreaterThan(player.activePlayerCount, 0, "Nach der Anmeldung muss ein aktiver Player da sein")
        player.reset()
    }

    // MARK: - AC-3: Reihenfolge Anmeldung vor Klang

    /// Verhalten: Der Gong wird erst angestoßen, wenn die Anmeldung fertig ist.
    func test_gongPlayer_anmeldungVorKlang() throws {
        try requireGongFile()
        let log = EventLog()
        AudioSessionActivator.activateOverride = {
            Thread.sleep(forTimeInterval: 0.3)
            log.add("aktiviert")
        }
        let gong = GongPlayer(volumeFactor: 0)
        gong.play(named: "gong-ende")
        XCTAssertTrue(log.events.isEmpty, "Direkt nach play darf die Anmeldung noch nicht fertig sein")
        let count = gong.currentVolumes.count   // liest über die Warteschlange, wartet auf Anmeldung
        XCTAssertEqual(log.events, ["aktiviert"], "Anmeldung muss vor dem Klang gelaufen sein")
        XCTAssertGreaterThan(count, 0)
    }

    /// Verhalten: Der Atem-Gong wird erst nach der Anmeldung angestoßen.
    func test_atemGongPlayer_anmeldungVorKlang() throws {
        try requireGongFile()
        let log = EventLog()
        AudioSessionActivator.activateOverride = {
            Thread.sleep(forTimeInterval: 0.3)
            log.add("aktiviert")
        }
        let gong = AtemView.GongPlayer()
        gong.play(named: "gong-ende", soft: false)
        XCTAssertTrue(log.events.isEmpty, "Direkt nach play darf die Anmeldung noch nicht fertig sein")
        let count = gong.activePlayerCount
        XCTAssertEqual(log.events, ["aktiviert"], "Anmeldung muss vor dem Klang gelaufen sein")
        XCTAssertGreaterThan(count, 0)
    }

    /// Verhalten: Der Workout-Klang wird erst nach der Anmeldung angestoßen.
    func test_workoutSoundPlayer_anmeldungVorKlang() {
        let log = EventLog()
        AudioSessionActivator.activateOverride = {
            Thread.sleep(forTimeInterval: 0.3)
            log.add("aktiviert")
        }
        let player = WorkoutSoundPlayer()
        player.reset()
        player.play(.auftakt)
        XCTAssertTrue(log.events.isEmpty, "Direkt nach play darf die Anmeldung noch nicht fertig sein")
        let count = player.activePlayerCount
        XCTAssertEqual(log.events, ["aktiviert"], "Anmeldung muss vor dem Klang gelaufen sein")
        XCTAssertGreaterThan(count, 0)
        player.reset()
    }

    // MARK: - AC-4: Abschluss-Rückruf auf dem Hauptablauf

    /// Verhalten: Fehlt die Klangdatei, läuft der Abschluss-Rückruf trotzdem auf dem Hauptablauf.
    func test_gongPlayer_completionLaeuftAufHauptablauf_beiFehlenderDatei() {
        AudioSessionActivator.activateOverride = { }
        let gong = GongPlayer(volumeFactor: 0)
        let done = expectation(description: "completion")
        var onMain = false
        gong.play(named: "gibt-es-nicht-127") {
            onMain = Thread.isMainThread
            done.fulfill()
        }
        wait(for: [done], timeout: 30)
        XCTAssertTrue(onMain, "completion muss auf dem Hauptablauf laufen")
    }
}

private final class EventLog: @unchecked Sendable {
    private let lock = NSLock()
    private var _events: [String] = []
    var events: [String] { lock.lock(); defer { lock.unlock() }; return _events }
    func add(_ e: String) { lock.lock(); _events.append(e); lock.unlock() }
}
