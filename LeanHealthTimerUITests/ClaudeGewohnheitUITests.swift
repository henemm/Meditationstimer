//
//  ClaudeGewohnheitUITests.swift
//  LeanHealthTimerUITests
//
//  #65 Runde 1: Gelieferte Gewohnheiten erscheinen ohne Herkunftskennzeichen und bleiben nach der Ruecknahme (AC-11, AC-12).
//  #233 Schnitt 1: Bestand `tracker_create` am Bildschirm (AC-G-16, E8).
//  TDD RED #233 (zweite rote Phase, AC-G-39, AC-G-46): auf die Kette umgebaut. Die Klasse erbt von `KetteUITestCase`,
//  jede Lieferung kommt ueber `ChainDelivery` aus einem Paar `zusatz-s6-bestand-<modus>.json`, keine Sprache, kein fester
//  Text. Aufruf: ./Scripts/run-uitests.sh ClaudeGewohnheitUITests/<Methode>
//
//  Die Zeile einer Gewohnheit ist die Zelle der Tracker-Liste mit dem gelieferten Namen (O28). Die Statusanzeige
//  (`trackerStatus_<mode>`) wird INNERHALB dieser Zeile gesucht; die Stufenzahl ist die Zahl der Knoepfe `generic_<icon>`
//  der Zeile. Zahlen werden aus Beschriftung und Wert gelesen und mit der Lieferung verglichen.
//

import XCTest

final class ClaudeGewohnheitUITests: KetteUITestCase {

    private let zaehler = "zusatz-s6-bestand-zaehler.json"
    private let jaNein = "zusatz-s6-bestand-ja-nein.json"
    private let stufen = "zusatz-s6-bestand-stufen.json"
    private let bewusstsein = "zusatz-s6-bestand-bewusstsein.json"
    private let vermeiden = "zusatz-s6-bestand-vermeiden.json"

    // MARK: - Helfer

    /// Liefert die Gewohnheit (frischer Speicher), oeffnet die Tracker-Liste und gibt die Statusanzeige ihrer Zeile zurueck.
    private func deliverAndReadStatus(_ d: ChainDelivery.Item) throws -> (identifier: String, text: String) {
        start(d, reset: true)
        waitForTrackerRow(d)
        return try XCTUnwrap(trackerStatus(d), "Statusanzeige der Zeile fehlt (\(d.itemId))")
    }

    private func dailyGoal(_ d: ChainDelivery.Item) throws -> Int {
        try XCTUnwrap(itemDict(d)["dailyGoal"] as? Int, "Lieferung \(d.itemId) traegt kein dailyGoal")
    }

    // MARK: - AC-11

    /// Verhalten (AC-11, AC-G-46): Given eine eingespeiste Lieferung mit einer Gewohnheit, When die Tracker-Liste geoeffnet
    /// wird, Then steht die Gewohnheit mit ihrem gelieferten Namen da, und ihre Zeile besteht nur aus gelieferten Daten
    /// (Name, Symbol) und den bekannten Kennungen der Zeile: kein weiteres Textelement, also in keiner Sprache ein
    /// Herkunftskennzeichen.
    func testGelieferteGewohnheitErscheintOhneKennzeichen() throws {
        let d = try ChainDelivery(vermeiden).base()
        let mode = delivered(d, "mode")
        start(d)
        let row = waitForTrackerRow(d)

        XCTAssertTrue(row.staticTexts.matching(NSPredicate(format: "label == %@", delivered(d, "symbol"))).firstMatch.exists,
                      "Das gelieferte Symbol fehlt in der Zeile")
        XCTAssertTrue(inTrackerRow(d, trackerStatusPrefix + mode).waitForExistence(timeout: 5),
                      "\(trackerStatusPrefix)\(mode) fehlt in der Zeile")
        XCTAssertTrue(inTrackerRow(d, trackerQuickLogPrefix + mode).exists,
                      "\(trackerQuickLogPrefix)\(mode) fehlt in der Zeile (Knopf mit Text braucht eine Kennung)")
        XCTAssertTrue(inTrackerRow(d, trackerEditButtonId).exists, "\(trackerEditButtonId) fehlt in der Zeile")

        let unexpected = unexpectedContentInTrackerRow(d)
        XCTAssertEqual(unexpected, [], "Die Zeile traegt mehr als gelieferte Daten und bekannte Kennungen: \(unexpected)")
    }

    // MARK: - AC-12

    /// Verhalten (AC-12): Given die gelieferte Gewohnheit, When ein zweiter Start (ohne Reset) die Ruecknahme liefert,
    /// Then ist die Gewohnheit weiter in der Tracker-Liste, mit demselben Namen.
    func testGewohnheitBleibtNachRuecknahmeSichtbar() throws {
        let d = try ChainDelivery(zaehler).base()
        start(d)
        waitForTrackerRow(d)
        app.terminate()

        start(withdrawalItem(d), reset: false)
        waitForTrackerRow(d)
        XCTAssertNotNil(trackerStatus(d), "Die Zeile muss nach der Ruecknahme vollstaendig bleiben")
    }

    // MARK: - #233 Schnitt 1, Bestand `tracker_create` am Bildschirm (AC-G-16, E8)

    /// Verhalten: Eine Ja/Nein-Gewohnheit zeigt in ihrer Zeile die Statusanzeige mit der Kennung `trackerStatus_yesNo`.
    func testBestandJaNeinZeigtStatus() throws {
        let status = try deliverAndReadStatus(try ChainDelivery(jaNein).base())
        XCTAssertEqual(status.identifier, "trackerStatus_yesNo", "Kennung der Statusanzeige")
        XCTAssertFalse(status.text.trimmingCharacters(in: .whitespaces).isEmpty, "Statusanzeige ist leer")
    }

    /// Verhalten: Eine Gewohnheit mit Stufen zeigt in ihrer Zeile die Statusanzeige mit der Kennung `trackerStatus_levels`.
    func testBestandStufenZeigtStatus() throws {
        let status = try deliverAndReadStatus(try ChainDelivery(stufen).base())
        XCTAssertEqual(status.identifier, "trackerStatus_levels", "Kennung der Statusanzeige")
        XCTAssertFalse(status.text.trimmingCharacters(in: .whitespaces).isEmpty, "Statusanzeige ist leer")
    }

    /// Verhalten: Eine Bewusstseins-Gewohnheit zeigt in ihrer Zeile die Statusanzeige mit `trackerStatus_awareness`
    /// und ohne Eintrag den Zaehler 0.
    func testBestandBewusstseinZeigtStatus() throws {
        let status = try deliverAndReadStatus(try ChainDelivery(bewusstsein).base())
        XCTAssertEqual(status.identifier, "trackerStatus_awareness", "Kennung der Statusanzeige")
        XCTAssertTrue(digits(in: status.text).contains(0), "Ohne Eintrag erwartet 0 bemerkt, Anzeige: '\(status.text)'")
    }

    /// Verhalten: Eine Vermeiden-Gewohnheit zeigt in ihrer Zeile die Statusanzeige mit `trackerStatus_avoidance`
    /// und ohne Eintrag die Serie 0.
    func testBestandVermeidenZeigtStatus() throws {
        let status = try deliverAndReadStatus(try ChainDelivery(vermeiden).base())
        XCTAssertEqual(status.identifier, "trackerStatus_avoidance", "Kennung der Statusanzeige")
        XCTAssertTrue(digits(in: status.text).contains(0), "Ohne Eintrag erwartet 0 Tage, Anzeige: '\(status.text)'")
    }

    /// Verhalten: Ein Zaehler zeigt Stand 0 und das gelieferte Tagesziel in der Statusanzeige (`trackerStatus_counter`).
    func testBestandTagesZielZeigtZaehlerStand() throws {
        let d = try ChainDelivery(zaehler).base()
        let goal = try dailyGoal(d)
        let status = try deliverAndReadStatus(d)
        XCTAssertEqual(status.identifier, "trackerStatus_counter", "Kennung der Statusanzeige")
        let found = digits(in: status.text)
        XCTAssertTrue(found.contains(goal), "Tagesziel \(goal) fehlt in der Statusanzeige: '\(status.text)'")
        XCTAssertTrue(found.contains(0), "Zaehlerstand 0 fehlt in der Statusanzeige: '\(status.text)'")
    }

    /// Verhalten: Die Zeile traegt je gelieferter Stufe einen Knopf `generic_<icon>`: drei in der Grundfassung, vier in der
    /// Variante `stufen-vier` (zwei Lieferungen, zwei verschiedene Anzeigen).
    func testBestandStufenZahlZeigtAnzahl() throws {
        let pair = try ChainDelivery(stufen)
        let basis = try pair.base()
        let variante = try pair.variant("stufen-vier")
        let stufenBasis = deliveredLevels(basis)
        let stufenVariante = deliveredLevels(variante)
        XCTAssertEqual(stufenBasis.count, 3, "Grundfassung traegt nicht drei Stufen")
        XCTAssertEqual(stufenVariante.count, 4, "Variante stufen-vier traegt nicht vier Stufen")

        for (what, d, levels) in [("Grundfassung", basis, stufenBasis), ("Variante stufen-vier", variante, stufenVariante)] {
            let status = try deliverAndReadStatus(d)
            XCTAssertEqual(status.identifier, "trackerStatus_levels", "\(what): Kennung der Statusanzeige")
            XCTAssertEqual(levelButtons(d).count, levels.count, "\(what): Zahl der Stufen-Knoepfe (\(levelButtonPrefix)<icon>) der Zeile")
            for level in levels {
                XCTAssertTrue(inTrackerRow(d, levelButtonPrefix + level.icon).exists,
                              "\(what): Knopf \(levelButtonPrefix)\(level.icon) der gelieferten Stufe fehlt in der Zeile")
            }
            app.terminate()
        }
    }

    /// Verhalten (AC-G-16, zwei Lieferungen je Angabe): Die Zahl des Tagesziels in `trackerStatus_counter` folgt der Lieferung:
    /// Grundfassung zeigt ihr `dailyGoal`, die Variante `ziel-andere` das andere.
    func testVarianteDailyGoalAendertZaehlerStand() throws {
        let pair = try ChainDelivery(zaehler)
        let basis = try pair.base()
        let variante = try pair.variant("ziel-andere")
        let zielBasis = try dailyGoal(basis)
        let zielVariante = try dailyGoal(variante)
        XCTAssertNotEqual(zielBasis, zielVariante, "Die Variante ziel-andere aendert das Tagesziel nicht")

        let statusBasis = try deliverAndReadStatus(basis)
        XCTAssertEqual(statusBasis.identifier, "trackerStatus_counter", "Grundfassung: Kennung der Statusanzeige")
        XCTAssertTrue(digits(in: statusBasis.text).contains(zielBasis),
                      "Grundfassung: Tagesziel \(zielBasis) fehlt in der Statusanzeige: '\(statusBasis.text)'")
        app.terminate()

        let statusVariante = try deliverAndReadStatus(variante)
        XCTAssertEqual(statusVariante.identifier, "trackerStatus_counter", "Variante: Kennung der Statusanzeige")
        let found = digits(in: statusVariante.text)
        XCTAssertTrue(found.contains(zielVariante), "Variante: Tagesziel \(zielVariante) fehlt in der Statusanzeige: '\(statusVariante.text)'")
        XCTAssertFalse(found.contains(zielBasis), "Variante zeigt noch das Tagesziel der Grundfassung: '\(statusVariante.text)'")
    }

    // MARK: - Runde 7 (AC-47)

    /// Verhalten (Runde 7, tracker.levels[].icon): Das Zeichen einer Stufe steht auf ihrem Knopf `generic_<icon>`. Grundfassung und
    /// Variante `stufen-icon-anders` (Paar `zusatz-s6-bestand-stufen`, change.path levels.0.icon) haben gleich viele Stufen mit
    /// gleichen Namen; der Knopf der ersten Stufe traegt in jeder Lieferung nur ihr eigenes Zeichen.
    func testStufenIconAendertDenKnopfDerZeile() throws {
        let pair = try ChainDelivery(stufen)
        let basis = try pair.base(), variante = try pair.variant("stufen-icon-anders")
        let a = deliveredLevels(basis), b = deliveredLevels(variante)
        XCTAssertEqual(a.map(\.name), b.map(\.name), "nur das Zeichen darf sich aendern")
        XCTAssertNotEqual(a[0].icon, b[0].icon, "Paar: stufen-icon-anders ohne anderes Zeichen")

        _ = try deliverAndReadStatus(basis)
        XCTAssertTrue(inTrackerRow(basis, levelButtonPrefix + a[0].icon).exists, "Grundfassung: Knopf mit Zeichen \(a[0].icon) fehlt")
        XCTAssertFalse(inTrackerRow(basis, levelButtonPrefix + b[0].icon).exists, "Grundfassung zeigt schon das Zeichen der Variante")
        app.terminate()

        _ = try deliverAndReadStatus(variante)
        XCTAssertTrue(inTrackerRow(variante, levelButtonPrefix + b[0].icon).exists, "Variante: Knopf mit Zeichen \(b[0].icon) fehlt")
        XCTAssertFalse(inTrackerRow(variante, levelButtonPrefix + a[0].icon).exists, "Variante zeigt noch das Zeichen der Grundfassung")
    }

    /// Verhalten (Runde 7, tracker.mode): Die Art der Gewohnheit bestimmt die Statusanzeige der Zeile. Grundfassung (`awareness`)
    /// zeigt `trackerStatus_awareness`, die Variante `modus-vermeiden` (Paar `zusatz-s6-bestand-bewusstsein`, change.path mode,
    /// Wert `avoidance`) `trackerStatus_avoidance`.
    func testModusBestimmtDieStatusanzeigeDerZeile() throws {
        let pair = try ChainDelivery(bewusstsein)
        let basis = try pair.base(), variante = try pair.variant("modus-vermeiden")
        XCTAssertEqual(delivered(basis, "mode"), "awareness", "Paar: Grundfassung nicht awareness")
        XCTAssertEqual(delivered(variante, "mode"), "avoidance", "Paar: modus-vermeiden nicht avoidance")

        XCTAssertEqual(try deliverAndReadStatus(basis).identifier, "trackerStatus_awareness", "Grundfassung: Statusanzeige")
        app.terminate()
        XCTAssertEqual(try deliverAndReadStatus(variante).identifier, "trackerStatus_avoidance", "Variante: Statusanzeige")
    }
}
