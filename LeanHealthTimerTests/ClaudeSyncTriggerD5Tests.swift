//
//  ClaudeSyncTriggerD5Tests.swift
//  LeanHealthTimerTests
//
//  TDD RED #267 Durchgang D5, AC-21: Anstoss nach "Challenge beenden" (`.claudeStoreDidChange`).
//  Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-21, Implementation Details 7 "Anstoss").
//  Neue Schnittstelle:
//    ClaudeSyncTrigger beobachtet zusaetzlich `Notification.Name.claudeStoreDidChange` (NotificationCenter.default), auch von fremden Threads.
//    Anstoss nach Einheiten von der Uhr folgt in Durchgang D5b (Tests geparkt unter DOCS/artifacts/feat-267-d5-abgebrochen/uhr-tests-d5b.swift.txt).
//

import XCTest
import HealthKit
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ClaudeSyncTriggerD5Tests: XCTestCase {

    private final class Zaehler {
        var laeufe = 0
        var imLauf: (@MainActor (Int) async -> Void)?
    }

    private var halter: [ClaudeSyncTrigger] = []

    override func tearDown() async throws {
        halter = []
        try await super.tearDown()
    }

    private func baue() throws -> (ClaudeSyncTrigger, Zaehler) {
        let z = Zaehler()
        let context = ModelContext(try CardTestSupport.makeContainer())
        let trigger = ClaudeSyncTrigger(context: context, pause: .milliseconds(50), beginBackground: { _ in {} }, run: {
            z.laeufe += 1
            let nummer = z.laeufe
            await z.imLauf?(nummer)
        })
        halter.append(trigger)
        return (trigger, z)
    }

    private func warte(_ meldung: String, _ bedingung: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        let ende = ContinuousClock.now + .seconds(5)
        while !bedingung(), ContinuousClock.now < ende { try? await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(bedingung(), meldung, file: file, line: line)
    }

    private func ruhe() async { try? await Task.sleep(for: .milliseconds(400)) }

    // MARK: Beenden loest aus

    /// Verhalten (AC-21): Die Meldung nach "Challenge beenden" stoesst allein genau einen Durchlauf an.
    func testClaudeStoreMeldungLoestGenauEinenDurchlaufAus() async throws {
        let (_, z) = try baue()
        NotificationCenter.default.post(name: .claudeStoreDidChange, object: nil)
        await warte("Das Beenden loest keinen Abgleich aus") { z.laeufe == 1 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 1, "Eine Meldung ergibt genau einen Durchlauf")
    }

    /// Verhalten (AC-21): Auch von einem fremden Thread genau ein Durchlauf, auf dem Hauptthread.
    func testClaudeStoreMeldungVonFremdemThreadLoestGenauEinenDurchlaufAus() async throws {
        let (_, z) = try baue()
        var aufHauptthread: Bool?
        z.imLauf = { _ in aufHauptthread = pthread_main_np() != 0 }
        await withCheckedContinuation { (fertig: CheckedContinuation<Void, Never>) in
            DispatchQueue.global().async {
                NotificationCenter.default.post(name: .claudeStoreDidChange, object: nil)
                fertig.resume()
            }
        }
        await warte("Das Beenden loest keinen Abgleich aus") { z.laeufe == 1 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 1)
        XCTAssertEqual(aufHauptthread, true)
    }

    /// Verhalten (AC-21, keine Schleife): Spielt ein Durchlauf selbst eine Lieferung ein (meldet dabei `claudeStoreDidChange`, auch mehrfach),
    /// folgt genau ein weiterer Durchlauf; der Folgedurchlauf ohne Lieferung endet, danach ist Ruhe.
    func testDurchlaufMitLieferungZiehtHoechstensEinenWeiterenNachSich() async throws {
        let (trigger, z) = try baue()
        z.imLauf = { nummer in
            if nummer == 1 {
                NotificationCenter.default.post(name: .claudeStoreDidChange, object: nil)
                NotificationCenter.default.post(name: .claudeStoreDidChange, object: nil)
            }
        }
        trigger.request()
        await warte("kein Folgedurchlauf nach der Lieferung") { z.laeufe == 2 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 2, "genau ein weiterer Durchlauf, keine Schleife")
    }

    /// Verhalten (AC-21): Gegenprobe: ohne Meldung bleibt der Beobachter still (kein Durchlauf aus dem Nichts).
    func testOhneMeldungKeinDurchlauf() async throws {
        let (_, z) = try baue()
        await ruhe()
        XCTAssertEqual(z.laeufe, 0)
    }

}
