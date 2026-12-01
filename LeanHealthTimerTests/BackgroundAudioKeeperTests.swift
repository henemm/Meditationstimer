//
//  BackgroundAudioKeeperTests.swift
//  LeanHealthTimerTests
//
//  TDD RED (#15): Der Stillton muss nach einer Audio-Unterbrechung weiterlaufen.
//  Kompiliert erst mit der neuen API `init(notificationCenter:)` und `isRunning`.
//

import XCTest
import AVFoundation
@testable import Lean_Health_Timer

final class BackgroundAudioKeeperTests: XCTestCase {

    private var center: NotificationCenter!
    private var keeper: BackgroundAudioKeeper!

    override func setUp() {
        super.setUp()
        center = NotificationCenter()
        keeper = BackgroundAudioKeeper(notificationCenter: center)
    }

    override func tearDown() {
        keeper.stop()
        keeper = nil
        center = nil
        super.tearDown()
    }

    // MARK: - Helfer

    private func postInterruption(_ type: AVAudioSession.InterruptionType) {
        center.post(
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            userInfo: [AVAudioSessionInterruptionTypeKey: type.rawValue]
        )
    }

    /// Lässt die Haupt-Run-Loop kurz laufen, falls die Verarbeitung asynchron erfolgt.
    /// Großzügige Frist: Auf dem CI-Runner blockiert das erste Aktivieren/Deaktivieren der
    /// Audio-Sitzung die Haupt-Run-Loop mehrere Sekunden („Exceeded timeout of 2 seconds“, PR #154).
    private func settle() {
        let e = expectation(description: "Verarbeitung abgeschlossen")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { e.fulfill() }
        wait(for: [e], timeout: 30)
    }

    // MARK: - AC-1

    /// Verhalten: Nach einer Unterbrechung (Anruf, Siri) läuft der Stillton der laufenden Sitzung weiter.
    func test_laufenderKeeper_nachUnterbrechungsende_laeuftWeiter() {
        keeper.start()
        postInterruption(.began)
        postInterruption(.ended)
        settle()
        XCTAssertTrue(keeper.isRunning, "Stillton muss nach Ende der Unterbrechung laufen")
    }

    /// Verhalten: Mehrere Unterbrechungen nacheinander lassen den Stillton nicht dauerhaft verstummen.
    func test_laufenderKeeper_mehrereUnterbrechungen_laeuftWeiter() {
        keeper.start()
        for _ in 0..<3 {
            postInterruption(.began)
            postInterruption(.ended)
            settle()
            XCTAssertTrue(keeper.isRunning, "Stillton muss nach jeder Unterbrechung laufen")
        }
    }

    // MARK: - AC-2

    /// Verhalten: Ohne Sitzung startet ein Unterbrechungsende keinen Stillton.
    func test_nieGestartet_unterbrechungsende_bleibtAus() {
        postInterruption(.ended)
        settle()
        XCTAssertFalse(keeper.isRunning, "Ohne Sitzung darf kein Stillton laufen")
    }

    // MARK: - AC-3

    /// Verhalten: Nach dem Beenden der Sitzung startet ein Unterbrechungsende keinen Stillton mehr.
    func test_gestopptKeeper_unterbrechungsende_bleibtAus() {
        keeper.start()
        keeper.stop()
        postInterruption(.ended)
        settle()
        XCTAssertFalse(keeper.isRunning, "Nach stop() darf kein Stillton neu starten")
    }

    // MARK: - AC-4

    /// Verhalten: Unterbrechungsende ohne „shouldResume“ und Meldung ohne Nutzdaten stürzen nicht ab;
    /// stop() beendet die Sitzung wie gewohnt, danach startet nichts neu.
    func test_laufenderKeeper_unterbrechungsendeOhneOptionen_keinAbsturz_stopBeendet() {
        keeper.start()
        postInterruption(.ended) // ohne AVAudioSessionInterruptionOptionKey
        center.post(
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            userInfo: nil
        )
        settle()
        XCTAssertTrue(keeper.isRunning, "Sitzung bleibt gestartet und der Stillton läuft")

        keeper.stop()
        XCTAssertFalse(keeper.isRunning, "stop() beendet den Stillton")

        postInterruption(.ended)
        settle()
        XCTAssertFalse(keeper.isRunning, "Nach stop() kein Neustart durch späteres Unterbrechungsende")
    }
}
