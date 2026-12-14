//
//  RueckwegGewohnheitenUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #267 (S13e, Epic #160), Durchgang D1, Lieferprobe zuerst: Claude liefert ueber das echte Werkzeug eine Gewohnheit mit
//  einem Inhalt, den es vorher nie gab (Karte mit Skala, Notiz und Rhythmus dreimal pro Woche; Stufen mit eigenem Tagesbeginn);
//  die App holt ab, Henning beantwortet sie an mehreren Tagen, und `history` am Dienst zeigt die Antworten.
//  Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-3, AC-5, AC-8, AC-9).
//  Aufruf: Scripts/kettenprobe.sh RueckwegGewohnheitenUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//
//  Je Tag ein App-Start mit fester Uhr (`uitest-now`), gleicher Speicher (`uitest-disk-store`), kein Reset dazwischen.
//  Die Tests aus D1 pruefen den Weg ueber den naechsten App-Start (letzter Start mit etwas spaeterer fester Uhr); die Tests
//  aus D2 (AC-4, AC-15) und D4 (AC-3, selbstfuellende Karte) pruefen den Weg ohne Neustart, auch nach sofortigem Verlassen der App. Alle Uhren steigen streng an (der Dienst verwirft ältere Abschriften).
//  Gesucht wird nur ueber Kennungen und Werte, nie ueber deutschen Text (CI laeuft englisch).
//  Kein `uitest-claude-apply`: jede Lieferung kommt ueber das Werkzeug des Dienstes.
//

import XCTest

// MARK: - Vergleich des Rueckblicks (reine Funktion)

/// Vergleicht eine Zeile von `history.trackers` mit der Erwartung und liefert die Abweichungen als Text; nil = gleich.
/// Woerterbuecher: nur Schluessel der Erwartung zaehlen; unter `days` muss jedes Element genau stimmen.
enum RueckwegVergleich {

    static func abweichung(_ rueckblick: KetteJson, id: String, erwartet: KetteJson) -> String? {
        guard let zeilen = rueckblick["trackers"] as? [KetteJson] else { return "history.trackers fehlt: \(Array(rueckblick.keys).sorted())" }
        guard let zeile = zeilen.first(where: { $0["id"] as? String == id }) else {
            return "history.trackers hat keine Zeile \(id), vorhanden: \(zeilen.compactMap { $0["id"] as? String })"
        }
        let unterschiede = vergleiche(zeile, erwartet, pfad: id, exakt: false)
        return unterschiede.isEmpty ? nil : unterschiede.joined(separator: "\n")
    }

    static func zeile(_ rueckblick: KetteJson, id: String) -> KetteJson? {
        (rueckblick["trackers"] as? [KetteJson])?.first { $0["id"] as? String == id }
    }

    // MARK: Stufenplaene (D3)

    /// Vergleicht eine Zeile von `history.challenges` mit der Erwartung (Schluessel der Erwartung zaehlen; Listen immer ganz,
    /// `completed` nur als echter Wahrheitswert, nie als Zahl) und liefert die Abweichungen als Text; nil = gleich.
    static func challengeAbweichung(_ rueckblick: KetteJson, id: String, erwartet: KetteJson) -> String? {
        guard let zeilen = rueckblick["challenges"] as? [KetteJson] else { return "history.challenges fehlt: \(Array(rueckblick.keys).sorted())" }
        guard let zeile = zeilen.first(where: { $0["id"] as? String == id }) else {
            return "history.challenges hat keine Zeile \(id), vorhanden: \(zeilen.compactMap { $0["id"] as? String })"
        }
        var aus = vergleiche(zeile, erwartet.filter { $0.key != "completed" }, pfad: id, exakt: false)
        if let soll = erwartet["completed"] as? Bool {
            let wert = zeile["completed"] as? NSNumber
            if wert == nil || CFGetTypeID(wert!) != CFBooleanGetTypeID() { aus.append("\(id).completed: kein Wahrheitswert: \(String(describing: zeile["completed"]))") }
            else if wert!.boolValue != soll { aus.append("\(id).completed: \(wert!.boolValue) statt \(soll)") }
        }
        return aus.isEmpty ? nil : aus.joined(separator: "\n")
    }

    private static func vergleiche(_ ist: Any?, _ soll: Any?, pfad: String, exakt: Bool) -> [String] {
        switch (ist, soll) {
        case let (a as KetteJson, b as KetteJson):
            var aus: [String] = []
            for schluessel in b.keys.sorted() {
                let p = "\(pfad).\(schluessel)"
                guard let wert = a[schluessel] else { aus.append("\(p): fehlt (erwartet \(b[schluessel]!))"); continue }
                aus += vergleiche(wert, b[schluessel], pfad: p, exakt: exakt || ["days", "notes", "goals", "goalsMissing", "counts"].contains(schluessel))
            }
            if exakt { for ueberzaehlig in Set(a.keys).subtracting(b.keys).sorted() { aus.append("\(pfad).\(ueberzaehlig): unerwartet \(a[ueberzaehlig]!)") } }
            return aus
        case let (a as [Any], b as [Any]):
            var aus = a.count == b.count ? [] : ["\(pfad): \(a.count) Eintraege statt \(b.count)"]
            for (i, paar) in zip(a, b).enumerated() { aus += vergleiche(paar.0, paar.1, pfad: "\(pfad)[\(i)]", exakt: exakt) }
            return aus
        case let (a as String, b as String): return a == b ? [] : ["\(pfad): '\(a)' statt '\(b)'"]
        case let (a as NSNumber, b as NSNumber): return a == b ? [] : ["\(pfad): \(a) statt \(b)"]
        default: return ["\(pfad): \(String(describing: ist)) statt \(String(describing: soll))"]
        }
    }
}

// MARK: - Kettenprobe

final class RueckwegGewohnheitenUITests: KettenprobeUITestCase {

    private var healthBenutzt = false

    override func tearDown() {
        if healthBenutzt { app.resetAuthorizationStatus(for: .health) }
        super.tearDown()
    }

    private let montag = "2026-12-07", dienstag = "2026-12-08", mittwoch = "2026-12-09"

    // MARK: Start mit fester Uhr

    /// Wie `starte`, mit fester App-Uhr; `leer` nur beim ersten Start je Test.
    private func starteMitUhr(_ uhr: String, leer: Bool = false, file: StaticString = #filePath, line: UInt = #line) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = ["enable-testing", "uitest-service", "uitest-disk-store", "uitest-now"] + (leer ? ["uitest-reset-store"] : [])
        app.launchEnvironment = ["UITEST_SERVICE_URL": dienst.absoluteString, "UITEST_SERVICE_ACCOUNT": konto,
                                 "UITEST_SERVICE_FORMATS": "1,2", "UITEST_NOW": uhr]
        app.launch()
        app.dismissHealthSheetIfAny()
        let reiter = app.tabBars.buttons.element(boundBy: 0)
        XCTAssertTrue(reiter.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht", file: file, line: line)
        reiter.tap()
    }

    /// Erster Start mit leerem Stand, Anmeldung am Dienst; laesst die App beendet zurueck (Muster `anmelden`, mit fester Uhr).
    private func meldeAn(_ uhr: String, file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(try sitzungen(), 0, "Neues Konto hat schon eine Sitzung", file: file, line: line)
        starteMitUhr(uhr, leer: true, file: file, line: line)
        oeffneClaudeSeite(file: file, line: line)
        let knopf = app.meditationElement("claudeSettings.signInStandIn")
        XCTAssertTrue(wartetAntippbar(knopf, timeout: 15), "Anmeldeknopf fehlt: App startet nicht abgemeldet", file: file, line: line)
        knopf.tap()
        XCTAssertTrue(wartetAntippbar(app.meditationElement("claudeSettings.signOut"), timeout: 30), "App ist nach dem Tipp nicht angemeldet",
                      file: file, line: line)
        XCTAssertEqual(try sitzungen(), 1, "Die Anmeldung kam nicht am Pruefdienst an", file: file, line: line)
        app.terminate()
    }

    /// App neu starten und warten, bis der Dienst eine neuere Abschrift hat; mit `lieferung` auch bis zur Annahme.
    private func startUndSende(_ uhr: String, lieferung: String? = nil, file: StaticString = #filePath, line: UInt = #line) throws {
        if app.state != .notRunning { app.terminate() }
        let vorher = try abschriftZeit()
        pause(1.1)  // `generatedAt` hat ganze Sekunden
        starteMitUhr(uhr, file: file, line: line)
        let ende = Date().addingTimeInterval(60)
        var jetzt = try abschriftZeit()
        while jetzt == nil || jetzt == vorher, Date() < ende {
            pause(0.5)
            jetzt = try abschriftZeit()
        }
        XCTAssertNotNil(jetzt, "Nach dem Start kam nie eine Abschrift am Dienst an", file: file, line: line)
        XCTAssertNotEqual(jetzt, vorher, "Nach dem Start kam keine neue Abschrift am Dienst an", file: file, line: line)
        if let lieferung { try warteAufAngenommen(lieferung, file: file, line: line) }
    }

    // MARK: Bedienung

    private func oeffneTracker() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        app.tabBars.buttons.element(boundBy: 2).tap()
        app.dismissHealthSheetIfAny()
    }

    /// Antwortet auf die Karte unter „Heute“: Zahl, optional Notiz, Abschliessen. Kennungen: challengeCard_card-<itemId>,
    /// checkinScale_<n>, challengeInlineNote, challengeCompleteButton, challengeDoneState.
    private func beantworte(_ itemId: String, wert: Int, notiz: String?, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let karte = app.meditationElement("challengeCard_card-\(itemId)")
        XCTAssertTrue(karte.waitForExistence(timeout: 30), "Karte \(itemId) fehlt unter Heute", file: file, line: line)
        func innen(_ id: String) -> XCUIElement { karte.descendants(matching: .any)[id].firstMatch }
        let zahl = innen("checkinScale_\(wert)")
        XCTAssertTrue(zahl.waitForExistence(timeout: 10), "checkinScale_\(wert) fehlt", file: file, line: line)
        zahl.tap()
        if let notiz {
            let feld = innen("challengeInlineNote")
            XCTAssertTrue(feld.waitForExistence(timeout: 10), "challengeInlineNote fehlt", file: file, line: line)
            feld.tap()
            feld.typeText(notiz)
        }
        let abschliessen = innen("challengeCompleteButton")
        XCTAssertTrue(abschliessen.waitForExistence(timeout: 10), "challengeCompleteButton fehlt", file: file, line: line)
        if !abschliessen.isHittable { app.swipeUp() }
        abschliessen.tap()
        // Bestaetigung nur abwarten (kein Befund): ob die Antwort ankommt, beweist allein der Rueckblick am Dienst.
        let erledigt = innen("challengeDoneState")
        // Eine Abfrage, die kein Attribut eines evtl. verschwundenen Elements liest (sonst "Failed to get matching snapshot").
        let nochGewaehlt = karte.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND selected == true", "checkinScale_\(wert)")).firstMatch
        _ = measure(timeout: 10) { erledigt.exists || !nochGewaehlt.exists }
    }

    /// Zeile der Gewohnheit in der Tracker-Liste (gefunden ueber den gelieferten Namen) und ihr Stufen-Knopf `generic_<icon>`.
    private func tippeStufe(zeile name: String, symbol: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let zeile = app.cells.containing(NSPredicate(format: "label == %@", name)).firstMatch
        var wischen = 0
        while !zeile.waitForExistence(timeout: wischen == 0 ? 20 : 2), wischen < 5 { app.swipeUp(); wischen += 1 }
        XCTAssertTrue(zeile.exists, "Zeile '\(name)' steht nicht in der Tracker-Liste", file: file, line: line)
        let knopf = zeile.descendants(matching: .any)["generic_\(symbol)"].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "generic_\(symbol) fehlt in der Zeile", file: file, line: line)
        // #229 Runde 8: dosiert frei hinlegen (#262) statt isHittable direkt nach swipeUp (ungueltiger Aktivierungspunkt).
        XCTAssertTrue(scrollTo(knopf), "generic_\(symbol) laesst sich nicht frei hinlegen", file: file, line: line)
        knopf.tap()
        app.dismissHealthSheetIfAny()
    }

    // MARK: Werkzeug

    private func liefereAnApp(_ werkzeugName: String, _ eingabe: KetteJson, file: StaticString = #filePath, line: UInt = #line)
        throws -> (deliveryId: String, itemId: String) {
        XCTAssertEqual(app.state, .notRunning, "App muss beim Werkzeugaufruf beendet sein", file: file, line: line)
        let daten = try gelesen(werkzeugName, eingabe, file: file, line: line)
        let lieferung = try XCTUnwrap(daten["deliveryId"] as? String, "\(werkzeugName): deliveryId fehlt: \(daten)", file: file, line: line)
        let kennung = try XCTUnwrap(daten["itemId"] as? String, "\(werkzeugName): itemId fehlt: \(daten)", file: file, line: line)
        try pruefeWartet(lieferung, file: file, line: line)
        return (lieferung, kennung)
    }

    private func rueckblick() throws -> KetteJson { try gelesen("history") }

    /// Vergleicht die Zeile mit der Erwartung; Abweichung scheitert mit dem Rueckblick im Text.
    private func pruefeZeile(_ id: String, _ erwartet: KetteJson, _ meldung: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let ist = try rueckblick()
        if let abweichung = RueckwegVergleich.abweichung(ist, id: id, erwartet: erwartet) {
            XCTFail("\(meldung):\n\(abweichung)\nhistory.trackers: \(String(describing: ist["trackers"]))", file: file, line: line)
        }
    }

    /// Der Vergleicher ist nicht blind (AC-9): gleiche Daten melden nichts, ein falscher Wert und eine fehlende Zeile melden etwas.
    private func pruefeVergleicher(file: StaticString = #filePath, line: UInt = #line) {
        let tage: [KetteJson] = [["date": montag, "fulfilled": true, "value": 4, "note": "a"]]
        let echt: KetteJson = ["trackers": [["id": "claude.x", "name": "X", "days": tage, "week": ["start": montag, "met": 1, "of": 3]] as KetteJson]]
        let erwartet: KetteJson = ["id": "claude.x", "name": "X", "days": tage, "week": ["met": 1, "of": 3]]
        XCTAssertNil(RueckwegVergleich.abweichung(echt, id: "claude.x", erwartet: erwartet), "Gleiches gilt als Abweichung", file: file, line: line)
        var falsch = erwartet
        falsch["days"] = [["date": montag, "fulfilled": true, "value": 3, "note": "a"] as KetteJson]
        XCTAssertNotNil(RueckwegVergleich.abweichung(echt, id: "claude.x", erwartet: falsch), "Falscher Wert bleibt unbemerkt", file: file, line: line)
        XCTAssertNotNil(RueckwegVergleich.abweichung(echt, id: "claude.y", erwartet: erwartet), "Fehlende Zeile bleibt unbemerkt", file: file, line: line)
        XCTAssertNotNil(RueckwegVergleich.abweichung(["trackers": []], id: "claude.x", erwartet: erwartet), "Leere Liste bleibt unbemerkt", file: file, line: line)
    }

    /// Eingabe der Karte: Skala 1 bis 5 mit Notiz, dreimal pro Woche, Regel „eingetragen“. Ein Inhalt, den es vorher nie gab.
    private func karte(name: String) -> KetteJson {
        ["name": name, "symbol": "🌆", "type": "good", "text": "Wie ruhig war dein Abend?",
         "answer": ["type": "scale", "note": true] as KetteJson, "fulfilled": ["rule": "entered"] as KetteJson,
         "rhythm": ["unit": "week", "times": 3] as KetteJson, "why": "Dreimal pro Woche den Abend einordnen."]
    }

    private func erwarteteZeile(_ id: String, name: String, tage: [KetteJson], woche: Bool = true) -> KetteJson {
        var zeile: KetteJson = ["id": id, "name": name, "text": "Wie ruhig war dein Abend?",
                                "answer": ["type": "scale", "note": true] as KetteJson, "rhythm": ["unit": "week", "times": 3] as KetteJson,
                                "days": tage]
        if woche { zeile["week"] = ["met": tage.count, "of": 3] as KetteJson }
        return zeile
    }

    private func tag(_ datum: String, _ wert: Int, _ notiz: String) -> KetteJson {
        ["date": datum, "fulfilled": true, "value": wert, "note": notiz]
    }

    // MARK: - AC-3, AC-8, AC-9: drei Tage einer Woche

    /// Verhalten (AC-3, AC-9): Claude liefert ueber `tracker_create` eine Karte (Skala, Notiz, dreimal pro Woche); sie wird an drei
    /// Tagen einer Woche beantwortet (je eigener Start mit fester Uhr, gleicher Speicher); danach zeigt `history` genau drei Tage
    /// mit Werten und Notiz sowie Woche 3 von 3. Gegenprobe: derselbe Vergleich gegen einen falschen Wert meldet eine Abweichung.
    func testKarteDreiTageEinerWocheZeigtSichImRueckblick() throws {
        pruefeVergleicher()
        let name = "Abend-Check Rueckweg"
        try meldeAn("\(montag)T06:00:00+01:00")
        let bestellung = try liefereAnApp("tracker_create", karte(name: name))
        try startUndSende("\(montag)T08:00:00+01:00", lieferung: bestellung.deliveryId)
        beantworte(bestellung.itemId, wert: 4, notiz: "Montag ruhig")
        starteMitUhr("\(dienstag)T08:00:00+01:00")
        beantworte(bestellung.itemId, wert: 2, notiz: "Dienstag laut")
        starteMitUhr("\(mittwoch)T08:00:00+01:00")
        beantworte(bestellung.itemId, wert: 5, notiz: "Mittwoch still")
        try startUndSende("\(mittwoch)T12:00:00+01:00")   // D1: gesendet wird erst beim naechsten Start

        let tage = [tag(montag, 4, "Montag ruhig"), tag(dienstag, 2, "Dienstag laut"), tag(mittwoch, 5, "Mittwoch still")]
        let erwartet = erwarteteZeile(bestellung.itemId, name: name, tage: tage)
        try pruefeZeile(bestellung.itemId, erwartet, "history zeigt nicht die drei beantworteten Tage mit Notiz und 3 von 3")
        let woche = try XCTUnwrap(RueckwegVergleich.zeile(try rueckblick(), id: bestellung.itemId)?["week"] as? KetteJson, "week fehlt")
        let beginn = woche["start"] as? String ?? ""
        XCTAssertTrue(beginn >= "2026-12-06" && beginn <= montag, "week.start ist der erste Tag der Woche auf dem iPhone: \(beginn)")

        // Gegenprobe (AC-9): derselbe Vergleich gegen einen absichtlich falschen Wert muss eine Abweichung melden.
        var falsch = erwartet
        falsch["days"] = [tag(montag, 4, "Montag ruhig"), tag(dienstag, 3, "Dienstag laut"), tag(mittwoch, 5, "Mittwoch still")]
        XCTAssertNotNil(RueckwegVergleich.abweichung(try rueckblick(), id: bestellung.itemId, erwartet: falsch),
                        "Gegenprobe: der falsche Wert wurde nicht bemerkt")
    }

    // MARK: - AC-5: Aendern und Zuruecknehmen

    /// Verhalten (AC-5): Eine beantwortete Karte behaelt nach `item_update` (anderer Name) alle Tage und zeigt den neuen Namen;
    /// nach `item_withdraw` fehlt sie im Rueckblick.
    func testAendernBehaeltTageZuruecknehmenEntferntSieAusDemRueckblick() throws {
        let alt = "Abend-Check Vorher", neu = "Abend-Check Nachher"
        try meldeAn("\(montag)T06:00:00+01:00")
        let bestellung = try liefereAnApp("tracker_create", karte(name: alt))
        try startUndSende("\(montag)T08:00:00+01:00", lieferung: bestellung.deliveryId)
        beantworte(bestellung.itemId, wert: 3, notiz: "Montag mittel")
        starteMitUhr("\(dienstag)T08:00:00+01:00")
        beantworte(bestellung.itemId, wert: 5, notiz: "Dienstag ruhig")
        try startUndSende("\(dienstag)T12:00:00+01:00")
        let tage = [tag(montag, 3, "Montag mittel"), tag(dienstag, 5, "Dienstag ruhig")]
        try pruefeZeile(bestellung.itemId, erwarteteZeile(bestellung.itemId, name: alt, tage: tage), "vor der Aenderung")
        app.terminate()

        var felder = karte(name: neu)
        felder.removeValue(forKey: "why")
        let geaendert = try gelesen("item_update", ["itemId": bestellung.itemId, "basedOnRevision": 1,
                                                    "why": "Der Name passt besser.", "fields": felder])
        let zweite = try XCTUnwrap(geaendert["deliveryId"] as? String, "item_update ohne deliveryId: \(geaendert)")
        try pruefeWartet(zweite)
        try startUndSende("\(dienstag)T14:00:00+01:00", lieferung: zweite)
        try pruefeZeile(bestellung.itemId, erwarteteZeile(bestellung.itemId, name: neu, tage: tage),
                        "nach der Aenderung muessen alle Tage bleiben und der neue Name dabeistehen")
        app.terminate()

        let zurueck = try gelesen("item_withdraw", ["itemId": bestellung.itemId, "why": "Wird nicht mehr gebraucht."])
        let dritte = try XCTUnwrap(zurueck["deliveryId"] as? String, "item_withdraw ohne deliveryId: \(zurueck)")
        try pruefeWartet(dritte)
        try startUndSende("\(dienstag)T16:00:00+01:00", lieferung: dritte)
        let ist = try rueckblick()
        XCTAssertNotNil(ist["trackers"] as? [KetteJson], "history.trackers fehlt")
        XCTAssertNil(RueckwegVergleich.zeile(ist, id: bestellung.itemId), "Zurueckgenommene Karte steht noch im Rueckblick: \(String(describing: ist["trackers"]))")
    }

    // MARK: - AC-8: eigener Tagesbeginn

    /// Verhalten (AC-8): Ein Eintrag mit fester Uhr vor dem Tagesbeginn der Gewohnheit (Stunde 4) gehoert zum Vortag: der
    /// Rueckblick zeigt den 7.12., nicht den 8.12., an dem er eingetragen wurde.
    func testEintragVorDemTagesbeginnGehoertZumVortag() throws {
        let name = "Nachtruhe Rueckweg"
        try meldeAn("\(dienstag)T01:00:00+01:00")
        let bestellung = try liefereAnApp("tracker_create", [
            "name": name, "symbol": "🌙", "type": "good", "mode": "levels", "dayStartHour": 4,
            "levels": [["name": "Ruhig", "icon": "✅", "effect": "success"], ["name": "Unruhig", "icon": "⚠️", "effect": "needsGrace"],
                       ["name": "Schwer", "icon": "🔥", "effect": "breaksStreak"]] as [KetteJson],
            "why": "Nachts festhalten, wie das Einschlafen war."])
        try startUndSende("\(dienstag)T02:00:00+01:00", lieferung: bestellung.deliveryId)
        tippeStufe(zeile: name, symbol: "✅")
        try startUndSende("\(dienstag)T03:00:00+01:00")   // noch vor dem Tagesbeginn um 4 Uhr

        let erwartet: KetteJson = ["id": bestellung.itemId, "name": name, "mode": "levels",
                                   "days": [["date": montag, "fulfilled": true, "level": "Ruhig"] as KetteJson]]
        try pruefeZeile(bestellung.itemId, erwartet, "Eintrag um 02:00 Uhr (Tagesbeginn 4 Uhr) gehoert zum 7.12., nicht zum 8.12.")
        var falsch = erwartet
        falsch["days"] = [["date": dienstag, "fulfilled": true, "level": "Ruhig"] as KetteJson]
        XCTAssertNotNil(RueckwegVergleich.abweichung(try rueckblick(), id: bestellung.itemId, erwartet: falsch),
                        "Gegenprobe: der falsche Tag wurde nicht bemerkt")
    }


    // MARK: - D2, AC-4, AC-15: Ausloeser ohne Neustart

    /// Fragt `history` bis zu 30 Sekunden ab, bis die Zeile der Erwartung entspricht; die App wird dabei nicht angefasst.
    private func warteAufZeile(_ id: String, _ erwartet: KetteJson, _ meldung: String, frist: TimeInterval = 30,
                               file: StaticString = #filePath, line: UInt = #line) throws {
        let ende = Date().addingTimeInterval(frist)
        var ist = try rueckblick()
        while RueckwegVergleich.abweichung(ist, id: id, erwartet: erwartet) != nil, Date() < ende {
            pause(0.5)
            ist = try rueckblick()
        }
        if let abweichung = RueckwegVergleich.abweichung(ist, id: id, erwartet: erwartet) {
            XCTFail("\(meldung) (Frist \(Int(frist)) s):\n\(abweichung)\nhistory.trackers: \(String(describing: ist["trackers"]))", file: file, line: line)
        }
    }

    /// Vor dem Tipp darf der Rueckblick keinen Tag zeigen, sonst bewiese die Frist nichts.
    private func pruefeNochLeer(_ id: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let zeile = try XCTUnwrap(RueckwegVergleich.zeile(try rueckblick(), id: id), "\(id) fehlt im Rueckblick", file: file, line: line)
        XCTAssertEqual((zeile["days"] as? [KetteJson])?.count, 0, "Vor der Antwort steht schon ein Tag da: \(zeile)", file: file, line: line)
    }

    /// Plus-Knopf der Zaehler-Zeile (Symbolkennung `plus.circle.fill`).
    private func tippePlus(zeile name: String, mal anzahl: Int, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let zeile = app.cells.containing(NSPredicate(format: "label == %@", name)).firstMatch
        var wischen = 0
        while !zeile.waitForExistence(timeout: wischen == 0 ? 20 : 2), wischen < 5 { app.swipeUp(); wischen += 1 }
        let knopf = zeile.buttons["plus.circle.fill"].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "Plus-Knopf fehlt in der Zeile '\(name)'", file: file, line: line)
        // #229 Runde 8: dosiert frei hinlegen (#262) statt isHittable direkt nach swipeUp (ungueltiger Aktivierungspunkt).
        XCTAssertTrue(scrollTo(knopf), "Plus-Knopf in der Zeile '\(name)' laesst sich nicht frei hinlegen", file: file, line: line)
        for _ in 0..<anzahl { knopf.tap() }
    }

    private func zaehler(_ name: String) -> KetteJson {
        ["name": name, "symbol": "🥕", "type": "good", "mode": "counter", "dailyGoal": 2, "why": "Zwei Portionen am Tag zaehlen."]
    }

    /// Verhalten (AC-4, AC-9): Die App bleibt offen; eine beantwortete Karte steht binnen 30 Sekunden im Rueckblick.
    /// Gegenprobe: derselbe Vergleich gegen einen falschen Wert meldet eine Abweichung.
    func testKarteStehtOhneNeustartImRueckblick() throws {
        let name = "Abend-Check Sofort"
        try meldeAn("\(dienstag)T06:00:00+01:00")
        let bestellung = try liefereAnApp("tracker_create", karte(name: name))
        try startUndSende("\(dienstag)T08:00:00+01:00", lieferung: bestellung.deliveryId)
        oeffneTracker()
        try pruefeNochLeer(bestellung.itemId)
        beantworte(bestellung.itemId, wert: 4, notiz: "Sofort da")
        let erwartet = erwarteteZeile(bestellung.itemId, name: name, tage: [tag(dienstag, 4, "Sofort da")])
        try warteAufZeile(bestellung.itemId, erwartet, "Antwort steht nicht ohne Neustart am Dienst")
        XCTAssertEqual(app.state, .runningForeground, "Die App muss dabei offen geblieben sein")
        var falsch = erwartet
        falsch["days"] = [tag(dienstag, 3, "Sofort da")]
        XCTAssertNotNil(RueckwegVergleich.abweichung(try rueckblick(), id: bestellung.itemId, erwartet: falsch),
                        "Gegenprobe: der falsche Wert wurde nicht bemerkt")
    }

    /// Verhalten (AC-4): Zaehler und Stufe gehen nicht ueber die Karte; auch sie stehen beide binnen 30 Sekunden am Dienst.
    func testZaehlerUndStufeStehenOhneNeustartImRueckblick() throws {
        let gemuese = "Gemuese Sofort", schlaf = "Schlaf Sofort"
        try meldeAn("\(dienstag)T06:00:00+01:00")
        let erste = try liefereAnApp("tracker_create", zaehler(gemuese))
        let zweite = try liefereAnApp("tracker_create", [
            "name": schlaf, "symbol": "🌙", "type": "good", "mode": "levels",
            "levels": [["name": "Tief", "icon": "✅", "effect": "success"], ["name": "Leicht", "icon": "⚠️", "effect": "needsGrace"],
                       ["name": "Wach", "icon": "🔥", "effect": "breaksStreak"]] as [KetteJson],
            "why": "Morgens festhalten, wie die Nacht war."])
        try startUndSende("\(dienstag)T08:00:00+01:00", lieferung: erste.deliveryId)
        try warteAufAngenommen(zweite.deliveryId)
        oeffneTracker()
        try pruefeNochLeer(erste.itemId)
        try pruefeNochLeer(zweite.itemId)

        tippePlus(zeile: gemuese, mal: 2)
        let zaehlerZeile: KetteJson = ["id": erste.itemId, "name": gemuese, "mode": "counter",
                                       "days": [["date": dienstag, "fulfilled": true, "value": 2] as KetteJson]]
        try warteAufZeile(erste.itemId, zaehlerZeile, "Zaehler steht nicht ohne Neustart am Dienst")

        tippeStufe(zeile: schlaf, symbol: "✅")
        let stufenZeile: KetteJson = ["id": zweite.itemId, "name": schlaf, "mode": "levels",
                                      "days": [["date": dienstag, "fulfilled": true, "level": "Tief"] as KetteJson]]
        try warteAufZeile(zweite.itemId, stufenZeile, "Stufe steht nicht ohne Neustart am Dienst")
        XCTAssertEqual(app.state, .runningForeground, "Die App muss dabei offen geblieben sein")
        var falsch = zaehlerZeile
        falsch["days"] = [["date": dienstag, "fulfilled": true, "value": 1] as KetteJson]
        XCTAssertNotNil(RueckwegVergleich.abweichung(try rueckblick(), id: erste.itemId, erwartet: falsch),
                        "Gegenprobe: die falsche Zahl wurde nicht bemerkt")
    }

    /// Genau eine Sitzung mit dieser Kennung und diesem Abschluss im Rueckblick? Liefert die Abweichung als Text; nil = stimmt.
    private func sitzungsAbweichung(_ rueckblick: KetteJson, programId: String, completed: Bool) -> String? {
        let alle = rueckblick["sessions"] as? [KetteJson] ?? []
        let passende = alle.filter { $0["programId"] as? String == programId }
        guard passende.count == 1, let sitzung = passende.first else { return "\(passende.count) Sitzungen zu \(programId) statt 1: \(alle)" }
        let ist = sitzung["completed"] as? Bool
        return ist == completed ? nil : "completed: \(String(describing: ist)) statt \(completed)"
    }

    /// Verhalten (AC-4, AC-9): Eine beendete Sitzung steht binnen 30 Sekunden im Rueckblick, ohne Neustart. Echte Uhr, weil die
    /// Sitzung ihren Beginn mit der echten Uhr speichert. Gegenprobe: derselbe Vergleich gegen den falschen Abschluss meldet eine Abweichung.
    func testSitzungStehtOhneNeustartImRueckblick() throws {
        let name = "Stille Sofort"
        try anmelden()
        let bestellung = try liefereAnApp("breath_create", [
            "name": name, "symbol": "🔔", "description": "Stille fuer den Rueckweg.", "endGong": false,
            "sections": [["type": "silence", "title": "Sitzen", "seconds": 120] as KetteJson],
            "why": "Kurz sitzen und sofort zurueckmelden."])
        try holeAb(bestellung.deliveryId)
        let einheiten = { (try self.rueckblick()["sessions"] as? [KetteJson] ?? []).filter { $0["programId"] as? String == bestellung.itemId } }
        XCTAssertEqual(try einheiten().count, 0, "Vor der Sitzung darf der Rueckblick leer sein")
        try start(name)
        pause(6)   // das Tagebuch nimmt erst Sitzungen ueber 3 Sekunden auf
        endSession()
        let ende = Date().addingTimeInterval(30)
        while try einheiten().isEmpty, Date() < ende { pause(0.5) }
        let ist = try rueckblick()
        if let abweichung = sitzungsAbweichung(ist, programId: bestellung.itemId, completed: false) {   // vorzeitig beendet
            XCTFail("Die Sitzung steht nicht wie erwartet ohne Neustart am Dienst: \(abweichung)")
        }
        XCTAssertEqual(app.state, .runningForeground, "Die App muss dabei offen geblieben sein")
        XCTAssertNotNil(sitzungsAbweichung(ist, programId: bestellung.itemId, completed: true),
                        "Gegenprobe: der falsche Abschluss wurde nicht bemerkt")
    }

    /// Drueckt sofort Home und wartet, bis der Wechsel fertig ist; kurz danach meldet `app.state` noch den Vordergrund.
    private func verlasseApp(file: StaticString = #filePath, line: UInt = #line) {
        XCUIDevice.shared.press(.home)
        let ende = Date().addingTimeInterval(10)
        while app.state == .runningForeground, Date() < ende { pause(0.1) }
        if app.state == .runningForeground { XCTFail("Die App ist 10 s nach dem Home-Druck noch im Vordergrund", file: file, line: line) }
    }

    /// Verhalten (AC-15, AC-9): Antworten und die App sofort verlassen; ohne erneutes Oeffnen stehen Karte und Zaehler am Dienst.
    /// Gegenprobe: derselbe Vergleich gegen je einen falschen Wert meldet eine Abweichung.
    func testAntwortUndSofortVerlassenKommtAn() throws {
        let frage = "Abend-Check Verlassen", gemuese = "Gemuese Verlassen"
        try meldeAn("\(dienstag)T06:00:00+01:00")
        let karteneintrag = try liefereAnApp("tracker_create", karte(name: frage))
        let zaehlereintrag = try liefereAnApp("tracker_create", zaehler(gemuese))
        try startUndSende("\(dienstag)T08:00:00+01:00", lieferung: karteneintrag.deliveryId)
        try warteAufAngenommen(zaehlereintrag.deliveryId)
        oeffneTracker()
        try pruefeNochLeer(karteneintrag.itemId)
        try pruefeNochLeer(zaehlereintrag.itemId)

        tippePlus(zeile: gemuese, mal: 1)
        verlasseApp()
        let zaehlerZeile: KetteJson = ["id": zaehlereintrag.itemId, "name": gemuese, "mode": "counter",
                                       "days": [["date": dienstag, "fulfilled": false, "value": 1] as KetteJson]]
        try warteAufZeile(zaehlereintrag.itemId, zaehlerZeile, "Zaehler kam nach dem Verlassen nicht an")
        XCTAssertNotEqual(app.state, .runningForeground, "Die App darf nicht wieder offen sein")

        app.activate()
        beantworte(karteneintrag.itemId, wert: 5, notiz: nil)
        verlasseApp()
        let kartenZeile = erwarteteZeile(karteneintrag.itemId, name: frage, tage: [["date": dienstag, "fulfilled": true, "value": 5]])
        try warteAufZeile(karteneintrag.itemId, kartenZeile, "Karte kam nach dem Verlassen nicht an")
        XCTAssertNotEqual(app.state, .runningForeground, "Die App darf nicht wieder offen sein")

        let ist = try rueckblick()
        var falscheKarte = kartenZeile
        falscheKarte["days"] = [["date": dienstag, "fulfilled": true, "value": 4] as KetteJson]
        XCTAssertNotNil(RueckwegVergleich.abweichung(ist, id: karteneintrag.itemId, erwartet: falscheKarte),
                        "Gegenprobe: der falsche Kartenwert wurde nicht bemerkt")
        var falscherZaehler = zaehlerZeile
        falscherZaehler["days"] = [["date": dienstag, "fulfilled": false, "value": 2] as KetteJson]
        XCTAssertNotNil(RueckwegVergleich.abweichung(ist, id: zaehlereintrag.itemId, erwartet: falscherZaehler),
                        "Gegenprobe: der falsche Zaehlerwert wurde nicht bemerkt")
    }

    // MARK: - D3, AC-3, AC-9, AC-16, AC-19: Stufenplan bis zum letzten Tag

    private static let berlin: Calendar = {
        var kalender = Calendar(identifier: .gregorian)
        kalender.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return kalender
    }()

    private func berlinFormat(_ muster: String) -> DateFormatter {
        let f = DateFormatter()
        f.calendar = Self.berlin; f.timeZone = Self.berlin.timeZone; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = muster
        return f
    }

    /// Kalendertag `plus` Tage nach dem Starttag des Plans (JJJJ-MM-TT).
    private func planTag(_ start: Date, _ plus: Int) -> String {
        berlinFormat("yyyy-MM-dd").string(from: Self.berlin.date(byAdding: .day, value: plus, to: start)!)
    }

    /// Feste App-Uhr am `plus`-ten Tag des Plans zur vollen Stunde (ISO 8601 mit Zone, Sommerzeit stimmt).
    private func planUhr(_ start: Date, _ plus: Int, stunde: Int) -> String {
        let tag = Self.berlin.date(byAdding: .day, value: plus, to: start)!
        return berlinFormat("yyyy-MM-dd'T'HH:mm:ssXXX").string(from: Self.berlin.date(bySettingHour: stunde, minute: 0, second: 0, of: tag)!)
    }

    private let impulsText = "Spuer heute beim Spaziergang den Wind im Gesicht."
    private let frageEins = "Welches Geraeusch hat dich heute beruhigt?"
    private let frageLetzte = "Was nimmst du aus diesen fuenf Tagen mit?"

    /// Eingabe von `challenge_create`: Tag 1 Impuls, Tag 2 Frage, Tag 3 und 4 Ziel auf die Gewohnheit `zielId`, Tag 5 Frage.
    private func planEingabe(titel: String, start: String, zielId: String) -> KetteJson {
        let stufe1: KetteJson = ["days": 2, "content": ["type": "impulses", "impulses": [
            ["text": impulsText, "moment": "day"] as KetteJson,
            ["text": frageEins, "moment": "evening", "kind": "question"] as KetteJson] as [KetteJson]] as KetteJson]
        let stufe2: KetteJson = ["days": 2, "content": ["type": "goal", "goal": ["type": "tracker", "trackerId": zielId] as KetteJson] as KetteJson]
        let stufe3: KetteJson = ["days": 1, "content": ["type": "impulses", "impulses": [
            ["text": frageLetzte, "moment": "evening", "kind": "question"] as KetteJson] as [KetteJson]] as KetteJson]
        return ["title": titel, "symbol": "🌿", "description": "Fuenf Tage Wind, Gehoer und Dehnrunden.", "startDate": start,
                "stages": [stufe1, stufe2, stufe3] as [KetteJson], "why": "Fuenf Tage zum Ankommen."]
    }

    /// Die erwartete Zeile von `history.challenges`; `ziel` = Summe der Ziel-Stufe (nil = Stufe noch nicht begonnen: leere Liste).
    private func planZeile(_ id: String, titel: String, start: Date, notizen: [KetteJson], erledigt: Int,
                           ziel: (met: Int, of: Int)?, abgeschlossen: Bool) -> KetteJson {
        let summen: [KetteJson] = ziel.map { [["stage": 1, "met": $0.met, "of": $0.of] as KetteJson] } ?? []
        return ["id": id, "title": titel, "startDate": planTag(start, 0), "totalDays": 5, "extendedBy": 0,
                "counts": ["done": erledigt, "made_up": 0, "skipped": 0, "open": 0] as KetteJson,
                "notes": notizen, "goals": summen, "completed": abgeschlossen]
    }

    /// Der Vergleicher ist nicht blind (AC-9): gleiche Daten melden nichts; falscher Wert, falsche Summe, Zahl statt Wahrheitswert,
    /// fehlende Zeile und fehlende Summen melden etwas.
    private func pruefeChallengeVergleicher(file: StaticString = #filePath, line: UInt = #line) {
        let echt: KetteJson = ["challenges": [[
            "id": "claude.x", "title": "X", "counts": ["done": 3, "made_up": 0, "skipped": 0, "open": 0] as KetteJson,
            "notes": [["date": montag, "question": "F", "note": "n"] as KetteJson], "goals": [["stage": 1, "met": 1, "of": 2] as KetteJson],
            "completed": true] as KetteJson]]
        let soll: KetteJson = ["id": "claude.x", "counts": ["done": 3, "made_up": 0, "skipped": 0, "open": 0] as KetteJson, "goals": [["stage": 1, "met": 1, "of": 2] as KetteJson],
                               "notes": [["date": montag, "question": "F", "note": "n"] as KetteJson], "completed": true]
        XCTAssertNil(RueckwegVergleich.challengeAbweichung(echt, id: "claude.x", erwartet: soll), "Gleiches gilt als Abweichung", file: file, line: line)
        var falsch = soll
        falsch["goals"] = [["stage": 1, "met": 2, "of": 2] as KetteJson]
        XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(echt, id: "claude.x", erwartet: falsch), "Falsche Summe bleibt unbemerkt", file: file, line: line)
        falsch = soll
        falsch["notes"] = [["date": montag, "impulse": "F", "note": "n"] as KetteJson]
        XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(echt, id: "claude.x", erwartet: falsch), "Impuls statt Frage bleibt unbemerkt", file: file, line: line)
        falsch = soll
        falsch["completed"] = false
        XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(echt, id: "claude.x", erwartet: falsch), "Falsches completed bleibt unbemerkt", file: file, line: line)
        var alsZahl = echt
        alsZahl["challenges"] = [["id": "claude.x", "completed": 1] as KetteJson]
        XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(alsZahl, id: "claude.x", erwartet: ["completed": true]),
                        "Zahl 1 gilt als wahr", file: file, line: line)
        XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(echt, id: "claude.y", erwartet: soll), "Fehlende Zeile bleibt unbemerkt", file: file, line: line)
        XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(["challenges": []], id: "claude.x", erwartet: soll), "Leere Liste bleibt unbemerkt", file: file, line: line)
    }

    /// Schliesst den Impuls des Tages ab (Blatt mit Notiz): Karte `challengeCard_<id>`, `challengeCompleteButton`, `challengeSheetNote`,
    /// `challengeSheetConfirm`.
    private func schliesseImpulsAb(_ itemId: String, notiz: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let karte = app.meditationElement("challengeCard_\(itemId)")
        XCTAssertTrue(karte.waitForExistence(timeout: 30), "Karte \(itemId) fehlt unter Heute", file: file, line: line)
        let knopf = karte.descendants(matching: .any)["challengeCompleteButton"].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "challengeCompleteButton fehlt", file: file, line: line)
        if !knopf.isHittable { app.swipeUp() }
        knopf.tap()
        let feld = app.meditationElement("challengeSheetNote")
        XCTAssertTrue(feld.waitForExistence(timeout: 10), "challengeSheetNote fehlt: das Blatt oeffnet nicht", file: file, line: line)
        feld.tap()
        feld.typeText(notiz)
        let bestaetigen = app.meditationElement("challengeSheetConfirm")
        XCTAssertTrue(bestaetigen.waitForExistence(timeout: 10), "challengeSheetConfirm fehlt", file: file, line: line)
        bestaetigen.tap()
        let erledigt = karte.descendants(matching: .any)["challengeDoneState"].firstMatch
        _ = measure(timeout: 10) { erledigt.exists }
    }

    /// Beantwortet die Frage des Tages in der Karte (Feld `challengeInlineNote`, `challengeCompleteButton`).
    private func beantworteFrage(_ itemId: String, notiz: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let karte = app.meditationElement("challengeCard_\(itemId)")
        XCTAssertTrue(karte.waitForExistence(timeout: 30), "Karte \(itemId) fehlt unter Heute", file: file, line: line)
        let feld = karte.descendants(matching: .any)["challengeInlineNote"].firstMatch
        XCTAssertTrue(feld.waitForExistence(timeout: 10), "challengeInlineNote fehlt: heute steht keine Frage an", file: file, line: line)
        feld.tap()
        feld.typeText(notiz)
        let knopf = karte.descendants(matching: .any)["challengeCompleteButton"].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "challengeCompleteButton fehlt", file: file, line: line)
        if !knopf.isHittable { app.swipeUp() }
        knopf.tap()
        let erledigt = karte.descendants(matching: .any)["challengeDoneState"].firstMatch
        _ = measure(timeout: 10) { erledigt.exists }
    }

    /// Verhalten (AC-3, AC-9, AC-16, AC-19): Claude liefert ueber `tracker_create` eine Zaehler-Gewohnheit und ueber `challenge_create`
    /// einen Stufenplan, den es so nie gab (Tag 1 Impuls, Tag 2 Frage, Tag 3 und 4 Ziel auf diese Gewohnheit, Tag 5 Frage). Je Tag ein
    /// App-Start mit fester Uhr, gleicher Speicher. Bis zum letzten Tag bedient (das Ziel an Tag 3 erreicht, an Tag 4 nicht) zeigt `history`
    /// genau diese Zeile: Zaehler, Notizen mit Impuls bzw. Frage, Summe der Ziel-Stufe 1 von 2 und `completed` wahr; Zwischenstaende davor
    /// zeigen `completed` falsch und noch keine bzw. die halbe Summe, und kein Vermerk `shortened` (nichts wurde gekuerzt).
    /// Gegenprobe: derselbe Vergleich gegen falsche Werte meldet je eine Abweichung. Die Zwischenstaende werden gesammelt, damit
    /// der Lauf bis zum Ende bedient wird.
    func testStufenplanBisZumLetztenTagZeigtTageNotizenSummenUndAbschluss() throws {
        pruefeChallengeVergleicher()
        let start = Self.berlin.startOfDay(for: Date())
        let zielName = "Dehnrunden Plan", titel = "Fuenf Tage Wind"
        let notizen = ["Wind aus Westen", "Das Zirpen im Hof", "Alles in Ruhe"]
        var befunde: [String] = []
        func zwischenstand(_ id: String, _ erwartet: KetteJson, _ wann: String) throws {
            if let a = RueckwegVergleich.challengeAbweichung(try rueckblick(), id: id, erwartet: erwartet) { befunde.append("\(wann):\n\(a)") }
        }

        try meldeAn(planUhr(start, 0, stunde: 6))
        let ziel = try liefereAnApp("tracker_create", zaehler(zielName))
        let plan = try liefereAnApp("challenge_create", planEingabe(titel: titel, start: planTag(start, 0), zielId: ziel.itemId))
        try startUndSende(planUhr(start, 0, stunde: 8), lieferung: plan.deliveryId)
        try warteAufAngenommen(ziel.deliveryId)
        schliesseImpulsAb(plan.itemId, notiz: notizen[0])                        // Tag 1: Impuls

        starteMitUhr(planUhr(start, 1, stunde: 8))
        beantworteFrage(plan.itemId, notiz: notizen[1])                          // Tag 2: Frage
        try startUndSende(planUhr(start, 1, stunde: 12))
        let anfang = [["date": planTag(start, 0), "impulse": impulsText, "note": notizen[0]] as KetteJson,
                      ["date": planTag(start, 1), "question": frageEins, "note": notizen[1]] as KetteJson]
        try zwischenstand(plan.itemId, planZeile(plan.itemId, titel: titel, start: start, notizen: anfang, erledigt: 2, ziel: nil,
                                                 abgeschlossen: false), "nach Tag 2: Ziel-Stufe noch nicht begonnen")

        starteMitUhr(planUhr(start, 2, stunde: 8))
        tippePlus(zeile: zielName, mal: 2)                                      // Tag 3: Ziel erreicht
        starteMitUhr(planUhr(start, 3, stunde: 8))
        tippePlus(zeile: zielName, mal: 1)                                      // Tag 4: Ziel nicht erreicht
        try startUndSende(planUhr(start, 3, stunde: 12))
        try zwischenstand(plan.itemId, planZeile(plan.itemId, titel: titel, start: start, notizen: anfang, erledigt: 2, ziel: (1, 2),
                                                 abgeschlossen: false), "nach Tag 4: Ziel 1 von 2, Plan noch nicht abgeschlossen")

        starteMitUhr(planUhr(start, 4, stunde: 8))
        beantworteFrage(plan.itemId, notiz: notizen[2])                          // Tag 5: Frage, letzter Tag
        try startUndSende(planUhr(start, 4, stunde: 12))

        let alle = anfang + [["date": planTag(start, 4), "question": frageLetzte, "note": notizen[2]] as KetteJson]
        let erwartet = planZeile(plan.itemId, titel: titel, start: start, notizen: alle, erledigt: 3, ziel: (1, 2), abgeschlossen: true)
        let ist = try rueckblick()
        var probleme = befunde
        if let a = RueckwegVergleich.challengeAbweichung(ist, id: plan.itemId, erwartet: erwartet) { probleme.append("nach dem letzten Tag:\n\(a)") }
        if ist["shortened"] != nil { probleme.append("history.shortened steht da, obwohl nichts gekuerzt wurde: \(String(describing: ist["shortened"]))") }
        if !probleme.isEmpty {
            XCTFail("history zeigt den Stufenplan nicht wie erwartet:\n\(probleme.joined(separator: "\n---\n"))\nhistory.challenges: \(String(describing: ist["challenges"]))")
        }

        // Gegenprobe (AC-9): derselbe Vergleich gegen absichtlich falsche Werte muss je eine Abweichung melden.
        var falscheSumme = erwartet; falscheSumme["goals"] = [["stage": 1, "met": 2, "of": 2] as KetteJson]
        var falscheNotiz = erwartet; falscheNotiz["notes"] = [alle[0], alle[1], ["date": planTag(start, 4), "question": frageLetzte, "note": "falsch"] as KetteJson]
        var ohneAbschluss = erwartet; ohneAbschluss["completed"] = false
        var alsImpuls = erwartet; alsImpuls["notes"] = [alle[0], alle[1], ["date": planTag(start, 4), "impulse": frageLetzte, "note": notizen[2]] as KetteJson]
        for (name, falsch) in [("Summe", falscheSumme), ("Notiz", falscheNotiz), ("completed", ohneAbschluss), ("Frage als Impuls", alsImpuls)] {
            XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(ist, id: plan.itemId, erwartet: falsch), "Gegenprobe: falscher Wert (\(name)) wurde nicht bemerkt")
        }
    }

    // MARK: - D4, AC-3, AC-9: selbstfuellende Karte, echte Einheit, ohne Neustart

    /// Erlaubt Health frisch und loescht die eigenen Einheiten der laufenden Woche, damit keine Einheit eines frueheren Laufs die Karte fuellt.
    /// Zwei Starts, weil der Simulator zwei Blaetter nicht zugleich zeigt; beide ohne Dienst. Danach startet die App nie mehr mit `uitest-seed-session`.
    private func erlaubeHealthUndLeereDieWoche(file: StaticString = #filePath, line: UInt = #line) {
        healthBenutzt = true
        app.resetAuthorizationStatus(for: .health)
        for leeren in [false, true] {
            app.launchArguments = ["enable-testing"] + (leeren ? ["uitest-seed-session"] : [])
            app.launchEnvironment = leeren ? ["UITEST_SEED_KIND": "meditation", "UITEST_SEED_MINUTES": "", "UITEST_SEED_RESET": "1"] : [:]
            app.launch()
            XCTAssertTrue(app.allowAllHealthSheets(timeout: 30, quiet: 3), "Health-Blatt nicht erlaubt (Woche leeren: \(leeren))", file: file, line: line)
            app.terminate()
        }
    }

    /// Verhalten (AC-3, AC-9): Claude liefert ueber das Werkzeug eine Karte, die sich nach einer Minute Meditation selbst fuellt (dreimal pro
    /// Woche), und eine Stille von 120 Sekunden. Nach einem Neustart zeigt eine juengere Abschrift die Karte leer (0 von 3). Eine echte Einheit von
    /// rund 70 Sekunden wird beendet; die App bleibt offen, und binnen 30 Sekunden stehen der heutige Tag und 1 von 3 im Rueckblick.
    /// Echte Uhr, weil Einheiten mit der echten Uhr nach Health gehen. `logMeditationAsYogaWorkout` ist aus: der erste Start leert die Einstellungen.
    func testSelbstfuellendeKarteStehtOhneNeustartImRueckblick() throws {
        pruefeVergleicher()
        let karte = "Minute Stille Rueckweg", stille = "Stille Selbstfuellend"
        erlaubeHealthUndLeereDieWoche()
        try anmelden()
        let ziel: KetteJson = ["type": "auto", "goal": ["type": "meditation", "minutes": 1] as KetteJson]
        let rhythmus: KetteJson = ["unit": "week", "times": 3]
        let gewohnheit = try liefereAnApp("tracker_create", ["name": karte, "symbol": "🪷", "type": "good", "answer": ziel, "rhythm": rhythmus,
                                                             "why": "Dreimal pro Woche eine Minute sitzen."])
        let atem = try liefereAnApp("breath_create", [
            "name": stille, "symbol": "🔔", "description": "Stille fuer die Karte, die sich selbst fuellt.", "endGong": false,
            "sections": [["type": "silence", "title": "Sitzen", "seconds": 120] as KetteJson], "why": "Damit sich die Karte fuellt."])
        try holeAb(gewohnheit.deliveryId)
        try warteAufAngenommen(atem.deliveryId)
        try holeAb()   // Neustart: „leer“ zaehlt erst an einer juengeren Abschrift

        func zeile(_ tage: [KetteJson], _ geschafft: Int) -> KetteJson {
            ["id": gewohnheit.itemId, "name": karte, "answer": ziel, "rhythm": rhythmus, "days": tage, "week": ["met": geschafft, "of": 3] as KetteJson]
        }
        try pruefeZeile(gewohnheit.itemId, zeile([], 0), "Vor der Einheit zeigt der Rueckblick die Karte nicht leer mit 0 von 3")

        try start(stille)
        pause(70)
        endSession()
        let heute = berlinFormat("yyyy-MM-dd")
        heute.timeZone = .current
        let erwartet = zeile([["date": heute.string(from: Date()), "fulfilled": true] as KetteJson], 1)
        try warteAufZeile(gewohnheit.itemId, erwartet, "Die Einheit fuellt die Karte nicht ohne Neustart im Rueckblick")
        XCTAssertEqual(app.state, .runningForeground, "Die App muss dabei offen geblieben sein")
        let ist = try rueckblick()
        XCTAssertNil(RueckwegVergleich.zeile(ist, id: gewohnheit.itemId)?["text"], "Eine selbstfuellende Karte hat keinen Text")

        // Gegenprobe (AC-9): falscher Wochenstand, falscher Tag und fehlender Tag muessen je eine Abweichung melden.
        for (name, falsch) in [("Wochenstand", zeile(erwartet["days"] as? [KetteJson] ?? [], 2)),
                               ("Tag", zeile([["date": montag, "fulfilled": true] as KetteJson], 1)), ("leer", zeile([], 1))] {
            XCTAssertNotNil(RueckwegVergleich.abweichung(ist, id: gewohnheit.itemId, erwartet: falsch), "Gegenprobe: falscher Wert (\(name)) wurde nicht bemerkt")
        }
    }

    // MARK: - D4, AC-26, AC-24, AC-9: Abschluss mit Ziel-Stufe am Ende und ohne Erledigung

    /// Verhalten (AC-26, AC-24, AC-9): Plan A (Tag 1 Impuls, Tag 2 Ziel auf einen Zaehler) ist am letzten Tag vor dem Ziel nicht abgeschlossen, danach
    /// schon; am Tag 1 nennt `goalsMissing` die Ziel-Stufe als noch nicht begonnen, ab Tag 2 fehlt der Schluessel. Plan B (zwei Impuls-Tage, nichts
    /// erledigt) ist am letzten Tag offen und am Tag danach abgeschlossen mit 0 erledigten Tagen. Je Stand ein Start mit fester Uhr, gleicher
    /// Speicher. Befunde werden gesammelt, damit der Lauf bis zum Ende geht.
    func testAbschlussMitZielStufeAmEndeUndOhneErledigung() throws {
        pruefeChallengeVergleicher()
        let start = Self.berlin.startOfDay(for: Date()), zielName = "Dehnrunden Abschluss"
        var befunde: [String] = []
        func pruefe(_ id: String, _ erwartet: KetteJson, ohne verboten: [String] = [], _ wann: String) throws {
            let ist = try rueckblick()
            if let a = RueckwegVergleich.challengeAbweichung(ist, id: id, erwartet: erwartet) { befunde.append("\(wann):\n\(a)") }
            let zeile = (ist["challenges"] as? [KetteJson])?.first { $0["id"] as? String == id } ?? [:]
            for schluessel in verboten where zeile[schluessel] != nil { befunde.append("\(wann): \(schluessel) steht da: \(zeile[schluessel]!)") }
        }
        func impulse(_ texte: [String]) -> KetteJson {
            ["days": texte.count, "content": ["type": "impulses", "impulses": texte.map { ["text": $0, "moment": "day"] as KetteJson }] as KetteJson]
        }
        func plan(_ titel: String, _ stufen: [KetteJson]) -> KetteJson {
            ["title": titel, "symbol": "🌾", "description": "Zwei Tage fuer den Abschluss.", "startDate": planTag(start, 0), "stages": stufen,
             "why": "Den Abschluss sehen."]
        }
        func summe(_ geschafft: Int) -> [KetteJson] { [["stage": 1, "met": geschafft, "of": 1] as KetteJson] }

        try meldeAn(planUhr(start, 0, stunde: 6))
        let ziel = try liefereAnApp("tracker_create", zaehler(zielName))
        let a = try liefereAnApp("challenge_create", plan("Feldweg mit Ziel", [
            impulse(["Geh heute den langen Weg am Feld entlang."]),
            ["days": 1, "content": ["type": "goal", "goal": ["type": "tracker", "trackerId": ziel.itemId] as KetteJson] as KetteJson]]))
        let b = try liefereAnApp("challenge_create", plan("Feldweg ohne Erledigung", [impulse(["Hoer auf das Gras.", "Riech an der Erde."])]))

        try startUndSende(planUhr(start, 0, stunde: 8), lieferung: a.deliveryId)                      // Tag 1
        try warteAufAngenommen(b.deliveryId)
        try warteAufAngenommen(ziel.deliveryId)
        schliesseImpulsAb(a.itemId, notiz: "Ganz hinten am Zaun")
        try startUndSende(planUhr(start, 0, stunde: 12))
        let nichtBegonnen: [KetteJson] = [["stage": 1, "reason": "notStarted"]]
        try pruefe(a.itemId, ["goals": [] as [KetteJson], "completed": false], "Plan A, Tag 1")
        try pruefe(a.itemId, ["goalsMissing": nichtBegonnen], "Plan A, Tag 1: Ziel-Stufe noch nicht begonnen (AC-24)")
        let tagEins = try rueckblick()

        try startUndSende(planUhr(start, 1, stunde: 8))                                                // Tag 2 = letzter Tag, Ziel offen
        try pruefe(a.itemId, ["goals": summe(0), "completed": false], ohne: ["goalsMissing"], "Plan A, letzter Tag, Ziel noch offen")
        try pruefe(b.itemId, ["completed": false], ohne: ["goalsMissing"], "Plan B, letzter Tag, nichts erledigt")
        let offen = try rueckblick()
        tippePlus(zeile: zielName, mal: 2)
        try startUndSende(planUhr(start, 1, stunde: 12))                                               // Ziel erreicht
        let erreicht: KetteJson = ["goals": summe(1), "completed": true]
        try pruefe(a.itemId, erreicht, ohne: ["goalsMissing"], "Plan A, letzter Tag, Ziel erreicht")

        try startUndSende(planUhr(start, 2, stunde: 8))                                                // Tag nach dem letzten
        let nichts: KetteJson = ["done": 0, "made_up": 0, "skipped": 2, "open": 0]
        let vorbei: KetteJson = ["counts": nichts, "notes": [] as [KetteJson], "completed": true]
        try pruefe(b.itemId, vorbei, ohne: ["goalsMissing"], "Plan B, Tag nach dem letzten, nichts erledigt")
        try pruefe(a.itemId, erreicht, ohne: ["goalsMissing"], "Plan A bleibt abgeschlossen")
        let ist = try rueckblick()
        if !befunde.isEmpty {
            XCTFail("history zeigt den Abschluss nicht wie erwartet:\n\(befunde.joined(separator: "\n---\n"))\nhistory.challenges: \(String(describing: ist["challenges"]))")
        }

        // Gegenprobe (AC-9): derselbe Vergleich gegen absichtlich falsche Werte muss je eine Abweichung melden.
        var einsErledigt = vorbei; einsErledigt["counts"] = ["done": 1, "made_up": 0, "skipped": 1, "open": 0] as KetteJson
        var nichtVorbei = vorbei; nichtVorbei["completed"] = false
        let unbekannt: KetteJson = ["goalsMissing": [["stage": 1, "reason": "unknown"] as KetteJson]]
        for (name, stand, id, falsch) in [("erledigte Tage", ist, b.itemId, einsErledigt), ("completed am Ende", ist, b.itemId, nichtVorbei),
                                          ("completed vor dem Ziel", offen, a.itemId, ["completed": true]), ("Grund", tagEins, a.itemId, unbekannt),
                                          ("Summe", ist, a.itemId, ["goals": summe(0)])] as [(String, KetteJson, String, KetteJson)] {
            XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(stand, id: id, erwartet: falsch), "Gegenprobe: falscher Wert (\(name)) wurde nicht bemerkt")
        }
    }

    // MARK: - D5, AC-21, AC-23: Plan vorzeitig beenden, ohne Neustart

    private let endeImpuls = "Spuer heute den Abendwind."

    /// Eingabe von `challenge_create`: ein Stufenplan, den es so nie gab: fuenf Abende mit einem Impuls je Tag, Beginn am `start`.
    private func endePlanEingabe(titel: String, start: String) -> KetteJson {
        let impulse: [KetteJson] = (1...5).map { ["text": $0 == 1 ? endeImpuls : "Tag \($0): Hoer auf den Abend.", "moment": "evening"] }
        return ["title": titel, "symbol": "🌙", "description": "Fuenf Abende zum Ankommen.", "startDate": start,
                "stages": [["days": 5, "content": ["type": "impulses", "impulses": impulse] as KetteJson] as KetteJson],
                "why": "Fuenf Abende, einer nach dem anderen."]
    }

    private func endePlanZeile(_ id: String, titel: String, tag: String, notiz: String, beendet: Bool) -> KetteJson {
        var zeile: KetteJson = ["id": id, "title": titel, "startDate": tag, "totalDays": 5, "extendedBy": 0,
                                "counts": ["done": 1, "made_up": 0, "skipped": 0, "open": 0] as KetteJson,
                                "notes": [["date": tag, "impulse": endeImpuls, "note": notiz] as KetteJson], "completed": false]
        if beendet { zeile["ended"] = tag }
        return zeile
    }

    /// Fragt `history.challenges` bis zu `frist` Sekunden ab, bis die Zeile der Erwartung entspricht und `ended` genau dann steht, wenn erwartet.
    private func warteAufPlan(_ id: String, _ erwartet: KetteJson, _ meldung: String, frist: TimeInterval = 30,
                              file: StaticString = #filePath, line: UInt = #line) throws {
        func befund(_ ist: KetteJson) -> String? {
            if let a = RueckwegVergleich.challengeAbweichung(ist, id: id, erwartet: erwartet) { return a }
            let zeile = (ist["challenges"] as? [KetteJson])?.first { $0["id"] as? String == id }
            if erwartet["ended"] == nil, zeile?["ended"] != nil { return "\(id).ended: unerwartet \(String(describing: zeile?["ended"]))" }
            return nil
        }
        let ende = Date().addingTimeInterval(frist)
        var ist = try rueckblick()
        while befund(ist) != nil, Date() < ende {
            pause(0.5)
            ist = try rueckblick()
        }
        if let a = befund(ist) { XCTFail("\(meldung) (Frist \(Int(frist)) s):\n\(a)\nhistory.challenges: \(String(describing: ist["challenges"]))", file: file, line: line) }
    }

    /// Menue der Karte, "Challenge beenden", rote Rueckfrage: Kennungen `challengeMenu_`, `challengeMenuEnd_`, `challengeEndConfirm_`.
    private func beendePlan(_ itemId: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let menue = app.meditationElement("challengeMenu_\(itemId)")
        XCTAssertTrue(menue.waitForExistence(timeout: 30), "challengeMenu_\(itemId) fehlt", file: file, line: line)
        if !menue.isHittable { app.swipeUp() }
        menue.tap()
        let beenden = app.meditationElement("challengeMenuEnd_\(itemId)")
        XCTAssertTrue(beenden.waitForExistence(timeout: 10), "challengeMenuEnd_\(itemId) fehlt", file: file, line: line)
        beenden.tap()
        let bestaetigen = app.meditationElement("challengeEndConfirm_\(itemId)")
        XCTAssertTrue(bestaetigen.waitForExistence(timeout: 10), "challengeEndConfirm_\(itemId) fehlt", file: file, line: line)
        bestaetigen.tap()
    }

    /// Verhalten (AC-21, AC-23, AC-9): Claude liefert ueber `challenge_create` einen Stufenplan (fuenf Abende); der erste Tag wird mit Notiz
    /// erledigt und steht nachweislich im Rueckblick (ohne `ended`, `completed` falsch). Henning beendet den Plan ueber "Challenge beenden";
    /// die App bleibt offen, und binnen 30 Sekunden zeigt eine juengere Abschrift ihn mit `ended` (Tag des Beendens), `completed` falsch und dem
    /// Stand (ein erledigter Tag mit Notiz); die Karte ist in der App verschwunden. Auch nach einem Neustart an einem spaeteren Tag
    /// bleibt das so. Gegenprobe: derselbe Vergleich gegen falsche Werte meldet je eine Abweichung.
    func testPlanVorzeitigBeendenStehtOhneNeustartMitEndeImRueckblick() throws {
        pruefeChallengeVergleicher()
        let titel = "Fuenf Abende Ende", notiz = "Der Wind war sanft"
        // Der Dienst prueft `startDate` gegen seine echte Uhr: Plan beginnt heute (echte Zeit), die App-Uhr folgt dem Plan.
        let start = Self.berlin.startOfDay(for: Date()), tag = planTag(start, 0)
        try meldeAn(planUhr(start, 0, stunde: 6))
        let plan = try liefereAnApp("challenge_create", endePlanEingabe(titel: titel, start: tag))
        try startUndSende(planUhr(start, 0, stunde: 8), lieferung: plan.deliveryId)
        schliesseImpulsAb(plan.itemId, notiz: notiz)
        try warteAufPlan(plan.itemId, endePlanZeile(plan.itemId, titel: titel, tag: tag, notiz: notiz, beendet: false),
                         "Vor dem Beenden muss der Plan mit erledigtem Tag und Notiz im Rueckblick stehen")

        let vorher = try abschriftZeit()
        pause(1.1)   // `generatedAt` hat ganze Sekunden
        beendePlan(plan.itemId)
        let beendet = endePlanZeile(plan.itemId, titel: titel, tag: tag, notiz: notiz, beendet: true)
        try warteAufPlan(plan.itemId, beendet, "Das Beenden kam nicht ohne Neustart im Rueckblick an")
        XCTAssertEqual(app.state, .runningForeground, "Die App muss dabei offen geblieben sein")
        XCTAssertNotEqual(try abschriftZeit(), vorher, "Es muss eine juengere Abschrift am Dienst sein")
        XCTAssertTrue(measure(timeout: 10) { !self.app.meditationElement("challengeCard_\(plan.itemId)").exists } != nil,
                      "In der App muss der Plan verschwunden sein")

        try startUndSende(planUhr(start, 1, stunde: 10))   // spaeter Tag: der Stand bleibt unveraendert
        try warteAufPlan(plan.itemId, beendet, "Am spaeteren Tag muss der beendete Plan unveraendert dastehen", frist: 5)

        // Gegenprobe (AC-9): derselbe Vergleich gegen absichtlich falsche Werte muss je eine Abweichung melden.
        let ist = try rueckblick()
        var anderesEnde = beendet; anderesEnde["ended"] = planTag(start, 1)
        var abgeschlossen = beendet; abgeschlossen["completed"] = true
        var zweiTage = beendet; zweiTage["counts"] = ["done": 2, "made_up": 0, "skipped": 0, "open": 0] as KetteJson
        for (name, falsch) in [("ended", anderesEnde), ("completed", abgeschlossen), ("erledigte Tage", zweiTage)] {
            XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(ist, id: plan.itemId, erwartet: falsch), "Gegenprobe: falscher Wert (\(name)) wurde nicht bemerkt")
        }
    }

    // MARK: - D5, AC-20: Nachholen nach Stoerung, ohne Neustart

    /// Setzt den Stoerschalter des Pruefdienstes (`POST /test/stoerung`) und liefert die Zahl der bisher abgelehnten Abschriften.
    @discardableResult
    private func stoerung(_ an: Bool, file: StaticString = #filePath, line: UInt = #line) throws -> Int {
        let antwort = try http("POST", "test/stoerung", body: ["an": an])
        XCTAssertEqual(antwort.status, 200, "POST /test/stoerung: \(antwort.json)", file: file, line: line)
        XCTAssertEqual(antwort.json["an"] as? Bool, an, "Stoerschalter steht nicht auf \(an): \(antwort.json)", file: file, line: line)
        return try XCTUnwrap(antwort.json["abgelehnt"] as? Int, "abgelehnt fehlt: \(antwort.json)", file: file, line: line)
    }

    /// Verhalten (AC-20, AC-9): Mit Stoerung am Dienst wird eine Karte beantwortet; der Dienst weist die Abschrift ab (503), der Rueckblick zeigt
    /// die Antwort nicht. Nach dem Ende der Stoerung genuegt eine zweite Antwort (anderer Karte): ohne Neustart zeigt der Rueckblick binnen 30
    /// Sekunden beide. Gegenprobe: derselbe Vergleich gegen einen falschen Wert meldet eine Abweichung.
    func testAntwortWaehrendStoerungWirdNachgeholt() throws {
        let erste = "Abend-Check Eins", zweite = "Abend-Check Zwei"
        try meldeAn("\(dienstag)T06:00:00+01:00")
        let a = try liefereAnApp("tracker_create", karte(name: erste))
        let b = try liefereAnApp("tracker_create", karte(name: zweite))
        try startUndSende("\(dienstag)T08:00:00+01:00", lieferung: a.deliveryId)
        try warteAufAngenommen(b.deliveryId)
        oeffneTracker()
        try pruefeNochLeer(a.itemId)
        try pruefeNochLeer(b.itemId)

        let vorher = try stoerung(true)
        beantworte(a.itemId, wert: 4, notiz: "Waehrend der Stoerung")
        let ende = Date().addingTimeInterval(30)
        while try stoerung(true) <= vorher, Date() < ende { pause(0.5) }
        XCTAssertGreaterThan(try stoerung(true), vorher, "Die App hat die Abschrift waehrend der Stoerung nie zu senden versucht")
        try pruefeNochLeer(a.itemId)   // abgewiesen: die Antwort steht nicht am Dienst

        try stoerung(false)
        beantworte(b.itemId, wert: 5, notiz: "Nach der Stoerung")
        let erwartetA = erwarteteZeile(a.itemId, name: erste, tage: [tag(dienstag, 4, "Waehrend der Stoerung")])
        let erwartetB = erwarteteZeile(b.itemId, name: zweite, tage: [tag(dienstag, 5, "Nach der Stoerung")])
        try warteAufZeile(a.itemId, erwartetA, "Die Antwort aus der Stoerung wurde nicht nachgeholt")
        try warteAufZeile(b.itemId, erwartetB, "Die zweite Antwort kam nicht an")
        XCTAssertEqual(app.state, .runningForeground, "Die App muss dabei offen geblieben sein")
        var falsch = erwartetA
        falsch["days"] = [tag(dienstag, 3, "Waehrend der Stoerung")]
        XCTAssertNotNil(RueckwegVergleich.abweichung(try rueckblick(), id: a.itemId, erwartet: falsch), "Gegenprobe: der falsche Wert wurde nicht bemerkt")
    }
}
