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
//  In D1 gibt es noch keinen Ausloeser: gesendet wird beim naechsten App-Start; darum startet jeder Test nach der letzten
//  Antwort noch einmal mit etwas spaeterer fester Uhr. Alle Uhren steigen streng an (der Dienst verwirft ältere Abschriften).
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

    private static func vergleiche(_ ist: Any?, _ soll: Any?, pfad: String, exakt: Bool) -> [String] {
        switch (ist, soll) {
        case let (a as KetteJson, b as KetteJson):
            var aus: [String] = []
            for schluessel in b.keys.sorted() {
                let p = "\(pfad).\(schluessel)"
                guard let wert = a[schluessel] else { aus.append("\(p): fehlt (erwartet \(b[schluessel]!))"); continue }
                aus += vergleiche(wert, b[schluessel], pfad: p, exakt: exakt || schluessel == "days")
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
        wischen = 0
        while !knopf.isHittable, wischen < 5 { app.swipeUp(); wischen += 1 }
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
}
