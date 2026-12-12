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
//

import XCTest
import HealthKit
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

    // MARK: Helfer

    private func warte(_ meldung: String, _ bedingung: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        let ende = ContinuousClock.now + .seconds(5)
        while !bedingung(), ContinuousClock.now < ende { try? await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(bedingung(), meldung, file: file, line: line)
    }

    private func ruhe() async { try? await Task.sleep(for: .milliseconds(400)) }
}
