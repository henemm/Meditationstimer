//
//  KetteMeditationNeustartUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #235 (#229 Schnitt 3). Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md, AC-S3-4.
//  Aufruf: ./Scripts/run-uitests.sh KetteMeditationNeustartUITests/   (Schraegstrich am Ende)
//
//  Genau ein langer Test: kurze Stille aus der Kette (`zusatz-s4-stille-kurz`, Basis) einspeisen, bis zum Ende spielen,
//  App mit `uitest-disk-store` neu starten (beim ersten Start zusaetzlich `uitest-reset-store`), Lieferung pruefen
//  und ein zweites Mal starten.
//

import XCTest

final class KetteMeditationNeustartUITests: KetteMeditationBasis {

    override func setUpWithError() throws {
        try super.setUpWithError()
        launchExtras = ["uitest-disk-store"]
    }

    /// Verhalten (AC-S3-4): Eine ueber die Kette gelieferte kurze Meditation laeuft bis zum Ende (Sitzung schliesst,
    /// Info-Knopf der Zeile wieder erreichbar); nach einem Neustart sind Name, Symbol und Folge unveraendert da und
    /// die Meditation laesst sich ein zweites Mal starten.
    func testGespielteMeditationUeberstehtNeustart() throws {
        let item = try ChainDelivery("zusatz-s4-stille-kurz.json").base()
        let c = try content(item)
        let name = try itemName(item)
        let symbol = try XCTUnwrap(c["symbol"] as? String)
        let total = resolvedCount(c)

        // Erster Start: frischer Speicher, Lieferung aus der Kette.
        withdraw([item.itemId])
        deliver(item, extra: ["uitest-reset-store"])
        rowTitle(name)
        XCTAssertTrue(rowSymbol(name).waitForExistence(timeout: 10), "Symbol atem.row.\(name).symbol fehlt vor dem Spielen")
        XCTAssertEqual(currentLabel(rowSymbol(name)), symbol)
        try start(name)
        expectLive(["section": "1/\(total)"], within: 10, "Erster Lauf: Folge")
        XCTAssertTrue(waitUntilGone(liveStep, timeout: TimeInterval(silenceSeconds(c) + 30)),
                      "Meditation endet nicht nach \(silenceSeconds(c)) s")
        XCTAssertTrue(scrollTo(rowInfo(name)), "Nach dem Ende ist die Zeile '\(name)' nicht wieder erreichbar")
        app.terminate()

        // Neustart ohne Lieferung, gleicher Speicher.
        launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht nach dem Neustart")
        app.tabBars.buttons.element(boundBy: 0).tap()
        rowTitle(name)
        XCTAssertTrue(scrollTo(rowInfo(name)), "Nach dem Neustart fehlt die Zeile '\(name)'")
        XCTAssertTrue(rowSymbol(name).waitForExistence(timeout: 10), "Symbol atem.row.\(name).symbol fehlt nach dem Neustart")
        XCTAssertEqual(currentLabel(rowSymbol(name)), symbol, "Symbol nach dem Neustart unveraendert")

        try start(name)
        expectLive(["section": "1/\(total)", "ended": "0"], within: 10, "Zweiter Lauf nach dem Neustart: Folge unveraendert")
        XCTAssertTrue(remaining.waitForExistence(timeout: 10), "Zweiter Lauf: Restzeit der Stille fehlt")
        let first = try XCTUnwrap(sections(c).first?["seconds"] as? Int)
        let rest = try XCTUnwrap(remainingSeconds(), "Restzeit nicht lesbar: \(currentLabel(remaining) ?? "-")")
        XCTAssertTrue((first - 6...first).contains(rest), "Zweiter Lauf: Restzeit soll bei \(first) s beginnen, ist \(rest) s")
        app.terminate()
    }
}
