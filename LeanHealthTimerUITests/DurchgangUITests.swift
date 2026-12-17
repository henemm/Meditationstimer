//
//  DurchgangUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #328 (AC-5 bis AC-7). Spec: DOCS/specs/fast/docs-328-geraetelauf.md, Festlegungen: DOCS/context/docs-328-geraetelauf.md.
//  Aufruf: Scripts/modellprobe.sh durchgang-app   (nie direkt: ohne den Modell-Lauf davor fehlen Konto und Lieferungen)
//
//  Das Modell hat sechs Inhalte im Paket „Durchgang“ geliefert (Meditation, Workout samt Uebung, Zaehler, Skala-Karte, Stufenplan,
//  Erinnerung). Dieser Test meldet die App am selben Konto an und spielt den Durchgang in der Reihenfolge der Anleitung: abholen, ansehen,
//  Erinnerung pruefen, Meditation und Workout ganz laufen lassen, drei Eintraege machen, Rueckblick lesen, Paket zuruecknehmen.
//  Namen, Texte und Werte kommen aus `KETTE_VORLAUF` (konto, uhrzeit, uebung, lieferungen) und vom Dienst (`show`), nie aus dieser Datei.
//
//  Ein Test statt acht: Alle Schritte haengen an einem Modell-Lauf und einem Konto. Bis zur Anmeldung beendet ein Fehler den Test;
//  danach laeuft jeder Schritt fuer sich weiter, damit jeder sein eigenes Ergebnis und sein Bild `durchgang-…` hat.
//  Echte Uhr: Die Erinnerung plant das System, und die Uhrzeit ist fest geliefert; reicht der Tag nicht, scheitert der Test mit klarer
//  Meldung, er wartet nicht ueber Mitternacht.
//

import XCTest

final class DurchgangUITests: KettenprobeUITestCase {

    private struct Lieferung {
        let art: String, name: String, itemId: String
        /// Angenommene Argumente des Aufrufs, also die Form der Lieferung (`show` hat die Form der Abschrift).
        var eingabe: KetteJson = [:]
        var karte: String { "challengeCard_" + (art == "skala" ? "card-" : "") + itemId }
    }

    private static let arten = ["meditation", "workout", "zaehler", "skala", "stufenplan", "erinnerung"]

    private var lieferungen: [Lieferung] = []
    private var uebung = Lieferung(art: "uebung", name: "", itemId: "")
    private var uhrzeit = ""
    /// Inhalt je Art, wie ihn die App nach dem Abholen zurueckmeldet (`show`).
    private var inhalte: [String: KetteJson] = [:]
    /// Erwarteter Tag je Art im Rueckblick (Zaehler, Skala).
    private var eingetragen: [String: KetteJson] = [:]
    private var erinnerungsZeit = Date()
    private var erinnerung: KettenprobeErinnerung?
    private var workoutDauer: TimeInterval = 0

    override func setUpWithError() throws {
        try super.setUpWithError()
        zusatzArgumente = Self.erinnerungsArgumente
    }

    // MARK: - Vorlauf

    /// Konto und Lieferungen des Modell-Laufs statt eines frischen Kontos. Fehlt der Vorlauf oder weicht er ab, scheitert der Test.
    override func kontoHolen() throws -> String {
        let text = try XCTUnwrap(ProcessInfo.processInfo.environment["KETTE_VORLAUF"], "KETTE_VORLAUF fehlt. Aufruf nur ueber Scripts/modellprobe.sh durchgang-app")
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? KetteJson, "KETTE_VORLAUF ist kein JSON-Objekt: \(text)")
        lieferungen = try XCTUnwrap(json["lieferungen"] as? [KetteJson], "KETTE_VORLAUF ohne lieferungen: \(text)").map { eintrag in
            Lieferung(art: try XCTUnwrap(eintrag["art"] as? String, "Lieferung ohne art: \(eintrag)"),
                      name: try XCTUnwrap(eintrag["name"] as? String, "Lieferung ohne name: \(eintrag)"),
                      itemId: try XCTUnwrap(eintrag["itemId"] as? String, "Lieferung ohne itemId: \(eintrag)"),
                      eingabe: try XCTUnwrap(eintrag["eingabe"] as? KetteJson, "Lieferung ohne eingabe: \(eintrag)"))
        }
        guard lieferungen.map(\.art).sorted() == Self.arten.sorted() else {
            throw ChainError("KETTE_VORLAUF traegt nicht genau die sechs Lieferungen: \(lieferungen.map(\.art))")
        }
        let blatt = try XCTUnwrap(json["uebung"] as? KetteJson, "KETTE_VORLAUF ohne uebung: \(text)")
        uebung = Lieferung(art: "uebung", name: try XCTUnwrap(blatt["name"] as? String), itemId: try XCTUnwrap(blatt["itemId"] as? String))
        uhrzeit = try XCTUnwrap(json["uhrzeit"] as? String, "KETTE_VORLAUF ohne uhrzeit: \(text)")
        let konto = try XCTUnwrap(json["konto"] as? String, "KETTE_VORLAUF ohne konto: \(text)")
        XCTAssertFalse(konto.isEmpty, "KETTE_VORLAUF mit leerem konto")
        return konto
    }

    private func lieferung(_ art: String) throws -> Lieferung { try XCTUnwrap(lieferungen.first { $0.art == art }, "\(art): nicht geliefert") }

    private func inhalt(_ art: String) throws -> KetteJson { try XCTUnwrap(inhalte[art], "\(art): Inhalt nicht gelesen (show)") }

    /// Ein Schritt des Durchgangs; ein Fehler bleibt bei seinem Schritt, der naechste laeuft trotzdem.
    private func schritt(_ was: String, _ tun: () throws -> Void) {
        XCTContext.runActivity(named: was) { _ in
            do { try tun() } catch { XCTFail("\(was): \(error)") }
        }
    }

    // MARK: - Uhr (Schritt 1)

    /// Genug Tag fuer den ganzen Durchgang und die Erinnerungszeit noch in der Zukunft. Die Uhrzeit ist fest geliefert, deshalb wird nicht gewartet.
    private func pruefeUhr() throws {
        let jetzt = Date(), mitternacht = Calendar.current.date(byAdding: .day, value: 1, to: stichtag)!
        guard mitternacht.timeIntervalSince(jetzt) >= 45 * 60 else {
            throw ChainError("Vom Tag bleibt weniger als eine Dreiviertelstunde; die Probe muss neu mit neuer Uhrzeit beginnen")
        }
        let teile = uhrzeit.split(separator: ":").compactMap { Int($0) }
        guard teile.count == 2, (0..<24).contains(teile[0]), (0..<60).contains(teile[1]) else { throw ChainError("Uhrzeit nicht lesbar: \(uhrzeit)") }
        erinnerungsZeit = zeit(0, teile[0], teile[1])
        guard erinnerungsZeit.timeIntervalSince(jetzt) >= 25 * 60 else {
            throw ChainError("Die Erinnerung um \(uhrzeit) kommt in weniger als 25 Minuten oder ist vorbei; die Probe muss neu mit neuer Uhrzeit beginnen")
        }
    }

    // MARK: - Ablauf

    /// Verhalten: Given das Modell hat Meditation, Workout mit neuer Uebung, Zaehler, Karte, Stufenplan und Erinnerung im Paket „Durchgang“
    /// geliefert, When sich die App am Konto anmeldet und alles ohne Zutun erscheint, Meditation und Workout ganz laufen und drei Eintraege
    /// gemacht werden, Then ist die Erinnerung geplant und entfaellt nach der Meditation nur fuer heute, `history` zeigt beide Einheiten und
    /// alle drei Eintraege mit richtigem Wert, und nach der Ruecknahme ist nichts von Claude mehr aktiv ausser Zaehler und Energie-Gewohnheit als eigenen Gewohnheiten.
    func testDurchgangVonDerLieferungBisZurRuecknahme() throws {
        try pruefeUhr()
        erlaubeMitteilungen()
        erlaubeHealth()
        try anmelden(vorher: 1)   // eine Sitzung hat das Konto schon vom Modell-Lauf
        continueAfterFailure = true

        schritt("Abholen, angenommen, Inhalte lesen") { try holeAb(); try pruefeAngenommen() }
        schritt("Alles sichtbar ohne Zutun") { try pruefeSichtbar() }
        schritt("Erinnerung fuer heute angemeldet") { try pruefeErinnerung() }
        schritt("Meditation ganz laufen lassen, Mitteilung von heute entfaellt") { try spieleMeditation() }
        schritt("Workout ganz laufen lassen") { try spieleWorkout() }
        schritt("Zaehler, Karte und Stufenplan eintragen") { try trageEin() }
        schritt("history zeigt Einheiten und Eintraege") { try holeAb(); try pruefeRueckblick() }
        schritt("Paket zuruecknehmen") { try nimmPaketZurueck() }
    }

    // MARK: - Schritt 2: abholen, sichtbar

    /// Alle Lieferungen und die Uebung hat die App angenommen; liest danach den Inhalt je Art.
    private func pruefeAngenommen() throws {
        let alle = lieferungen + [uebung]
        func offen() throws -> [String] {
            let liste = try XCTUnwrap(try gelesen("delivery_status")["deliveries"] as? [KetteJson], "delivery_status ohne deliveries")
            let angenommen = Set(liste.filter { $0["state"] as? String == "accepted" }
                .flatMap { ($0["items"] as? [KetteJson] ?? []).compactMap { $0["itemId"] as? String } })
            return alle.filter { !angenommen.contains($0.itemId) }.map(\.art)
        }
        let ende = Date().addingTimeInterval(60)
        while try !offen().isEmpty, Date() < ende { pause(0.5) }
        XCTAssertEqual(try offen(), [], "Diese Lieferungen hat die App nicht angenommen")
        for l in alle {
            inhalte[l.art] = try XCTUnwrap(try gelesen("show", ["id": l.itemId])["item"] as? KetteJson, "\(l.art): show ohne item")
        }
    }

    /// Meditation in der Liste, Workout als Karte, Zaehler als Zeile, Skala-Karte und Stufenplan als Karten unter „Heute“ (AC-5).
    private func pruefeSichtbar() throws {
        let meditation = try lieferung("meditation"), workout = try lieferung("workout"), zaehler = try lieferung("zaehler")
        let skala = try lieferung("skala"), plan = try lieferung("stufenplan")
        pruefeZeile(meditation.name)
        bild("durchgang-meditation-in-der-liste")
        XCTAssertTrue(oeffneProgramme().contains(workout.name), "Workout '\(workout.name)' fehlt unter Workout: \(kartenNamen())")
        bild("durchgang-workout-in-der-liste")

        pruefeKarten([skala.karte, plan.karte].sorted(), "nach dem Abholen")
        pruefeText(skala.karte, "challengeQuestionText", try XCTUnwrap(try karteninhalt("skala")["text"] as? String, "Karte ohne Frage"))
        pruefeText(plan.karte, "challengeTitle", plan.name)
        let (_, _, tagesImpuls) = try impuls()
        let frage = tagesImpuls["kind"] as? String == "question"
        pruefeText(plan.karte, frage ? "challengeQuestionText" : "challengeImpulseText", try XCTUnwrap(tagesImpuls["text"] as? String))
        XCTAssertTrue(sichtbar(zeile(zaehler.name)), "'\(zaehler.name)' fehlt in der Liste")
        XCTAssertEqual(app.cells.containing(.staticText, identifier: zaehler.name).count, 1, "'\(zaehler.name)' steht nicht genau einmal da")
        let ziel = try XCTUnwrap(try inhalt("zaehler")["dailyGoal"] as? Int, "Zaehler ohne Tagesziel")
        XCTAssertEqual(zahlen(status(zaehler.name, "counter")), [0, ziel], "Zaehler vor dem Eintrag")
        bild("durchgang-heute-vor-den-eintraegen")
    }

    private func karteninhalt(_ art: String) throws -> KetteJson { try XCTUnwrap(try inhalt(art)["card"] as? KetteJson, "\(art): keine Karte") }

    // MARK: - Schritt 3: Erinnerung

    /// Die Erinnerung steht in der Liste und beim System: fuer heute zur gelieferten Uhrzeit, Ziel die Meditation, alle sieben Tage.
    /// Erwartet wird die gelieferte Eingabe; `show` nennt dasselbe in der Form der Abschrift (jede Meditation ist dort `breath`, Kennung `breathId`).
    private func pruefeErinnerung() throws {
        let l = try lieferung("erinnerung"), meditation = try lieferung("meditation"), felder = l.eingabe, gezeigt = try inhalt("erinnerung")
        for (quelle, stand, kennung) in [("Eingabe", felder, "itemId"), ("show", gezeigt, "breathId")] {
            XCTAssertEqual(stand["time"] as? String, uhrzeit, "\(quelle): Uhrzeit der Erinnerung")
            XCTAssertEqual(Set(stand["weekdays"] as? [String] ?? []).count, 7, "\(quelle): Erinnerung gilt nicht an allen sieben Tagen: \(String(describing: stand["weekdays"]))")
            XCTAssertEqual((stand["target"] as? KetteJson)?[kennung] as? String, meditation.itemId, "\(quelle): Ziel der Erinnerung ist nicht die Meditation")
        }
        XCTAssertEqual((gezeigt["target"] as? KetteJson)?["type"] as? String, "breath", "show: Art des Ziels")
        XCTAssertLessThan(Date(), erinnerungsZeit, "Die Erinnerungszeit ist schon vorbei, die Probe ist hinfaellig")
        // Der Traeger `paar` nennt nur seinen Dateinamen in Meldungen; Zeit, Tage, Text und Ziel kommen aus der Eingabe.
        let e = KettenprobeErinnerung(paar: try KettenprobePaar("s10-zazen-25-erinnerung.json"), eingabe: felder,
                                      bestellung: Bestellung(deliveryId: "", itemId: l.itemId),
                                      inhalt: Bestellung(deliveryId: "", itemId: meditation.itemId))
        erinnerung = e
        oeffneAnmeldungen()
        try pruefeAnmeldung(e, "vor der Meditation")
        try pruefeErinnerungszeile(e.bestellung, felder)
        bild("durchgang-erinnerung-angemeldet")
    }

    // MARK: - Schritt 4: Meditation

    /// Gesamtdauer in Sekunden: Stille nach `seconds`, Atemabschnitte nach Takt mal Runden.
    private func gesamtSekunden(_ inhalt: KetteJson) -> Int {
        sections(inhalt).enumerated().reduce(0) { summe, abschnitt in
            summe + ((abschnitt.element["seconds"] as? Int) ?? roundSeconds(inhalt, section: abschnitt.offset) * max((abschnitt.element["rounds"] as? Int) ?? 1, 1))
        }
    }

    /// „Ankommen“ ganz laufen lassen: Leitsatz und Restzeit sichtbar, Ende abwarten; danach entfaellt nur die Mitteilung von heute.
    private func spieleMeditation() throws {
        let l = try lieferung("meditation"), inhalt = l.eingabe, e = try XCTUnwrap(erinnerung, "Erinnerung nicht gelesen")
        let erste = try XCTUnwrap(sections(inhalt).first, "Meditation ohne Abschnitt"), sekunden = try XCTUnwrap(erste["seconds"] as? Int)
        let dauer = gesamtSekunden(inhalt), gesamt = resolvedCount(inhalt)
        XCTAssertEqual(dauer, 120, "Der Satz verlangt zwei Minuten")
        XCTAssertGreaterThan(erinnerungsZeit.timeIntervalSinceNow, TimeInterval(dauer + 120), "Bis zur Erinnerung bleibt keine Zeit fuer die Meditation")
        starte()
        try start(l.name)
        XCTAssertTrue(sectionText.waitForExistence(timeout: 10), "Leitsatz atem.session.sectionText fehlt")
        XCTAssertEqual(currentLabel(sectionText), try XCTUnwrap(erste["text"] as? String, "Erster Abschnitt ohne Leitsatz"), "Leitsatz unter dem Ring")
        XCTAssertTrue(remaining.waitForExistence(timeout: 10), "Restzeit atem.session.remaining fehlt")
        let rest = try XCTUnwrap(remainingSeconds(), "Restzeit nicht lesbar: \(currentLabel(remaining) ?? "-")")
        XCTAssertTrue((sekunden - 20...sekunden).contains(rest), "Restzeit soll bei \(sekunden) s beginnen, ist \(rest) s")
        bild("durchgang-meditation-laeuft")
        expectLive(["section": "2/\(gesamt)"], within: TimeInterval(sekunden + 15), "Wechsel in den Atemabschnitt")
        expectLive(["ended": "1"], within: TimeInterval(dauer + 30), "Sitzung endet")
        XCTAssertEqual(liveFields()?["gong"], "1", "Schlussgong fehlt: \(liveRaw() ?? "-")")   // das Ende haelt 3 s, bevor sich die Sitzung schliesst
        XCTAssertTrue(waitUntilGone(liveStep, timeout: 30), "Sitzung schliesst sich am Ende nicht")
        XCTAssertTrue(scrollTo(rowInfo(l.name)), "Nach dem Ende ist die Liste nicht wieder bedienbar")
        XCTAssertLessThan(Date(), erinnerungsZeit, "Die Erinnerungszeit verstrich waehrend der Meditation: Probe hinfaellig")
        oeffneAnmeldungen()
        try pruefeAnmeldung(e, erledigt: true, "nach der Meditation")
        bild("durchgang-erinnerung-nach-der-meditation")
    }

    // MARK: - Schritt 5: Workout

    /// Runden und einziger Schritt des Programms; der Vertrag erlaubt `rounds` mit `steps` oder einen Teil in `parts`.
    private func workoutAblauf() throws -> (runden: Int, arbeit: Int, pause: Int) {
        let eingabe = try lieferung("workout").eingabe
        let teile = eingabe["parts"] as? [KetteJson] ?? [eingabe]
        XCTAssertEqual(teile.count, 1, "Programm mit mehr als einem Teil: \(eingabe)")
        let teil = try XCTUnwrap(teile.first, "Programm ohne Teil"), schritte = try XCTUnwrap(teil["steps"] as? [KetteJson], "Programm ohne steps: \(eingabe)")
        XCTAssertEqual(schritte.count, 1, "Programm mit mehr als einem Schritt: \(eingabe)")
        let schritt = try XCTUnwrap(schritte.first, "Programm ohne Schritt")
        return (try XCTUnwrap(teil["rounds"] as? Int, "Programm ohne rounds: \(eingabe)"), try XCTUnwrap(schritt["workSeconds"] as? Int), try XCTUnwrap(schritt["restSeconds"] as? Int))
    }

    /// „Kurz und wach“ bis zum Ende: Uebungsname sichtbar, beide Runden gesehen, die Karte schliesst sich von selbst.
    private func spieleWorkout() throws {
        let l = try lieferung("workout"), (runden, arbeit, pause) = try workoutAblauf()
        starte()
        oeffneProgramme()
        let beginn = Date()
        starteTraining(l.name)
        XCTAssertNotNil(measure(timeout: 15) { currentLabel(training("exerciseName")) == uebung.name }, "Uebung '\(uebung.name)' nicht sichtbar: \(currentLabel(training("exerciseName")) ?? "-")")
        bild("durchgang-workout-laeuft")
        let frist = TimeInterval(runden * (arbeit + pause) + 60)
        XCTAssertNotNil(measure(timeout: frist) { currentLabel(training("roundLabel"))?.hasSuffix("\(runden) / \(runden)") == true }, "Letzte Runde \(runden) / \(runden) nicht gesehen")
        warteBisGeschlossen(l.name, frist: frist)
        workoutDauer = Date().timeIntervalSince(beginn)
        XCTAssertGreaterThanOrEqual(workoutDauer, TimeInterval(runden * (arbeit + pause) - pause), "Workout war kuerzer als Arbeit und Pausen")
        bild("durchgang-workout-beendet")
    }

    // MARK: - Schritt 6: Eintraege

    /// Zaehler +1, Karte mit Skalenwert und Notiz, Stufenplan-Tag mit Notiz; jeder Stand in der App und ein Bild.
    private func trageEin() throws {
        let zaehler = try lieferung("zaehler"), skala = try lieferung("skala"), plan = try lieferung("stufenplan")
        starte()
        oeffneHeute()
        let ziel = try XCTUnwrap(try inhalt("zaehler")["dailyGoal"] as? Int, "Zaehler ohne Tagesziel")
        tippePlus(zeile: zaehler.name, mal: 1)
        eingetragen["zaehler"] = ["date": heute, "fulfilled": 1 >= ziel, "value": 1]
        XCTAssertNotNil(measure(timeout: 5) { zahlen(status(zaehler.name, "counter")) == [1, ziel] }, "Zaehler steht nicht auf 1 von \(ziel)")
        bild("durchgang-zaehler")

        let wert = try erfuellenderWert(), text = notiz("skala")
        beantworte(skala.itemId, wert: wert, notiz: text)
        eingetragen["skala"] = ["date": heute, "fulfilled": true, "value": wert, "note": text]
        erwarteWert(skala.karte, "challengeDoneState", "\(wert)")
        XCTAssertTrue((currentLabel(in_(skala.karte, "challengeDoneNote")) ?? "").contains(text), "Notiz steht nicht wie eingegeben da")
        bild("durchgang-skala-karte")

        let (tag, tage, tagesImpuls) = try impuls()
        if tagesImpuls["kind"] as? String == "question" { beantworteFrage(plan.itemId, notiz: notiz("stufenplan")) } else { schliesseImpulsAb(plan.itemId, notiz: notiz("stufenplan")) }
        erwarteWert(plan.karte, "challengeDots", String(repeating: "-", count: tag) + "x" + String(repeating: "-", count: tage - tag - 1))
        XCTAssertTrue((currentLabel(in_(plan.karte, "challengeDoneNote")) ?? "").contains(notiz("stufenplan")), "Notiz steht nicht wie eingegeben da")
        bild("durchgang-stufenplan")
    }

    private func notiz(_ art: String) -> String { "Probe 328 \(art)" }

    /// Skalenwert, der den Tag nach der gelieferten Regel (`fulfilled`) erfuellt; ohne Regel 4.
    private func erfuellenderWert() throws -> Int {
        let antwort = try XCTUnwrap(try karteninhalt("skala")["answer"] as? KetteJson, "Karte ohne answer")
        XCTAssertEqual(antwort["type"] as? String, "scale", "Karte fragt keine Skala")
        XCTAssertEqual(antwort["note"] as? Bool, true, "Karte ohne Platz fuer eine Notiz")
        let regel = try karteninhalt("skala")["fulfilled"] as? KetteJson, grenze = regel?["value"] as? Int
        switch (regel?["rule"] as? String, grenze) {
        case ("atLeast", let grenze?): return max(4, grenze)
        case ("atMost", let grenze?): return min(4, grenze)
        default: return 4
        }
    }

    /// Tage seit dem Start des Stufenplans und der Impuls von heute.
    private func impuls() throws -> (tag: Int, tage: Int, impuls: KetteJson) {
        let plan = try inhalt("stufenplan"), start = try XCTUnwrap(plan["startDate"] as? String, "Stufenplan ohne startDate")
        let form = DateFormatter()
        form.locale = Locale(identifier: "en_US_POSIX")
        form.calendar = Calendar(identifier: .gregorian)
        form.dateFormat = "yyyy-MM-dd"
        let beginn = try XCTUnwrap(form.date(from: start), "startDate nicht lesbar: \(start)")
        let tag = try XCTUnwrap(Calendar.current.dateComponents([.day], from: beginn, to: stichtag).day)
        let stufe = try XCTUnwrap(try stufen(plan).first), tage = try XCTUnwrap(stufe["days"] as? Int)
        let liste = try XCTUnwrap((stufe["content"] as? KetteJson)?["impulses"] as? [KetteJson], "Erste Stufe ohne Impulse: \(stufe)")
        guard liste.indices.contains(tag) else { throw ChainError("Heute steht kein Impuls an: Start \(start), heute \(heute), \(liste.count) Impulse") }
        return (tag, tage, liste[tag])
    }

    // MARK: - Schritt 7: Rueckblick

    /// Erwartete Zeile von `history.trackers`: mit dem Eintrag bzw. ohne (Gegenprobe).
    private func rueckblickZeile(_ art: String, mit: Bool) throws -> KetteJson {
        let l = try lieferung(art)
        var zeile: KetteJson = ["id": l.itemId, "name": l.name, "days": mit ? [try XCTUnwrap(eingetragen[art], "\(art): nichts eingetragen")] : [KetteJson]()]
        if let modus = try inhalt(art)["mode"] as? String { zeile["mode"] = modus }
        return zeile
    }

    private func planZeile() throws -> KetteJson {
        let plan = try lieferung("stufenplan"), (tag, _, eintrag) = try impuls(), frage = eintrag["kind"] as? String == "question"
        return ["id": plan.itemId, "title": plan.name,
                "counts": ["done": 1, "made_up": 0, "skipped": tag, "open": 0] as KetteJson,
                "notes": [["date": heute, frage ? "question" : "impulse": try XCTUnwrap(eintrag["text"] as? String), "note": notiz("stufenplan")] as KetteJson],
                "completed": false]
    }

    /// `history` zeigt beide Einheiten und alle drei Eintraege mit richtigem Wert; jede Gegenprobe gegen den Stand ohne Eintrag muss abweichen.
    private func pruefeRueckblick() throws {
        let ist = try rueckblick()
        let einheiten = try XCTUnwrap(ist["sessions"] as? [KetteJson], "history ohne sessions")
        XCTAssertEqual(einheiten.count, 2, "history soll genau die zwei gespielten Einheiten zeigen: \(einheiten)")
        // Eine gelieferte Meditation fuehrt das Tagebuch wie jede Atemuebung als `breath` (`meditation` ist die freie Meditation ohne Kennung).
        try pruefeEinheit(einheiten, art: "meditation", kind: "breath", dauer: 118...128)
        let (runden, arbeitJeRunde, pause) = try workoutAblauf(), arbeit = runden * (arbeitJeRunde + pause) - pause
        try pruefeEinheit(einheiten, art: "workout", kind: "workout", dauer: arbeit...max(arbeit, Int(workoutDauer) + 1))
        for art in ["zaehler", "skala"] {
            let l = try lieferung(art)
            try pruefeZeile(l.itemId, try rueckblickZeile(art, mit: true), "history zeigt den Eintrag von \(art) nicht wie eingetragen")
            XCTAssertNotNil(RueckwegVergleich.abweichung(ist, id: l.itemId, erwartet: try rueckblickZeile(art, mit: false)), "Gegenprobe \(art): Der Stand ohne Eintrag gilt als gleich")
        }
        let plan = try lieferung("stufenplan"), soll = try planZeile()
        if let abweichung = RueckwegVergleich.challengeAbweichung(ist, id: plan.itemId, erwartet: soll) { XCTFail("history zeigt den Stufenplan nicht wie eingetragen:\n\(abweichung)") }
        var falsch = soll
        falsch["notes"] = [KetteJson]()
        XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(ist, id: plan.itemId, erwartet: falsch), "Gegenprobe Stufenplan: fehlende Notiz bleibt unbemerkt")
    }

    private func pruefeEinheit(_ einheiten: [KetteJson], art: String, kind: String, dauer: ClosedRange<Int>) throws {
        let l = try lieferung(art)
        let einheit = try XCTUnwrap(einheiten.first { $0["programId"] as? String == l.itemId }, "\(art): keine Einheit mit der Kennung \(l.itemId) in history")
        XCTAssertEqual(einheit["kind"] as? String, kind, "\(art): \(einheit)")
        XCTAssertEqual(einheit["programName"] as? String, l.name, "\(art): \(einheit)")
        XCTAssertEqual(einheit["completed"] as? Bool, true, "\(art): Einheit gilt als abgebrochen")
        let sekunden = try XCTUnwrap(einheit["durationSeconds"] as? Int, "\(art): ohne durationSeconds")
        XCTAssertTrue(dauer.contains(sekunden), "\(art): Dauer \(sekunden) s ausserhalb von \(dauer)")
    }

    // MARK: - Schritt 8: Ruecknahme

    private func summeVonClaude(_ uebersicht: KetteJson) -> Int {
        ((uebersicht["counts"] as? KetteJson) ?? [:]).values.reduce(0) { $0 + ((($1 as? KetteJson)?["claude"] as? Int) ?? 0) }
    }

    /// Ruecknahme des Pakets bei beendeter App, dann oeffnen. Der Zaehler bleibt als eigene Gewohnheit; der Dienst fuehrt nichts mehr von Claude.
    private func nimmPaketZurueck() throws {
        let gewohnheiten = [try lieferung("zaehler"), try lieferung("skala")]
        let meditation = try lieferung("meditation"), workout = try lieferung("workout")
        let e = try XCTUnwrap(erinnerung, "Erinnerung nicht gelesen")
        XCTAssertGreaterThan(summeVonClaude(try gelesen("overview")), 0, "Gegenprobe: overview zaehlt vor der Ruecknahme nichts von Claude")
        app.terminate()
        let antwort = try gelesen("item_withdraw", ["package": "Durchgang", "why": "Die Probe ist beendet."])
        let deliveryId = try XCTUnwrap(antwort["deliveryId"] as? String, "item_withdraw ohne deliveryId: \(antwort)")
        try pruefeWartet(deliveryId)
        try holeAb(deliveryId)

        pruefeKarten([], "nach der Ruecknahme")
        // Beide Gewohnheiten bleiben als eigene; die Skala verliert nur ihre Karte und steht jetzt als Zeile in der Liste.
        for g in gewohnheiten { XCTAssertTrue(sichtbar(zeile(g.name)), "\(g.art): '\(g.name)' ist samt Verlauf verschwunden") }
        XCTAssertFalse(oeffneProgramme().contains(workout.name), "Workout '\(workout.name)' steht noch da")
        oeffneReiter(0)   // die Zeilen der Meditationen stehen nur im Reiter Meditation im Baum
        pruefeKeineZeile(meditation.name)
        oeffneAnmeldungen()
        pruefeNichtAngemeldet(e, "nach der Ruecknahme")
        XCTAssertFalse(erinnerungsZeile(e.bestellung).exists, "Zurueckgenommene Erinnerung steht noch in der Liste")
        bild("durchgang-nach-der-ruecknahme")

        let uebersicht = try gelesen("overview"), ist = try rueckblick()
        XCTAssertEqual(summeVonClaude(uebersicht), 0, "overview zaehlt noch etwas von Claude: \(uebersicht)")
        XCTAssertEqual(uebersicht["waiting"] as? Int, 0, "Die Ruecknahme wartet noch: \(uebersicht)")
        let geliefert = Set(lieferungen.map(\.itemId) + [uebung.itemId])
        let nochDa = Set(((ist["trackers"] as? [KetteJson] ?? []) + (ist["challenges"] as? [KetteJson] ?? [])).compactMap { $0["id"] as? String })
        XCTAssertEqual(nochDa.intersection(geliefert), [], "history fuehrt Zurueckgenommenes weiter")
    }
}
