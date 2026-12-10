//
//  KetteStufenWirkungUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #229 Runde 3 (S12, Epic #160), AC-1 und AC-3: Name und Wirkung einer gelieferten Stufe wirken einzeln.
//  Spec: DOCS/specs/features/feature-229-6-wirkung-sprache.md.
//  Lieferungen: Paar `zusatz-s6-bestand-stufen` (Grundfassung und Varianten, die der Dienst erzeugt); je Vergleich
//  unterscheiden sich zwei Lieferungen in genau einer Angabe. Nur Kennungen und gelieferte Daten, keine Sprache.
//  Aufruf: UITEST_NO_RETRY=1 ./Scripts/run-uitests.sh KetteStufenWirkungUITests/<methode>
//

import XCTest

final class KetteStufenWirkungUITests: KetteUITestCase {

    private let paar = "zusatz-s6-bestand-stufen.json"
    private let mittlere = 1

    /// Traegt heute die mittlere Stufe ein und gibt die Wertzeile des Tagesblatts zurueck.
    private func tagesblattNachMittlererStufe(_ d: ChainDelivery.Item) -> String {
        start(d)
        logLevel(d, index: mittlere)
        openCalendarToday()
        return habitValue(d).label
    }

    /// Wartet kurz auf die erwartete Serie an der Zeile und prueft sie.
    private func assertStreak(_ d: ChainDelivery.Item, _ expected: Int, _ what: String) {
        let deadline = Date().addingTimeInterval(8)
        while streakNumber(d) != expected, Date() < deadline {
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Serie")], timeout: 0.5)
        }
        XCTAssertEqual(streakNumber(d), expected, what)
    }

    /// Verhalten (AC-1): Zwei Lieferungen, nur der Name der mittleren Stufe verschieden; das Tagesblatt zeigt nach dem Eintrag
    /// jeweils den gelieferten Namen.
    func testStufennameErscheintImTagesblatt() throws {
        let chain = try ChainDelivery(paar)
        let alt = try chain.base(), neu = try chain.variant("stufe-umbenannt")
        let nameAlt = deliveredLevels(alt)[mittlere].name, nameNeu = deliveredLevels(neu)[mittlere].name
        XCTAssertNotEqual(nameAlt, nameNeu, "Die Lieferungen unterscheiden sich im Namen der mittleren Stufe")

        let wertAlt = tagesblattNachMittlererStufe(alt)
        XCTAssertTrue(wertAlt.contains(nameAlt), "Grundfassung: '\(nameAlt)' erwartet, Tagesblatt zeigt '\(wertAlt)'")
        let wertNeu = tagesblattNachMittlererStufe(neu)
        XCTAssertTrue(wertNeu.contains(nameNeu), "Umbenannt: '\(nameNeu)' erwartet, Tagesblatt zeigt '\(wertNeu)'")
        XCTAssertFalse(wertNeu.contains(nameAlt), "Der alte Name '\(nameAlt)' darf nicht mehr stehen: '\(wertNeu)'")
    }

    /// Verhalten (AC-3): Zwei Lieferungen, nur die Wirkung der mittleren Stufe verschieden; nach dem Antippen heute zeigt die
    /// Zeile die Serie 0 ("braucht Gnade", noch kein Joker verdient) bzw. 1 ("Erfolg").
    func testStufenwirkungAendertDieSerieNachDemAntippen() throws {
        let chain = try ChainDelivery(paar)
        for (variante, serie) in [("mit-joker", 0), ("mit-joker-mittlere-erfolg", 1)] {
            let d = try chain.variant(variante)
            start(d)
            logLevel(d, index: mittlere)
            assertStreak(d, serie, "\(variante): Serie nach der mittleren Stufe")
            openCalendarToday()
            XCTAssertEqual(valueText(habitValue(d)), "filled", "\(variante): der Eintrag von heute muss gespeichert sein")
        }
    }
}
