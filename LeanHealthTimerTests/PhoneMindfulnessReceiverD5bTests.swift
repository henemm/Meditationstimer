//
//  PhoneMindfulnessReceiverD5bTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #267 Durchgang D5b, AC-21: Anstoss nach Einheiten von der Uhr.
//  Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-21, Implementation Details 7 "Anstoss").
//  Neue Schnittstelle:
//    protocol MindfulSampleSaving { func save(_ object: HKObject, withCompletion completion: @escaping (Bool, Error?) -> Void) }
//    extension HKHealthStore: MindfulSampleSaving {}
//    PhoneMindfulnessReceiver.init(saver: MindfulSampleSaving = HKHealthStore(), center: NotificationCenter = .default, activate: Bool = true)
//      (`activate: false` = weder WCSession noch Health-Freigabe anfassen)
//    PhoneMindfulnessReceiver.saveMindful(start:end:) ist nicht mehr private; meldet nach erfolgreichem Speichern `.healthSessionSaved` auf `center`.
//  Verdrahtungstests (Nachtrag Gegenprüfung Tech Lead D5b): Einheit von der Uhr -> echter ClaudeSyncTrigger fordert genau einen Abgleich an (Standard-Center).
//

import XCTest
import HealthKit
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class PhoneMindfulnessReceiverD5bTests: XCTestCase {
    // MARK: Uhr meldet nach erfolgreichem Speichern

    private final class Ablage: MindfulSampleSaving {
        var gespeichert: [HKObject] = []
        let ergebnis: (Bool, Error?)
        init(_ ergebnis: (Bool, Error?)) { self.ergebnis = ergebnis }
        func save(_ object: HKObject, withCompletion completion: @escaping (Bool, Error?) -> Void) {
            gespeichert.append(object)
            DispatchQueue.global().async { completion(self.ergebnis.0, self.ergebnis.1) }   // Health antwortet auf einem fremden Thread
        }
    }

    private struct Fehler: Error {}

    private final class Meldungen: @unchecked Sendable {
        private let sperre = NSLock()
        private var zahl = 0
        private var beobachter: NSObjectProtocol?
        private let center: NotificationCenter
        var n: Int { sperre.withLock { zahl } }
        init(_ center: NotificationCenter) {
            self.center = center
            beobachter = center.addObserver(forName: .healthSessionSaved, object: nil, queue: nil) { [weak self] _ in
                guard let self else { return }
                self.sperre.withLock { self.zahl += 1 }
            }
        }
        deinit { beobachter.map(center.removeObserver) }
    }

    /// Verhalten (AC-21): Gelingt das Speichern einer Einheit von der Uhr, kommt genau eine `.healthSessionSaved`-Meldung.
    func testUhrMeldetNachErfolgreichemSpeichern() async throws {
        let center = NotificationCenter()
        let ablage = Ablage((true, nil))
        let meldungen = Meldungen(center)
        let empfaenger = PhoneMindfulnessReceiver(saver: ablage, center: center, activate: false)
        empfaenger.saveMindful(start: Date(timeIntervalSince1970: 1_000), end: Date(timeIntervalSince1970: 1_300))
        await warte("keine Meldung nach erfolgreichem Speichern") { meldungen.n >= 1 }
        await ruhe()
        XCTAssertEqual(ablage.gespeichert.count, 1)
        XCTAssertEqual(meldungen.n, 1, "genau eine Meldung")
    }

    /// Verhalten (AC-21): Scheitert das Speichern (Fehler oder `false`), kommt keine Meldung.
    func testUhrMeldetNichtWennSpeichernScheitert() async throws {
        for ergebnis: (Bool, Error?) in [(false, Fehler()), (false, nil)] {
            let center = NotificationCenter()
            let ablage = Ablage(ergebnis)
            let meldungen = Meldungen(center)
            let empfaenger = PhoneMindfulnessReceiver(saver: ablage, center: center, activate: false)
            empfaenger.saveMindful(start: Date(timeIntervalSince1970: 1_000), end: Date(timeIntervalSince1970: 1_300))
            await warte("Speichern wurde nicht versucht") { ablage.gespeichert.count == 1 }
            await ruhe()
            XCTAssertEqual(meldungen.n, 0, "bei Fehler keine Meldung")
        }
    }

    /// Verhalten (AC-21): Eine Einheit mit Ende vor Beginn wird nicht gespeichert und nicht gemeldet.
    func testUhrIgnoriertUngueltigeEinheit() async throws {
        let center = NotificationCenter()
        let ablage = Ablage((true, nil))
        let meldungen = Meldungen(center)
        let empfaenger = PhoneMindfulnessReceiver(saver: ablage, center: center, activate: false)
        empfaenger.saveMindful(start: Date(timeIntervalSince1970: 1_300), end: Date(timeIntervalSince1970: 1_000))
        await ruhe()
        XCTAssertEqual(ablage.gespeichert.count, 0)
        XCTAssertEqual(meldungen.n, 0)
    }

    // MARK: Verdrahtung Uhr → Abgleich

    private final class Durchlaeufe: @unchecked Sendable { var n = 0 }

    private var triggerHalter: ClaudeSyncTrigger?

    override func tearDown() async throws {
        triggerHalter = nil
        try await super.tearDown()
    }

    private func baueTrigger() throws -> Durchlaeufe {
        let zaehler = Durchlaeufe()
        let context = ModelContext(try CardTestSupport.makeContainer())
        triggerHalter = ClaudeSyncTrigger(context: context, pause: .milliseconds(50),
                                          beginBackground: { _ in { } },
                                          run: { zaehler.n += 1 })
        return zaehler
    }

    /// Verhalten (AC-21): Eine angenommene Einheit von der Uhr stoesst genau einen Abgleich an.
    func testAngenommeneUhrEinheitFordertAbgleichAn() async throws {
        let durchlaeufe = try baueTrigger()
        let ablage = Ablage((true, nil))
        let empfaenger = PhoneMindfulnessReceiver(saver: ablage, activate: false)
        empfaenger.saveMindful(start: Date(timeIntervalSince1970: 1_000), end: Date(timeIntervalSince1970: 1_300))
        await warte("kein Abgleich nach angenommener Einheit") { durchlaeufe.n == 1 }
        await ruhe()
        XCTAssertEqual(durchlaeufe.n, 1, "genau ein Durchlauf")
    }

    /// Verhalten (AC-21): Eine abgelehnte Einheit von der Uhr stoesst keinen Abgleich an.
    func testAbgelehnteUhrEinheitFordertKeinenAbgleichAn() async throws {
        let durchlaeufe = try baueTrigger()
        let ablage = Ablage((false, Fehler()))
        let empfaenger = PhoneMindfulnessReceiver(saver: ablage, activate: false)
        empfaenger.saveMindful(start: Date(timeIntervalSince1970: 1_000), end: Date(timeIntervalSince1970: 1_300))
        await warte("Speichern wurde nicht versucht") { ablage.gespeichert.count == 1 }
        await ruhe()
        XCTAssertEqual(durchlaeufe.n, 0)
    }

    // MARK: Helfer

    private func warte(_ meldung: String, _ bedingung: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        let ende = ContinuousClock.now + .seconds(5)
        while !bedingung(), ContinuousClock.now < ende { try? await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(bedingung(), meldung, file: file, line: line)
    }

    private func ruhe() async { try? await Task.sleep(for: .milliseconds(400)) }
}
