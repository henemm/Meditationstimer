//
//  KetteMeditationKlangUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #235 (#229 Schnitt 3). Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md,
//  AC-S3-3 (Klang) und Tabelle "Wirkung je Angabe" (bell.atStart, bell.soft, bell: {}).
//  Aufruf: ./Scripts/run-uitests.sh KetteMeditationKlangUITests/   (Schraegstrich am Ende)
//
//  Klangprotokoll (neu): Das DEBUG-Pruefelement `atem.session.liveStep` haengt an seinen Wert `|bells=<liste>` an:
//  alle in der Sitzung bisher gespielten Glocken in Reihenfolge, kommagetrennt, je `takt:soft` oder `takt:normal`,
//  leer, wenn keine (z. B. `kind=timed|section=1/2|total=closed|ended=0|bells=takt:normal`). Kein Ton wird gemessen;
//  belegt ist die Entscheidung am Aufruf. Erwartete Glocken kommen aus den Paar-Dateien.
//

import XCTest

final class KetteMeditationKlangUITests: KetteMeditationBasis {

    /// Startet `item` und prueft das Klangprotokoll zu Beginn des ersten Abschnitts gegen die Paar-Datei.
    private func checkStartBells(_ item: ChainDelivery.Item, _ what: String,
                                 file: StaticString = #filePath, line: UInt = #line) throws -> [String] {
        let expected = expectedStartBells(try XCTUnwrap(sections(try content(item)).first, file: file, line: line))
        deliverFresh(item, file: file, line: line)
        try start(try itemName(item), file: file, line: line)
        expectBells(expected, within: 10, what, file: file, line: line)
        return expected
    }

    /// Verhalten (bell.atStart true): s4 Basis spielt zu Beginn des ersten Abschnitts eine Glocke (ein Eintrag im
    /// Klangprotokoll), `bell-atstart-false` keine.
    func testGlockeAmAbschnittsanfang() throws {
        let pair = try ChainDelivery("s4-zazen-25.json")
        let base = try checkStartBells(try pair.base(), "s4 Basis: Glocke am Abschnittsanfang")
        XCTAssertEqual(base.count, 1, "s4 Basis soll mit genau einer Glocke beginnen")
        let variant = try checkStartBells(try pair.variant("bell-atstart-false"), "s4 bell-atstart-false: keine Anfangsglocke")
        XCTAssertEqual(variant, [], "bell-atstart-false soll ohne Anfangsglocke beginnen")
        app.terminate()
    }

    /// Verhalten (bell.atStart: false ausdruecklich): `zusatz-s4-gehmeditation` ↔ `bell-atstart-false`: ohne Glocke am
    /// Anfang; die Intervallglocken (Marken im Ring) bleiben gleich.
    func testAtStartFalseOhneAnfangsglocke() throws {
        let pair = try ChainDelivery("zusatz-s4-gehmeditation.json")
        let baseItem = try pair.base(), variantItem = try pair.variant("bell-atstart-false")
        let base = try checkStartBells(baseItem, "Gehmeditation Basis")
        XCTAssertTrue(remaining.waitForExistence(timeout: 5), "Ring der Stille fehlt")
        let baseMarks = bellMarks.count
        let variant = try checkStartBells(variantItem, "Gehmeditation bell-atstart-false")
        XCTAssertEqual(variant, [], "bell-atstart-false: keine Glocke am Anfang")
        XCTAssertNotEqual(base, variant, "Basis und Variante sollen sich am Anfang unterscheiden")
        XCTAssertTrue(remaining.waitForExistence(timeout: 5), "Ring der Stille fehlt")
        XCTAssertEqual(bellMarks.count, baseMarks, "Intervallglocken (Marken) bleiben bei atStart false")
        XCTAssertEqual(bellMarks.count, intervalBellCount(sections(try content(variantItem))[0]))
        app.terminate()
    }

    /// Verhalten (bell.soft): s5 Basis (`soft: true`) beginnt mit `takt:soft`, `bell-soft-false` mit `takt:normal`;
    /// `zusatz-s4-stille-kurz` Basis mit `takt:normal`, `bell-soft-true` mit `takt:soft`.
    func testLeiseGlockeImKlangprotokoll() throws {
        let s5 = try ChainDelivery("s5-koerperreise-am-abend.json")
        XCTAssertEqual(try checkStartBells(try s5.base(), "s5 Basis (soft)"), ["takt:soft"])
        XCTAssertEqual(try checkStartBells(try s5.variant("bell-soft-false"), "s5 bell-soft-false"), ["takt:normal"])

        let kurz = try ChainDelivery("zusatz-s4-stille-kurz.json")
        XCTAssertEqual(try checkStartBells(try kurz.base(), "Kurze Stille Basis"), ["takt:normal"])
        XCTAssertEqual(try checkStartBells(try kurz.variant("bell-soft-true"), "Kurze Stille bell-soft-true"), ["takt:soft"])
        app.terminate()
    }

    /// Verhalten (bell: {}): s4 Basis beginnt mit Glocke und hat Marken; `bell-leer` beginnt ohne Glocke
    /// (Klangprotokoll leer) und ohne Glockenmarken.
    func testLeeresBellKlangprotokoll() throws {
        let pair = try ChainDelivery("s4-zazen-25.json")
        let variantItem = try pair.variant("bell-leer")
        let index = try XCTUnwrap(firstDifference(try content(try pair.base()), try content(variantItem), key: "bell"))
        XCTAssertEqual(index, 0, "bell-leer soll den ersten Abschnitt betreffen")
        XCTAssertEqual((sections(try content(variantItem))[0]["bell"] as? KetteJson)?.isEmpty, true, "bell-leer traegt nicht bell: {}")

        XCTAssertEqual(try checkStartBells(try pair.base(), "s4 Basis"), ["takt:normal"])
        XCTAssertTrue(remaining.waitForExistence(timeout: 5), "Ring der Stille fehlt")
        XCTAssertGreaterThan(bellMarks.count, 0, "s4 Basis hat Glockenmarken")

        XCTAssertEqual(try checkStartBells(variantItem, "s4 bell-leer"), [])
        XCTAssertTrue(remaining.waitForExistence(timeout: 5), "Ring der Stille fehlt")
        XCTAssertEqual(bellMarks.count, 0, "bell: {} darf keine Glockenmarken haben")
        app.terminate()
    }

    /// Verhalten (AC-S3-3): `zusatz-s4-stille-kurz` laeuft bis zum Ende; unmittelbar vor dem Schliessen nennt das
    /// Klangprotokoll alle Glocken des Ablaufs in Reihenfolge (Anfangsglocken und Intervallglocken laut Paar-Datei).
    func testGlockenProtokollNachAblauf() throws {
        let item = try ChainDelivery("zusatz-s4-stille-kurz.json").base()
        let c = try content(item)
        let expected = expectedAllBells(c)
        XCTAssertFalse(expected.isEmpty, "Kurze Stille soll Glocken haben")
        deliverFresh(item)
        try start(try itemName(item))

        var last: [String]?
        var sawField = false
        let deadline = Date().addingTimeInterval(TimeInterval(silenceSeconds(c) + 30))
        while Date() < deadline, liveStep.exists {
            if let now = bells() { last = now; sawField = true }
            if last == expected { break }
            pause(0.5)
        }
        XCTAssertTrue(sawField, "Klangprotokoll bells= fehlt im Pruefelement: \(liveRaw() ?? "-")")
        XCTAssertEqual(last, expected, "Klangprotokoll nach Ablauf soll alle Glocken in Reihenfolge nennen")
        app.terminate()
    }

    /// Pruefwert `gong=<n>` (Runde 7, breath.endGong): Anzahl der gespielten Schlussgongs am Ende des Ablaufs, zuletzt gelesener Wert
    /// vor dem Schliessen der Sitzung; nil, wenn das Feld nie im Pruefelement stand. (Neu fuer die gruene Phase: `gong=` am Wert von
    /// `atem.session.liveStep`, 0 oder 1, bleibt bis zum Schliessen stehen; kein Ton wird gemessen, belegt ist der Aufruf.)
    private func lastGongField(_ item: ChainDelivery.Item) throws -> String? {
        deliverFresh(item)
        try start(try itemName(item))
        let deadline = Date().addingTimeInterval(TimeInterval(silenceSeconds(try content(item)) + 30))
        var last: String?
        while Date() < deadline, liveStep.exists {
            if let gong = liveFields()?["gong"] { last = gong }
            pause(0.5)
        }
        app.terminate()
        return last
    }

    /// Verhalten (Runde 7, breath.endGong): `zusatz-s4-stille-kurz` spielt am Ende einen Schlussgong (`gong=1`), die Variante
    /// `endgong-false` keinen (`gong=0`); Basis und Variante im selben Test, nur `endGong` unterscheidet sie.
    func testSchlussgongImKlangprotokoll() throws {
        let pair = try ChainDelivery("zusatz-s4-stille-kurz.json")
        let base = try pair.base(), variant = try pair.variant("endgong-false")
        XCTAssertEqual(try content(base)["endGong"] as? Bool, true, "Paar: Basis ohne endGong true")
        XCTAssertEqual(try content(variant)["endGong"] as? Bool, false, "Paar: endgong-false ohne endGong false")
        XCTAssertEqual(try lastGongField(base), "1", "Basis: Schlussgong am Ende (Pruefwert gong=1 fehlt oder ist 0)")
        XCTAssertEqual(try lastGongField(variant), "0", "endgong-false: kein Schlussgong (Pruefwert gong=0 fehlt oder ist 1)")
    }
}
