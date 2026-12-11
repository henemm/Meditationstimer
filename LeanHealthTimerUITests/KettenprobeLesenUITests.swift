//
//  KettenprobeLesenUITests.swift
//  LeanHealthTimerUITests
//
//  #262 (S13 Schnitt 4, Teil von #230), AC-17 und AC-23. Spec: docs/specs/fast/feat-262-kettenprobe-abschluss.md.
//  Aufruf: Scripts/kettenprobe.sh KettenprobeLesenUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//
//  Was Claude liest, passt zu dem, was in der App steht; und was bei totem Dienst wartet, geht in keinem Bereich verloren.
//  Erwartete Werte stammen aus den Paaren des Vertrags, Kennungen vom Dienst; keine Sprache wird erzwungen.
//

import XCTest

final class KettenprobeLesenUITests: KettenprobeUITestCase {

    /// Ein gelieferter Inhalt: Art und Name, wie die Lesewerkzeuge sie nennen sollen, und die Felder, die Claude angegeben hat.
    private struct Inhalt {
        let art: String, name: String, eingabe: KetteJson, bestellung: Bestellung
        /// Gelieferter Text, den `show` unveraendert zeigen soll: Weg im Bestand und Wortlaut; nil, wenn die App die Art nicht meldet.
        let text: (weg: [String], wortlaut: String)?
    }

    /// Befund (#262): `TranscriptBuilder.build` schickt weder Erinnerungen noch Stufenplaene. `overview`, `catalog` und `show` kennen sie
    /// deshalb nicht, obwohl sie in der App stehen. Meldet die App eine dieser Arten, scheitert der Test: dann hier streichen.
    private static let nichtGemeldet: Set<String> = ["reminder", "challenge"]

    override func setUpWithError() throws {
        try super.setUpWithError()
        zusatzArgumente = ["uitest-reminders-list"]
    }

    // MARK: - AC-17: Lesewerkzeuge

    /// Verhalten: Given je ein gelieferter Inhalt je Art ist in der App, When Claude die Lesewerkzeuge aufruft, Then passen Zahlen,
    /// Kennungen, Namen und Texte zum Stand der App, `forms` beschreibt jede Art, und ein Wunsch ist am Dienst gespeichert.
    func testAC17_LesewerkzeugePassenZumStand() throws {
        try anmelden()
        try holeAb()
        app.terminate()
        let vorher = try zahlenJeArt()
        XCTAssertEqual(vorher.values.map { $0["claude"] ?? -1 }, vorher.map { _ in 0 }, "Vor der Lieferung zaehlt schon etwas von Claude")

        let inhalte = try liefereJeArt()
        try holeAb()
        for i in inhalte { try warteAufAngenommen(i.bestellung.deliveryId) }
        try pruefeInDerApp(inhalte)

        try pruefeUebersicht(inhalte, vorher)
        try pruefeBestand(inhalte)
        try pruefeFormen(inhalte)
        try pruefeWunsch()
    }

    /// Liefert je Art einen Inhalt; ersetzt werden nur vergebene Kennungen und das Startdatum.
    private func liefereJeArt() throws -> [Inhalt] {
        func inhalt(_ art: String, _ eingabe: KetteJson, _ b: Bestellung, _ weg: [String]?) throws -> Inhalt {
            let name = try XCTUnwrap((eingabe["name"] ?? eingabe["title"]) as? String, "\(art) ohne Namen")
            let text = try weg.map { weg in (weg, try XCTUnwrap(eingabe[weg.last ?? ""] as? String, "\(art) ohne \(weg)")) }
            return Inhalt(art: art, name: name, eingabe: eingabe, bestellung: b, text: text)
        }
        let uebung = try KettenprobePaar("zusatz-s1-uebung-wandengel.json"), programm = try KettenprobePaar("zusatz-s1-programm-eigene-uebung.json")
        let zazen = try KettenprobePaar("s4-zazen-25.json"), erinnerung = try KettenprobePaar("s10-zazen-25-erinnerung.json")
        let plan = try KettenprobePaar("s3-handy-beim-essen-weg.json"), frage = try KettenprobePaar("s6-schlaf-check.json")

        let uebungB = try liefere(uebung)
        var programmEingabe = programm.input
        var schritte = try XCTUnwrap(programmEingabe["steps"] as? [KetteJson])
        schritte[0]["exerciseId"] = uebungB.itemId
        programmEingabe["steps"] = schritte
        let zazenB = try liefere(zazen)
        let erinnerungEingabe = try eingabe(erinnerung, ziel: zazenB)
        return [
            try inhalt("exercise", uebung.input, uebungB, ["effect"]),
            try inhalt("program", programmEingabe, try bestelle(programm.tool, programmEingabe), ["description"]),
            try inhalt("breath", zazen.input, zazenB, ["description"]),
            try inhalt("reminder", erinnerungEingabe, try bestelle(erinnerung.tool, erinnerungEingabe), nil),
            try inhalt("challenge", plan.input, try liefereAbHeute(plan), nil),
            try inhalt("tracker", frage.input, try liefere(frage), ["card", "text"]),
        ]
    }

    private func eins(_ art: String, _ inhalte: [Inhalt]) throws -> Inhalt { try XCTUnwrap(inhalte.first { $0.art == art }, "\(art) fehlt") }

    /// Jeder Inhalt steht in der App; die Uebung zeigt sich im Programm, das auf sie verweist.
    private func pruefeInDerApp(_ inhalte: [Inhalt]) throws {
        let plan = try eins("challenge", inhalte), frage = try eins("tracker", inhalte), programm = try eins("program", inhalte)
        pruefeZeile(try eins("breath", inhalte).name)
        XCTAssertTrue(oeffneProgramme().contains(programm.name), "Programm '\(programm.name)' fehlt")
        XCTAssertTrue(scrollTo(karte(programm.name, "info")), "Info-Knopf der Karte fehlt")
        karte(programm.name, "info").tap()
        let uebung = app.meditationElement("workout.programInfo.exerciseName.0")
        XCTAssertTrue(uebung.waitForExistence(timeout: 15), "Programm-Blatt oeffnet nicht")
        XCTAssertEqual(currentLabel(uebung), try eins("exercise", inhalte).name, "Uebung im Programm-Blatt")
        bild("Programm mit eigener Uebung")
        starte()
        let karten = [kartenId(plan.bestellung, gewohnheit: false), kartenId(frage.bestellung, gewohnheit: true)]
        pruefeKarten(karten, "nach dem Abholen")
        pruefeText(karten[0], "challengeImpulseText", try XCTUnwrap(try impulse(try stufen(plan.eingabe)[0]).first))
        bild("Karten unter Heute")
        let erinnerung = try eins("reminder", inhalte)
        oeffneErinnerungen()
        try pruefeErinnerungszeile(erinnerung.bestellung, erinnerung.eingabe)
        bild("Erinnerung in der Liste")
    }

    /// `overview.counts`: je Art die Zahl der Eintraege nach Herkunft.
    private func zahlenJeArt() throws -> [String: [String: Int]] {
        let zahlen = try XCTUnwrap(try gelesen("overview")["counts"] as? [String: [String: Int]], "overview ohne counts")
        XCTAssertEqual(zahlen.count, 6, "overview zaehlt nicht jede Art: \(zahlen)")
        return zahlen
    }

    /// `overview` zaehlt genau diese Inhalte als von Claude, alles andere unveraendert, und nichts wartet mehr.
    private func pruefeUebersicht(_ inhalte: [Inhalt], _ vorher: [String: [String: Int]]) throws {
        var erwartet = vorher
        for i in inhalte where !Self.nichtGemeldet.contains(i.art) { erwartet[i.art]?["claude", default: 0] += 1 }
        XCTAssertEqual(try zahlenJeArt(), erwartet, "overview zaehlt nicht genau die gelieferten Inhalte als von Claude")
        XCTAssertEqual(try gelesen("overview")["waiting"] as? Int, 0, "overview: es wartet noch etwas")
    }

    /// `catalog` und `show` nennen jeden gemeldeten Inhalt mit vergebener Kennung, geliefertem Namen und geliefertem Text.
    private func pruefeBestand(_ inhalte: [Inhalt]) throws {
        for i in inhalte {
            let liste = try XCTUnwrap(try gelesen("catalog", ["kind": i.art, "origin": "claude"])["items"] as? [KetteJson])
            guard let text = i.text else {
                XCTAssertTrue(Self.nichtGemeldet.contains(i.art) && liste.isEmpty, "\(i.art): App meldet die Art jetzt: \(liste)")
                XCTAssertTrue(try werkzeug("show", ["id": i.bestellung.itemId]).isError, "\(i.art): show kennt den Inhalt jetzt")
                continue
            }
            XCTAssertEqual(liste.map { $0["id"] as? String }, [i.bestellung.itemId], "catalog \(i.art): Kennung")
            XCTAssertEqual(liste.map { $0["name"] as? String }, [i.name], "catalog \(i.art): Name")
            let gezeigt = try gelesen("show", ["id": i.bestellung.itemId]), eintrag = try XCTUnwrap(gezeigt["item"] as? KetteJson)
            XCTAssertEqual(gezeigt["kind"] as? String, i.art, "show: Art")
            XCTAssertEqual(eintrag["id"] as? String, i.bestellung.itemId, "show \(i.art): Kennung")
            XCTAssertEqual(eintrag["name"] as? String, i.name, "show \(i.art): Name")
            let wert = text.weg.reduce(eintrag as Any?) { ($0 as? KetteJson)?[$1] }
            XCTAssertEqual(wert as? String, text.wortlaut, "show \(i.art): \(text.weg.joined(separator: "."))")
            XCTAssertEqual((gezeigt["pending"] as? [KetteJson])?.count, 0, "show \(i.art): es wartet noch etwas")
        }
    }

    /// `forms` beschreibt jede Art und kennt jede Angabe, die in den gelieferten Paaren steht (`why` gehoert zur Lieferung).
    private func pruefeFormen(_ inhalte: [Inhalt]) throws {
        let formen = try XCTUnwrap(try gelesen("forms")["forms"] as? [String: KetteJson], "forms ohne forms")
        for i in inhalte {
            let form = try XCTUnwrap(formen[i.art], "forms beschreibt \(i.art) nicht")
            XCTAssertFalse((form["note"] as? String ?? "").isEmpty, "forms \(i.art) ohne Hinweis")
            let felder = Set((form["fields"] as? [KetteJson] ?? []).compactMap { $0["name"] as? String })
            let fehlt = Set(i.eingabe.keys).subtracting(felder).subtracting(["why"])
            XCTAssertEqual(fehlt, [], "forms \(i.art) kennt gelieferte Angaben nicht")
        }
        XCTAssertNotNil(formen["withdrawal"], "forms beschreibt das Zuruecknehmen nicht")
    }

    /// Zahl der am Dienst gespeicherten Wuensche des Kontos.
    private func wuensche() throws -> Int {
        let antwort = try http("GET", "test/konto", query: ["konto": konto])
        return try XCTUnwrap(antwort.json["wuensche"] as? Int, "GET /test/konto ohne wuensche: \(antwort.json)")
    }

    /// Ein Wunsch liegt danach am Dienst; ein leerer wird abgelehnt und nicht gespeichert.
    private func pruefeWunsch() throws {
        XCTAssertEqual(try wuensche(), 0, "Neues Konto hat schon einen Wunsch")
        let antwort = try gelesen("wish_report", ["text": "Probe 262: ein Wunsch, den kein Werkzeug erfuellt"])
        XCTAssertFalse((antwort["wishId"] as? String ?? "").isEmpty, "wish_report ohne wishId: \(antwort)")
        XCTAssertEqual(try wuensche(), 1, "Der Wunsch ist nicht am Dienst gespeichert")
        let leer = try werkzeug("wish_report", ["text": ""])
        XCTAssertTrue(leer.isError, "Leerer Wunsch wird angenommen: \(leer.text)")
        XCTAssertEqual(try wuensche(), 1, "Abgelehnter Wunsch ist gespeichert")
    }

    // MARK: - AC-23: Netzfehler in allen Bereichen

    /// Verhalten: Given in jedem Bereich ist etwas da und je eine Lieferung fuer Workout, Gewohnheit und Erinnerung wartet, When die App
    /// bei totem Dienst startet, Then bleibt Vorhandenes und alles wartet weiter; beim naechsten Versuch kommt alles an.
    func testAC23_ToterDienstVerliertInKeinemBereichEtwas() throws {
        let zazen = try KettenprobePaar("s4-zazen-25.json"), tabata = try KettenprobePaar("zusatz-s1-tabata-klassisch.json")
        let haken = try KettenprobePaar("zusatz-s6-bestand-ja-nein.json"), kraft = try KettenprobePaar("s1-kraft-zu-hause.json")
        let frage = try KettenprobePaar("s6-schlaf-check.json"), erinnerung = try KettenprobePaar("s10-zazen-25-erinnerung.json")
        let programme = try anmeldenUndKartenLesen() + [try tabata.name()]
        let vorhanden = try [zazen, tabata, haken].map { try liefere($0) }
        try holeAb()
        for b in vorhanden { try warteAufAngenommen(b.deliveryId) }
        func pruefeStand(_ programme: [String], _ karten: [String], _ wann: String) throws {
            pruefeZeile(try zazen.name())
            pruefeProgramme(programme, wann)
            pruefeKarten(karten, wann)
            XCTAssertTrue(sichtbar(zeile(try haken.name())), "Gewohnheit fehlt \(wann)")
        }
        try pruefeStand(programme, [], "vor dem Netzfehler")
        app.terminate()

        let kraftB = try liefere(kraft), frageB = try liefere(frage)
        let eingabeE = try eingabe(erinnerung, ziel: vorhanden[0]), erinnerungB = try bestelle(erinnerung.tool, eingabeE)
        let wartend = [kraftB, frageB, erinnerungB], abschrift = try abschriftZeit()
        let tot = try toteAdresse(), port = UInt16(try XCTUnwrap(tot.port))
        starte(adresse: tot)
        try pruefeStand(programme, [], "bei totem Dienst")
        bild("Toter Dienst: Vorhandenes ist da")
        oeffneErinnerungen()
        XCTAssertFalse(erinnerungsZeile(erinnerungB).waitForExistence(timeout: 2), "Erinnerung kam trotz totem Dienst an")
        XCTAssertTrue(istTot(port), "Port \(port) wurde waehrend des Tests belegt: Aussage ungueltig")
        XCTAssertEqual(try abschriftZeit(), abschrift, "App hat trotz toter Adresse den Dienst erreicht")
        for b in wartend { try pruefeWartet(b.deliveryId) }

        try holeAb()
        for b in wartend { try warteAufAngenommen(b.deliveryId) }
        let id = kartenId(frageB, gewohnheit: true)
        try pruefeStand(programme + [try kraft.name()], [id], "beim naechsten Versuch")
        pruefeText(id, "challengeQuestionText", try XCTUnwrap(frage.input["text"] as? String))
        bild("Naechster Versuch: alles angekommen")
        oeffneErinnerungen()
        try pruefeErinnerungszeile(erinnerungB, eingabeE)
        bild("Naechster Versuch: Erinnerung")
        XCTAssertEqual(try sitzungen(), 1, "Netzfehler darf keine neue Anmeldung noetig machen")
    }
}
