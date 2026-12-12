//
//  KettenprobeLoeschenUITests.swift
//  LeanHealthTimerUITests
//
//  #262 (S13 Schnitt 4, Teil von #230), N4. Spec: docs/specs/fast/feat-262-kettenprobe-abschluss.md.
//  Aufruf: Scripts/kettenprobe.sh KettenprobeLoeschenUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//
//  Je Test: Claude liefert, Henning loescht (bzw. legt an), die App endet im selben Augenblick, startet neu und holt erneut ab.
//  Beendet wird ohne Pause und ohne Wechsel in den Hintergrund: Was dann noch nicht gespeichert ist, ist verloren.
//

import XCTest

final class KettenprobeLoeschenUITests: KettenprobeUITestCase {

    // MARK: - Hilfen

    /// Tippt den letzten Knopf des Weges und beendet die App sofort danach.
    private func tippeUndBeende(_ knopf: XCUIElement, _ was: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(wartetAntippbar(knopf, timeout: 15), "\(was): Knopf fehlt", file: file, line: line)
        knopf.tap()
        app.terminate()
        XCTAssertEqual(app.state, .notRunning, "\(was): App laeuft nach dem Beenden weiter", file: file, line: line)
    }

    /// Oeffnet die Rueckfrage zum Loeschen: im Formular bis zum Knopf blaettern und ihn antippen.
    private func oeffneRueckfrage(_ loeschen: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(scrollTo(loeschen, timeout: 3), "Loeschen fehlt im Bearbeiten-Blatt", file: file, line: line)
        loeschen.tap()
    }

    /// Bild vom Ende der Liste: Dort stuende der gelieferte Inhalt.
    private func bildVomEnde(_ name: String) {
        for _ in 0..<5 { app.swipeUp(velocity: .fast) }
        bild(name)
    }

    /// Kennungen der Inhalte von Claude, wie die App sie zuletzt gemeldet hat.
    private func vonClaude(_ art: String) throws -> [String] {
        (try gelesen("catalog", ["kind": art, "origin": "claude"])["items"] as? [KetteJson] ?? []).compactMap { $0["id"] as? String }
    }

    /// Ein Feld des Inhalts in der Abschrift der App.
    private func gemeldet(_ b: Bestellung, _ feld: String) throws -> String? {
        (try gelesen("show", ["id": b.itemId])["item"] as? KetteJson)?[feld] as? String
    }

    /// Der Dienst fuehrt weiter nur die eine, angenommene Lieferung, und die App meldet den Inhalt nicht mehr.
    private func pruefeNichtErneutGeliefert(_ bestellungen: [Bestellung], _ art: String, file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(try vonClaude(art), [], "App meldet Geloeschtes noch", file: file, line: line)
        let alle = try gelesen("delivery_status")["deliveries"] as? [KetteJson] ?? []
        XCTAssertEqual(Set(alle.compactMap { $0["deliveryId"] as? String }), Set(bestellungen.map(\.deliveryId)), "Lieferungen am Dienst",
                       file: file, line: line)
        XCTAssertEqual(alle.compactMap { $0["state"] as? String }, alle.map { _ in "accepted" }, "Es wartet noch etwas", file: file, line: line)
    }

    // MARK: - N4: Meditation

    /// Verhalten: Given „Zazen 25" ist da, When Henning sie loescht und die App sofort endet, Then bleibt sie nach dem Neustart und
    /// nach erneutem Abholen weg.
    func testN4_GeloeschteMeditationBleibtWeg() throws {
        let paar = try KettenprobePaar("s4-zazen-25.json")
        let name = try paar.name()
        try anmelden()
        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)
        pruefeZeile(name)
        XCTAssertEqual(try gemeldet(bestellung, "description"), try XCTUnwrap(paar.input["description"] as? String), "Beschreibung")
        bild("Meditation vor dem Loeschen")

        XCTAssertTrue(scrollTo(rowInfo(name)), "Knopfreihe unter '\(name)' nicht frei")
        let titel = app.staticTexts[name].firstMatch.frame
        let bearbeiten = app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
            .filter { $0.isHittable && $0.frame.midY > titel.midY && $0.frame.midY - titel.midY < 150 }
            .min { $0.frame.midY < $1.frame.midY }
        try XCTUnwrap(bearbeiten, "Knopf Bearbeiten unter '\(name)' fehlt").tap()
        oeffneRueckfrage(app.meditationElement("atem.editor.delete"))
        tippeUndBeende(app.meditationElement("atem.editor.deleteConfirm"), "Meditation loeschen")

        for wann in ["nach dem Neustart", "nach erneutem Abholen"] {
            try holeAb()
            pruefeKeineZeile(name)
            bildVomEnde("Meditation geloescht, \(wann)")
            try pruefeNichtErneutGeliefert([bestellung], "breath")
        }
    }

    // MARK: - N4: Programm

    /// Verhalten: Given „Kraft zu Hause" ist da, When Henning es loescht und die App sofort endet, Then bleibt es nach dem Neustart und
    /// nach erneutem Abholen weg, die uebrigen Programme bleiben.
    func testN4_GeloeschtesProgrammBleibtWeg() throws {
        let paar = try KettenprobePaar("s1-kraft-zu-hause.json")
        let name = try paar.name()
        let vorher = try anmeldenUndKartenLesen()
        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)
        pruefeProgramme(vorher + [name], "nach dem Abholen")
        XCTAssertEqual(try gemeldet(bestellung, "description"), try XCTUnwrap(paar.input["description"] as? String), "Beschreibung")

        XCTAssertTrue(scrollTo(karte(name, "edit")), "Knopf Bearbeiten an '\(name)' fehlt")
        bild("Programm vor dem Loeschen")
        karte(name, "edit").tap()
        oeffneRueckfrage(app.meditationElement("workout.setEditor.delete"))
        tippeUndBeende(app.meditationElement("workout.setEditor.deleteConfirm"), "Programm loeschen")

        for wann in ["nach dem Neustart", "nach erneutem Abholen"] {
            try holeAb()
            pruefeProgramme(vorher, wann)
            bildVomEnde("Programm geloescht, \(wann)")
            try pruefeNichtErneutGeliefert([bestellung], "program")
        }
    }

    // MARK: - N4: Gewohnheiten

    /// Verhalten: Given eine Gewohnheit in der Liste und eine Karte unter „Heute", When Henning beide loescht und die App je sofort endet,
    /// Then bleiben beide weg; When er eine eigene Gewohnheit anlegt und die App sofort endet, Then ist sie nach dem Neustart da.
    func testN4_GeloeschteGewohnheitenBleibenWeg() throws {
        let gewohnheit = try KettenprobePaar("zusatz-s6-bestand-ja-nein.json"), frage = try KettenprobePaar("s6-schlaf-check.json")
        let name = try gewohnheit.name(), eigene = "Probe 262"
        try anmelden()
        let bestellungen = try [gewohnheit, frage].map { try liefere($0) }
        try holeAb()
        for b in bestellungen { try warteAufAngenommen(b.deliveryId) }
        let id = kartenId(bestellungen[1], gewohnheit: true)
        pruefeKarten([id], "nach dem Abholen")
        pruefeText(id, "challengeQuestionText", try XCTUnwrap(frage.input["text"] as? String))
        bild("Karte vor dem Loeschen")
        XCTAssertTrue(sichtbar(zeile(name)), "'\(name)' fehlt nach dem Abholen")
        bild("Gewohnheiten vor dem Loeschen")

        loescheZeileUndBeende(name)
        try holeAb()
        pruefeKarten([id], "nach dem Loeschen der Gewohnheit")
        XCTAssertFalse(sichtbar(zeile(name), timeout: 1), "'\(name)' ist nach dem Neustart wieder da")

        loescheKarteUndBeende(id)
        try holeAb()
        pruefeKarten([], "nach dem Loeschen der Karte")
        bild("Beide Gewohnheiten geloescht, nach dem Neustart")
        try pruefeNichtErneutGeliefert(bestellungen, "tracker")

        XCTAssertFalse(sichtbar(zeile(eigene), timeout: 1), "'\(eigene)' steht schon vor dem Anlegen da")
        legeAnUndBeende(eigene)
        try holeAb()
        pruefeKarten([], "nach erneutem Abholen")
        XCTAssertTrue(sichtbar(zeile(eigene)), "Eigene Gewohnheit '\(eigene)' ist nach dem sofortigen Beenden verloren")
        bild("Eigene Gewohnheit nach dem Neustart")
        XCTAssertFalse(sichtbar(zeile(name), timeout: 1), "'\(name)' ist nach erneutem Abholen wieder da")
        try pruefeNichtErneutGeliefert(bestellungen, "tracker")
    }

    /// „…" an der Zeile → Bearbeiten-Blatt → Loeschen → Rueckfrage. Die beiden Knoepfe haben keine Kennung, deshalb der Wortlaut aus dem
    /// Textkatalog der App in der Sprache des Simulators.
    private func loescheZeileUndBeende(_ name: String) {
        tippe(name, "trackerEditButton")
        XCTAssertTrue(app.meditationElement("trackerEditorDone").waitForExistence(timeout: 10), "Bearbeiten-Blatt oeffnet nicht")
        oeffneRueckfrage(app.buttons[UITestCatalog.text("Delete Tracker")].firstMatch)
        tippeUndBeende(app.buttons[UITestCatalog.text("Delete")].firstMatch, "Gewohnheit loeschen")
    }

    /// Menue „…" der Karte → Loeschen → Rueckfrage.
    private func loescheKarteUndBeende(_ id: String) {
        let ende = id.dropFirst("challengeCard_".count)
        let menue = app.meditationElement("challengeMenu_\(ende)"), eintrag = app.meditationElement("challengeMenuDelete_\(ende)")
        XCTAssertTrue(sichtbar(menue), "Menue der Karte fehlt")
        menue.tap()
        XCTAssertTrue(wartetAntippbar(eintrag, timeout: 10), "Menueeintrag Loeschen fehlt")
        eintrag.tap()
        tippeUndBeende(app.meditationElement("challengeDeleteConfirm_\(ende)"), "Karte loeschen")
    }

    /// Gewohnheit hinzufuegen → eigene → Name → Erstellen (ohne Kennung, Wortlaut aus dem Textkatalog).
    private func legeAnUndBeende(_ name: String) {
        let hinzu = app.meditationElement("addTrackerButton"), eigene = app.meditationElement("customTrackerButton")
        XCTAssertTrue(sichtbar(hinzu), "Knopf Gewohnheit hinzufuegen fehlt")
        hinzu.tap()
        XCTAssertTrue(scrollTo(eigene, timeout: 3), "Eintrag fuer eine eigene Gewohnheit fehlt")
        eigene.tap()
        let feld = app.textFields.firstMatch
        XCTAssertTrue(wartetAntippbar(feld, timeout: 10), "Feld fuer den Namen fehlt")
        feld.tap()
        feld.typeText(name)
        tippeUndBeende(app.buttons[UITestCatalog.text("Create")].firstMatch, "Gewohnheit anlegen")
    }
}
