//
//  KetteMeditationAnzeigeUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #235 (#229 Schnitt 3). Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md,
//  AC-S3-1 (Kette geschlossen) und Tabelle "Wirkung je Angabe" (symbol, description, display, text im Atem-Abschnitt).
//  Aufruf: ./Scripts/run-uitests.sh KetteMeditationAnzeigeUITests/   (Schraegstrich am Ende)
//
//  Jede Lieferung kommt unveraendert aus einer Paar-Datei (`ChainDelivery`); Basis und Variante werden nacheinander
//  eingespeist, erwartet wird ein verschiedenes Ergebnis. Neue Kennungen: `atem.row.<name>.symbol`, `atem.row.<name>.infoText`.
//

import XCTest

final class KetteMeditationAnzeigeUITests: KetteMeditationBasis {

    /// Verhalten (AC-S3-1): Jede Meditations-Lieferung aus den Paar-Dateien (14 Paare: s2, s4, s5, s11 und zehn
    /// `zusatz-…`) wird angenommen und erscheint in der Liste "Meditationen" (Zeile ueber ihre Kennung).
    func testJedePaarLieferungWirdAngenommen() throws {
        let meditation = Set(Self.meditationPairFiles())
        let files = ChainDelivery.allFiles.filter { meditation.contains($0) }
        XCTAssertEqual(files.count, 14, "14 Meditations-Paare mit delivery erwartet, vorhanden: \(files)")
        XCTAssertEqual(Set(files), meditation, "Paar-Dateien der Meditation ohne delivery: \(meditation.subtracting(files).sorted())")
        for fileName in files {
            let item = try ChainDelivery(fileName).base()
            let name = try itemName(item)
            deliver(item)
            XCTAssertTrue(scrollTo(rowInfo(name), timeout: 30),
                          "\(fileName): Zeile 'atem.row.\(name).info' fehlt in der Liste 'Meditationen' (Lieferung nicht angenommen)")
        }
    }

    /// Verhalten (symbol): `zusatz-s2-kreis-flach` Basis und `symbol-anders`: das Symbol der Zeile
    /// (`atem.row.<name>.symbol`) traegt jeweils das gelieferte Zeichen.
    func testSymbolErscheintInDerZeile() throws {
        let pair = try ChainDelivery("zusatz-s2-kreis-flach.json")
        let base = try pair.base(), variant = try pair.variant("symbol-anders")
        let baseSymbol = try XCTUnwrap(try content(base)["symbol"] as? String)
        let variantSymbol = try XCTUnwrap(try content(variant)["symbol"] as? String)
        XCTAssertNotEqual(baseSymbol, variantSymbol, "Variante symbol-anders muss ein anderes Symbol liefern")

        for (item, expected) in [(base, baseSymbol), (variant, variantSymbol)] {
            let name = try itemName(item)
            deliverFresh(item)
            rowTitle(name)
            let symbol = rowSymbol(name)
            XCTAssertTrue(symbol.waitForExistence(timeout: 10), "Kennung atem.row.\(name).symbol fehlt in der Zeile")
            XCTAssertEqual(currentLabel(symbol), expected, "Symbol der Zeile '\(name)' soll das gelieferte Zeichen sein")
        }
    }

    /// Verhalten (description): `zusatz-s2-kreis-flach` Basis zeigt im Info-Blatt die gelieferte Beschreibung
    /// (`atem.row.<name>.infoText`), `description-fehlt` zeigt keine.
    func testBeschreibungImInfoBlatt() throws {
        let pair = try ChainDelivery("zusatz-s2-kreis-flach.json")
        let base = try pair.base(), variant = try pair.variant("description-fehlt")
        let description = try XCTUnwrap(try content(base)["description"] as? String, "Basis ohne description")
        XCTAssertNil(try content(variant)["description"], "Variante description-fehlt traegt noch description")

        let name = try itemName(base)
        deliverFresh(base)
        rowTitle(name)
        XCTAssertTrue(scrollTo(rowInfo(name)), "Info-Knopf atem.row.\(name).info fehlt")
        rowInfo(name).tap()
        let text = rowInfoText(name)
        XCTAssertTrue(text.waitForExistence(timeout: 10), "Beschreibung atem.row.\(name).infoText fehlt im Info-Blatt")
        XCTAssertEqual(currentLabel(text), description, "Info-Blatt soll die gelieferte Beschreibung zeigen")

        let variantName = try itemName(variant)
        deliverFresh(variant)
        rowTitle(variantName)
        XCTAssertTrue(scrollTo(rowInfo(variantName)), "Info-Knopf atem.row.\(variantName).info fehlt (Claude-Inhalt hat immer Info)")
        rowInfo(variantName).tap()
        XCTAssertFalse(rowInfoText(variantName).waitForExistence(timeout: 5),
                       "Ohne description darf das Info-Blatt keine Beschreibung zeigen: \(currentLabel(rowInfoText(variantName)) ?? "-")")
    }

    /// Verhalten (display): s2 Basis (`display: circle`) zeigt den atmenden Kreis (`atem.session.circle`), die Variante
    /// `display-fehlt` die Ringe (`atem.session.phaseRing`).
    func testDisplayKreisGegenRinge() throws {
        let pair = try ChainDelivery("s2-wim-hof-runden.json")
        let base = try pair.base(), variant = try pair.variant("display-fehlt")
        XCTAssertEqual(try content(base)["display"] as? String, "circle")
        XCTAssertNil(try content(variant)["display"], "Variante display-fehlt traegt noch display")
        let circle = app.meditationElement("atem.session.circle"), ring = app.meditationElement("atem.session.phaseRing")

        deliverFresh(base)
        try start(try itemName(base))
        XCTAssertTrue(circle.waitForExistence(timeout: 10), "Basis (circle): Kreis atem.session.circle fehlt")
        XCTAssertFalse(ring.exists, "Basis (circle): Ringe duerfen nicht erscheinen")

        deliverFresh(variant)
        try start(try itemName(variant))
        XCTAssertTrue(ring.waitForExistence(timeout: 10), "Variante ohne display: Ringe atem.session.phaseRing fehlen")
        XCTAssertFalse(circle.exists, "Variante ohne display: Kreis darf nicht erscheinen")
        app.terminate()
    }

    /// Verhalten (text im Atem-Abschnitt): s2 Basis hat keinen Satz (`atem.session.sectionText` fehlt), die Variante
    /// `text-gesetzt` zeigt den gelieferten Satz des ersten Abschnitts.
    func testTextImAtemAbschnitt() throws {
        let pair = try ChainDelivery("s2-wim-hof-runden.json")
        let base = try pair.base(), variant = try pair.variant("text-gesetzt")
        let index = try XCTUnwrap(firstDifference(try content(base), try content(variant), key: "text"), "text-gesetzt aendert keinen text")
        XCTAssertEqual(index, 0, "text-gesetzt soll den ersten (sofort laufenden) Abschnitt betreffen")
        let sentence = try XCTUnwrap(sections(try content(variant))[index]["text"] as? String)

        deliverFresh(base)
        try start(try itemName(base))
        XCTAssertTrue(app.meditationElement("atem.session.circle").waitForExistence(timeout: 10), "Sitzung zeigt keinen Ring")
        XCTAssertFalse(sectionText.exists, "Basis ohne text: Satz-Anzeige darf fehlen, ist: \(currentLabel(sectionText) ?? "-")")

        deliverFresh(variant)
        try start(try itemName(variant))
        XCTAssertTrue(sectionText.waitForExistence(timeout: 10), "text-gesetzt: Satz atem.session.sectionText fehlt")
        XCTAssertEqual(currentLabel(sectionText), sentence, "Satz unter dem Ring soll der gelieferte sein")
        app.terminate()
    }

    /// Verhalten (#229 Runde 6, AC-41): `zusatz-s4-stille-kurz` Basis und Variante `why` (gleiche itemId, vorher Ruecknahme)
    /// zeigen im Info-Blatt (`atem.row.<name>.whyText`) jeweils genau die gelieferte Begruendung; beide unterscheiden sich.
    func testBegruendungImInfoBlatt() throws {
        let pair = try ChainDelivery("zusatz-s4-stille-kurz.json")
        let base = try pair.base(), variant = try pair.variant("why")
        func why(_ item: ChainDelivery.Item) throws -> String {
            let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? KetteJson)
            return try XCTUnwrap(root["why"] as? String, "Lieferung ohne why")
        }
        let baseWhy = try why(base), variantWhy = try why(variant)
        XCTAssertNotEqual(baseWhy, variantWhy, "Paar: Variante why traegt dieselbe Begruendung")
        XCTAssertEqual(base.itemId, variant.itemId, "Paar: Variante why soll dieselbe itemId tragen")

        for (item, expected, what) in [(base, baseWhy, "Basis"), (variant, variantWhy, "Variante why")] {
            let name = try itemName(item)
            deliverFresh(item)
            XCTAssertTrue(scrollTo(rowInfo(name), timeout: 30), "\(what): Info-Knopf atem.row.\(name).info fehlt")
            rowInfo(name).tap()
            let text = rowWhyText(name)
            XCTAssertTrue(text.waitForExistence(timeout: 10), "\(what): Begruendung atem.row.\(name).whyText fehlt im Info-Blatt")
            XCTAssertEqual(currentLabel(text), expected, "\(what): Info-Blatt soll genau die gelieferte Begruendung zeigen")
        }
        app.terminate()
    }
}
