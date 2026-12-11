//
//  KettenprobeWorkoutUITests.swift
//  LeanHealthTimerUITests
//
//  #260 (S13 Schnitt 2, Teil von #230). Spec: docs/specs/fast/feat-260-kettenprobe-workout.md.
//  Aufruf: Scripts/kettenprobe.sh KettenprobeWorkoutUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//
//  Je Test ein neues Konto; Werkzeug am laufenden Dienst → Anmeldung → Abholen → Training → Rueckmeldung.
//  Erwartete Werte stammen aus den Paaren des Vertrags; gesucht wird ueber Kennungen, keine Sprache wird erzwungen.
//

import XCTest

final class KettenprobeWorkoutUITests: KettenprobeUITestCase {

    private enum Art { case arbeit, wechsel, pause }

    /// Was die Trainingsansicht in einem Augenblick zeigt; alles aus einem einzigen Schnappschuss, also nie aus zwei Schritten gemischt.
    private struct Anzeige: Equatable {
        let schritt: Int, gesamt: Int   // Zaehler „n / m" der Uebungen
        let runde: String               // ganze Rundenzeile
        let art: Art
        let uebung: String?, reps: Int?, seite: String?
    }

    private struct Eintrag { let anzeige: Anzeige, ab: Date }

    /// Eine Anzeige, wie sie das Paar verlangt. `teil` nil ohne Teile; `seite` 0 = erste, 1 = zweite Seite; `sekunden` nil, wenn
    /// das Paar keine Zeit nennt (Wiederholungen, Seitenwechsel).
    private struct Soll {
        let schritt: Int, gesamt: Int, teil: String?, runde: Int, runden: Int
        let art: Art, uebungId: String
        var reps: Int?, seite: Int?, sekunden: Int?
    }

    // MARK: - Sollfolge aus dem Paar

    /// Folge aller Anzeigen eines Programms. Mit Teilen rollt die App die Runden aus (der Zaehler laeuft ueber alle Runden),
    /// ohne Teile beginnt er je Runde neu. Die Pause nach dem allerletzten Schritt entfaellt.
    private func sollfolge(_ programm: KetteJson) throws -> [Soll] {
        let teile = programm["parts"] as? [KetteJson]
        let bloecke = teile ?? [programm]
        func schritte(_ block: KetteJson) throws -> [KetteJson] { try XCTUnwrap(block["steps"] as? [KetteJson], "Block ohne steps") }
        func runden(_ block: KetteJson) throws -> Int { try XCTUnwrap(block["rounds"] as? Int, "Block ohne rounds") }
        let gesamt = try bloecke.reduce(0) { try $0 + schritte($1).count * (teile == nil ? 1 : runden($1)) }
        var folge: [Soll] = [], zaehler = 0
        for block in bloecke {
            for runde in 1...(try runden(block)) {
                if teile == nil { zaehler = 0 }
                for schritt in try schritte(block) {
                    zaehler += 1
                    folge += try anzeigen(schritt) { art, reps, seite, sekunden, id in
                        Soll(schritt: zaehler, gesamt: gesamt, teil: teile == nil ? nil : block["name"] as? String, runde: runde,
                             runden: try runden(block), art: art, uebungId: id, reps: reps, seite: seite, sekunden: sekunden)
                    }
                }
            }
        }
        if folge.last?.art == .pause { folge.removeLast() }
        return folge
    }

    /// Anzeigen eines Schritts: Arbeit (beidseitig: Seite, Wechsel, Seite), danach die Pause, wenn es eine gibt.
    private func anzeigen(_ schritt: KetteJson, _ soll: (Art, Int?, Int?, Int?, String) throws -> Soll) throws -> [Soll] {
        let id = try XCTUnwrap(schritt["exerciseId"] as? String, "Schritt ohne exerciseId")
        let reps = schritt["reps"] as? Int, arbeit = schritt["workSeconds"] as? Int
        let pause = try XCTUnwrap(schritt["restSeconds"] as? Int, "Schritt ohne restSeconds")
        XCTAssertTrue((reps == nil) != (arbeit == nil), "Schritt soll entweder reps oder workSeconds tragen: \(schritt)")
        var folge: [Soll]
        if schritt["bothSides"] as? Bool == true {
            folge = [try soll(.arbeit, reps, 0, arbeit, id), try soll(.wechsel, nil, nil, nil, id), try soll(.arbeit, reps, 1, arbeit, id)]
        } else {
            folge = [try soll(.arbeit, reps, nil, arbeit, id)]
        }
        if pause > 0 { folge.append(try soll(.pause, nil, nil, pause, id)) }
        return folge
    }

    /// Vergleicht das Gesehene Stelle fuer Stelle mit der Sollfolge: nichts fehlt, nichts ist zu viel, nichts ist vertauscht.
    private func vergleiche(_ gesehen: [Eintrag], _ folge: [Soll]) {
        let protokoll = gesehen.map { "\($0.anzeige)" }.joined(separator: "\n")
        var namen: [String: String] = [:], seiten: [Int: String] = [:]
        for (i, (ist, soll)) in zip(gesehen.map(\.anzeige), folge).enumerated() {
            let ort = "Anzeige \(i + 1): \(ist) statt \(soll)\n\(protokoll)"
            XCTAssertEqual([ist.schritt, ist.gesamt], [soll.schritt, soll.gesamt], "Zaehler, \(ort)")
            XCTAssertEqual(ist.art, soll.art, "Art, \(ort)")
            XCTAssertTrue(ist.runde.hasSuffix("\(soll.runde) / \(soll.runden)"), "Runde, \(ort)")
            if let teil = soll.teil { XCTAssertTrue(ist.runde.contains(teil), "Teil, \(ort)") }
            XCTAssertEqual(ist.reps, soll.reps, "Wiederholungen, \(ort)")
            XCTAssertEqual(ist.seite == nil, soll.seite == nil, "Seitenzeile, \(ort)")
            if let seite = soll.seite, let text = ist.seite { XCTAssertEqual(seiten[seite, default: text], text, "Seite, \(ort)"); seiten[seite] = text }
            guard soll.art == .arbeit else { continue }
            // Den sichtbaren Namen kennt das Paar nicht, nur die Kennung: gleiche Kennung, gleicher Name.
            let name = ist.uebung ?? ""
            XCTAssertFalse(name.isEmpty, "Name der Uebung leer, \(ort)")
            XCTAssertEqual(namen[soll.uebungId, default: name], name, "Uebung, \(ort)")
            namen[soll.uebungId] = name
        }
        XCTAssertEqual(gesehen.count, folge.count, "Zahl der Anzeigen:\n\(protokoll)")
        XCTAssertEqual(Set(namen.values).count, Set(folge.map(\.uebungId)).count, "Verschiedene Uebungen, gleicher Name: \(namen)")
        XCTAssertEqual(Set(seiten.values).count, Set(folge.compactMap(\.seite)).count, "Die Seite wechselt nicht sichtbar: \(seiten)")
    }

    // MARK: - Training beobachten

    /// Elemente der Trainingsansicht aus einem Schnappschuss, Schluessel ohne „workout.training."; nil, wenn er nicht lesbar war.
    private func trainingselemente() -> [String: XCUIElementSnapshot]? {
        guard let wurzel = try? app.snapshot() else { return nil }
        let vorn = "workout.training."
        var elemente: [String: XCUIElementSnapshot] = [:], offen: [XCUIElementSnapshot] = [wurzel]
        while let knoten = offen.popLast() {
            if knoten.identifier.hasPrefix(vorn) { elemente[String(knoten.identifier.dropFirst(vorn.count))] = knoten }
            offen += knoten.children
        }
        return elemente
    }

    private func anzeige(_ e: [String: XCUIElementSnapshot]) -> Anzeige? {
        guard let runde = e["roundLabel"]?.label, let zaehler = e["exerciseCounter"].map({ zahlen($0.label) }), zaehler.count == 2 else { return nil }
        let art: Art = e["switchLabel"] != nil ? .wechsel : e["exerciseName"] != nil ? .arbeit : .pause
        return Anzeige(schritt: zaehler[0], gesamt: zaehler[1], runde: runde, art: art, uebung: e["exerciseName"]?.label,
                       reps: e["repsCount"].flatMap { zahlen($0.label).first }, seite: e["sideLabel"]?.label)
    }

    /// Protokolliert jede neue Anzeige und bestaetigt Wiederholungen mit „Fertig" (genau ein Tipp je Anzeige). Endet, wenn die
    /// Rundenzeile verschwindet oder `bis` zutrifft; steht eine Anzeige laenger als `stillstand`, scheitert der Test.
    private func beobachte(frist: TimeInterval, stillstand: TimeInterval, bis: (Anzeige) -> Bool = { _ in false }) -> [Eintrag] {
        let ende = Date().addingTimeInterval(frist)
        var protokoll: [Eintrag] = [], getippt = false
        while Date() < ende {
            let gelesen = Date()
            guard let elemente = trainingselemente() else { pause(0.2); continue }
            guard let jetzt = anzeige(elemente) else {
                if protokoll.isEmpty { pause(0.2); continue }
                return protokoll
            }
            if jetzt != protokoll.last?.anzeige {
                protokoll.append(Eintrag(anzeige: jetzt, ab: gelesen))
                getippt = false
                print("Kettenprobe Training, Anzeige \(protokoll.count): \(jetzt)")
                if bis(jetzt) { return protokoll }
            } else if let seit = protokoll.last?.ab, gelesen.timeIntervalSince(seit) > stillstand {
                XCTFail("Training steht seit \(Int(stillstand)) s still bei \(jetzt)")
                return protokoll
            }
            if jetzt.reps != nil, !getippt, elemente["doneButton"]?.isEnabled == true {
                training("doneButton").tap()
                getippt = true
            }
            pause(0.2)
        }
        XCTFail("Training nach \(Int(frist)) s nicht zu Ende: \(protokoll.map(\.anzeige))")
        return protokoll
    }

    // MARK: - Dienst

    private func einheiten() throws -> [KetteJson] { try gelesen("history")["sessions"] as? [KetteJson] ?? [] }

    // MARK: - AC-3: Lieferprobe

    /// Verhalten: Given angemeldet, When Claude „Kraft zu Hause" liefert, Then wartet die Lieferung, die Karte kommt erst mit dem
    /// Abholen und genau einmal, laesst sich starten und das Programm steht unter der Kennung des Dienstes in der Abschrift.
    func testAC03_KraftZuHauseKommtAnUndIstStartbar() throws {
        let paar = try KettenprobePaar("s1-kraft-zu-hause.json")
        let name = try paar.name()
        let vorher = try anmeldenUndKartenLesen()
        XCTAssertFalse(vorher.contains(name), "Karte steht schon vor der Lieferung da")

        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)

        pruefeProgramme(vorher + [name], "nach dem Abholen")
        try pruefeStart(paar)

        let gezeigt = try gelesen("show", ["id": bestellung.itemId])
        XCTAssertEqual(gezeigt["kind"] as? String, "program", "Abschrift der App: \(gezeigt)")
        XCTAssertEqual((gezeigt["item"] as? KetteJson)?["name"] as? String, name, "Abschrift der App: \(gezeigt)")
    }

    /// Startet das Programm, vergleicht die Rundenzeile mit dem ersten Schritt des Paars und schliesst es wieder.
    private func pruefeStart(_ paar: KettenprobePaar, file: StaticString = #filePath, line: UInt = #line) throws {
        starteTraining(try paar.name(), file: file, line: line)
        let erste = try XCTUnwrap(try sollfolge(paar.input).first)
        let runde = try XCTUnwrap(currentLabel(training("roundLabel")), file: file, line: line)
        XCTAssertTrue(runde.contains(erste.teil ?? runde) && runde.hasSuffix("\(erste.runde) / \(erste.runden)"), "Rundenzeile: \(runde)",
                      file: file, line: line)
        schliesse(try paar.name())
    }

    // MARK: - AC-11: eigene Uebung

    /// Verhalten: Given „Schultern kurz" verweist auf eine Uebung, die der Dienst nicht kennt, Then lehnt er mit Feldpfad und Ausweg ab
    /// und nichts wartet; When Claude erst die Uebung, dann das Programm mit ihrer vergebenen Kennung liefert und beides in einem
    /// Durchgang ankommt, Then laeuft die Uebung unter ihrem Namen, die Einheit steht im Rueckblick, das Blatt zeigt die Wirkung.
    func testAC11_EigeneUebungLaeuftImProgramm() throws {
        let uebung = try KettenprobePaar("zusatz-s1-uebung-wandengel.json"), programm = try KettenprobePaar("zusatz-s1-programm-eigene-uebung.json")
        let name = try programm.name()
        let wirkung = try XCTUnwrap(uebung.input["effect"] as? String, "Paar ohne effect")
        var eingabe = programm.input
        var schritte = try XCTUnwrap(eingabe["steps"] as? [KetteJson])
        XCTAssertEqual(schritte[0]["exerciseId"] as? String, uebung.festeKennung, "Programm-Paar verweist nicht auf das Uebungs-Paar")
        let vorher = try anmeldenUndKartenLesen()

        let abgelehnt = try werkzeug(programm.tool, eingabe)
        XCTAssertTrue(abgelehnt.isError, "Dienst nimmt eine unbekannte Uebung an: \(abgelehnt.text)")
        XCTAssertTrue(abgelehnt.text.contains("steps[0].exerciseId"), "Ablehnung nennt den Feldpfad nicht: \(abgelehnt.text)")
        let ausweg = abgelehnt.text.components(separatedBy: "Ausweg:").dropFirst().first?.trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertFalse((ausweg ?? "").isEmpty, "Ablehnung nennt keinen Ausweg: \(abgelehnt.text)")
        XCTAssertEqual((try gelesen("delivery_status")["deliveries"] as? [KetteJson])?.count, 0, "Abgelehntes darf nicht bereitliegen")

        let ersteLieferung = try liefere(uebung)
        schritte[0]["exerciseId"] = ersteLieferung.itemId  // einzige Aenderung: die vom Dienst vergebene Kennung
        eingabe["steps"] = schritte
        let zweiteLieferung = try bestelle(programm.tool, eingabe)
        try pruefeWartet(ersteLieferung.deliveryId)
        try holeAb(zweiteLieferung.deliveryId)
        try warteAufAngenommen(ersteLieferung.deliveryId)

        pruefeProgramme(vorher + [name], "nach dem Abholen")
        let gespielt = spieleKurzes(name)
        XCTAssertEqual(gespielt.uebung, try uebung.name(), "Name der eigenen Uebung im Training")

        try holeAb()
        let gefunden = try einheiten()
        XCTAssertEqual(gefunden.count, gespielt.starts, "Rueckblick soll je Start eine Einheit zeigen: \(gefunden)")
        for einheit in gefunden { pruefeEinheit(einheit, bestellung: zweiteLieferung, name: name) }

        oeffneUebungsblatt(name)
        XCTAssertEqual(currentLabel(app.meditationElement("exerciseDetail.effect")), wirkung, "Wirkung im Uebungs-Blatt")
    }

    /// Oeffnet ueber das Info-Blatt der Karte das Blatt der ersten Uebung.
    private func oeffneUebungsblatt(_ programm: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneProgramme(file: file, line: line)
        XCTAssertTrue(scrollTo(karte(programm, "info")), "Info-Knopf der Karte fehlt", file: file, line: line)
        karte(programm, "info").tap()
        let knopf = app.meditationElement("workout.programInfo.exerciseInfo.0")
        XCTAssertTrue(wartetAntippbar(knopf, timeout: 15), "Info-Knopf des ersten Schritts fehlt", file: file, line: line)
        knopf.tap()
        XCTAssertTrue(app.meditationElement("exerciseDetail.effect").waitForExistence(timeout: 15), "Uebungs-Blatt oeffnet nicht",
                      file: file, line: line)
    }

    private func pruefeEinheit(_ einheit: KetteJson, bestellung: Bestellung, name: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(einheit["kind"] as? String, "workout", "\(einheit)", file: file, line: line)
        XCTAssertEqual(einheit["programId"] as? String, bestellung.itemId, "Einheit traegt nicht die Kennung des Dienstes", file: file, line: line)
        XCTAssertEqual(einheit["programName"] as? String, name, "\(einheit)", file: file, line: line)
        XCTAssertEqual(einheit["completed"] as? Bool, true, "Einheit gilt als abgebrochen", file: file, line: line)
    }

    // MARK: - AC-14: Aendern und Zuruecknehmen

    /// Laenge des ersten Schritts, gemessen in Runde 2: Dort sind Anfang und Ende zu sehen, in Runde 1 kann die Health-Abfrage den
    /// Anfang verdecken.
    private func gemesseneSekundenErsterSchritt(_ programm: KetteJson) throws -> TimeInterval {
        let folge = try sollfolge(programm)
        let runde1 = folge.filter { $0.runde == 1 }.compactMap(\.sekunden), runden = try XCTUnwrap(folge.first).runden
        XCTAssertEqual(try XCTUnwrap(programm["steps"] as? [KetteJson]).count, 2, "Paar soll zwei Schritte haben")
        let gesehen = beobachte(frist: TimeInterval(2 * runde1.reduce(0, +) + 60), stillstand: TimeInterval((runde1.max() ?? 0) + 30)) {
            $0.art == .pause && $0.schritt == 1 && $0.runde.hasSuffix("2 / \(runden)")
        }
        let letzte = gesehen.suffix(3)
        XCTAssertEqual(letzte.map(\.anzeige.art), [.pause, .arbeit, .pause], "Uebergang in Runde 2 nicht gesehen: \(gesehen.map(\.anzeige))")
        XCTAssertEqual(letzte.map(\.anzeige.schritt), [2, 1, 1], "Uebergang in Runde 2 nicht gesehen: \(gesehen.map(\.anzeige))")
        return gesehen[gesehen.count - 1].ab.timeIntervalSince(gesehen[gesehen.count - 2].ab)
    }

    private func ersteSekunden(_ programm: KetteJson) throws -> Int {
        try XCTUnwrap((programm["steps"] as? [KetteJson])?.first?["workSeconds"] as? Int, "Erster Schritt ohne workSeconds")
    }

    /// Verhalten: Given „Tabata klassisch" ist da, When Claude aendert und danach zuruecknimmt, Then zeigt die App nach dem jeweils
    /// naechsten Abholen genau eine Karte mit neuem Symbol und dem laengeren ersten Schritt bzw. keine mehr; die uebrigen bleiben.
    func testAC14_AendernUndZuruecknehmen() throws {
        let paar = try KettenprobePaar("zusatz-s1-tabata-klassisch.json")
        let name = try paar.name()
        var aenderung = try paar.eingabe("update")
        let felder = try XCTUnwrap(aenderung["fields"] as? KetteJson, "update.input.fields fehlt")
        let neuerName = try XCTUnwrap(felder["name"] as? String)
        let symbol = try XCTUnwrap(paar.input["symbol"] as? String), neuesSymbol = try XCTUnwrap(felder["symbol"] as? String)
        let alt = try ersteSekunden(paar.input), neu = try ersteSekunden(felder), spielraum = 4
        XCTAssertNotEqual(symbol, neuesSymbol, "update soll das Symbol aendern")
        XCTAssertGreaterThan(abs(alt - neu), 2 * spielraum, "update aendert den ersten Schritt zu wenig, um es zu messen")

        let vorher = try anmeldenUndKartenLesen()
        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)
        pruefeProgramme(vorher + [name], "nach der Lieferung")
        XCTAssertEqual(currentLabel(karte(name, "symbol")), symbol)
        app.terminate()

        aenderung["itemId"] = bestellung.itemId  // einzige Ergaenzung: die vom Dienst vergebene Kennung
        let zweite = try bestelle("item_update", aenderung)
        XCTAssertEqual(zweite.itemId, bestellung.itemId)
        try holeAb(zweite.deliveryId)
        pruefeProgramme(vorher + [neuerName], "nach der Aenderung")
        XCTAssertEqual(currentLabel(karte(neuerName, "symbol")), neuesSymbol, "Symbol nach der Aenderung")
        starteTraining(neuerName)
        let gemessen = try gemesseneSekundenErsterSchritt(felder)
        XCTAssertEqual(gemessen, TimeInterval(neu), accuracy: TimeInterval(spielraum), "Erster Schritt soll \(neu) s dauern (vorher \(alt) s)")
        schliesse(neuerName)
        app.terminate()

        var ruecknahme = try paar.eingabe("withdraw")
        ruecknahme["itemId"] = bestellung.itemId
        let dritte = try XCTUnwrap(try gelesen("item_withdraw", ruecknahme)["deliveryId"] as? String, "item_withdraw ohne deliveryId")
        try pruefeWartet(dritte)
        try holeAb(dritte)
        pruefeProgramme(vorher, "nach der Ruecknahme")
    }

    // MARK: - AC-15, AC-22: bis zum Ende, Neustart, Rueckblick

    /// Verhalten: „Kraft zu Hause" laeuft ungekuerzt durch alle Teile, Runden, Wiederholungen und Seiten und schliesst sich von selbst;
    /// nach dem Neustart ist die Karte noch da, und Claude sieht genau eine beendete Einheit im Rueckblick.
    func testAC15_22_BisZumEndeNeustartUndRueckblick() throws {
        let paar = try KettenprobePaar("s1-kraft-zu-hause.json")
        let name = try paar.name(), folge = try sollfolge(paar.input)
        let mindestens = folge.compactMap(\.sekunden).reduce(0, +), laengste = folge.compactMap(\.sekunden).max() ?? 0
        XCTAssertEqual(Set(folge.compactMap(\.teil)).count, 3, "Paar soll drei Teile haben")
        XCTAssertTrue(folge.contains { $0.art == .wechsel }, "Paar soll einen beidseitigen Schritt haben")

        let vorher = try anmeldenUndKartenLesen()
        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)
        XCTAssertEqual(try einheiten().count, 0, "Vor dem Training darf der Rueckblick leer sein")
        pruefeProgramme(vorher + [name], "nach dem Abholen")

        let beginn = Date()
        starteTraining(name)
        // Zuschlag je Anzeige ohne Zeitangabe im Paar (Tipp auf „Fertig", Seitenwechsel).
        let frist = mindestens + 15 * folge.filter { $0.sekunden == nil }.count + 60
        let gesehen = beobachte(frist: TimeInterval(frist), stillstand: TimeInterval(laengste + 30))
        let vergangen = Date().timeIntervalSince(beginn)
        warteBisGeschlossen(name)
        bild("Kraft zu Hause: nach dem Ende von selbst geschlossen")
        vergleiche(gesehen, folge)

        try holeAb()
        pruefeProgramme(vorher + [name], "nach dem Neustart")
        XCTAssertTrue(scrollTo(karte(name, "start")), "Karte nach dem Neustart nicht bedienbar")
        bild("Kraft zu Hause: Karte nach dem Neustart")
        let gefunden = try einheiten()
        XCTAssertEqual(gefunden.count, 1, "Rueckblick soll genau eine Einheit zeigen: \(gefunden)")
        let einheit = try XCTUnwrap(gefunden.first)
        pruefeEinheit(einheit, bestellung: bestellung, name: name)
        let sekunden = try XCTUnwrap(einheit["durationSeconds"] as? Int)
        XCTAssertGreaterThanOrEqual(sekunden, mindestens, "Dauer unter der Summe der Zeitschritte und Pausen")
        XCTAssertLessThanOrEqual(TimeInterval(sekunden), vergangen + 1, "Dauer laenger als das beobachtete Training")
    }

    // MARK: - AC-16: aeltere App

    /// Verhalten: Given die App meldet Fassung 1, Then bekommt sie nur das Programm ohne neue Angaben; Programme mit Teilen,
    /// Wiederholungen und Seitenwechsel warten mit Hinweis. Mit der neuen Fassung kommen alle an und laufen.
    func testAC16_AeltereAppLaesstNeueProgrammeWarten() throws {
        let alt = try KettenprobePaar("zusatz-s1-tabata-klassisch.json")
        let neue = try ["s1-kraft-zu-hause.json", "zusatz-s1-huefte-oeffnen.json"].map { try KettenprobePaar($0) }
        XCTAssertNotNil(neue[0].input["parts"], "Paar soll Teile haben")
        let folge = try sollfolge(neue[0].input)
        XCTAssertTrue(folge.contains { $0.reps != nil } && folge.contains { $0.art == .wechsel }, "Paar soll Wiederholungen und Seitenwechsel haben")
        try anmelden(fassungen: "1")
        try holeAb(fassungen: "1")
        let vorher = oeffneProgramme()
        app.terminate()
        let wartende = try neue.map { try liefere($0) }
        let altB = try liefere(alt)

        try holeAb(fassungen: "1")
        try warteAufAngenommen(altB.deliveryId)
        pruefeProgramme(vorher + [try alt.name()], "in der aelteren App")
        bild("Aeltere App: nur das Programm ohne neue Angaben")
        try pruefeStart(alt)
        for (paar, b) in zip(neue, wartende) {
            let eintrag = try lieferstatus(b.deliveryId)
            XCTAssertEqual(eintrag["state"] as? String, "waiting", "\(paar.datei): aeltere App darf sie nicht bekommen")
            XCTAssertTrue((eintrag["note"] as? String ?? "").contains("Fassung 2"), "\(paar.datei): Hinweis fehlt: \(eintrag)")
        }

        try holeAb()
        for (paar, b) in zip(neue, wartende) {
            try warteAufAngenommen(b.deliveryId)
            XCTAssertNil(try lieferstatus(b.deliveryId)["note"], "\(paar.datei): angenommene Lieferung braucht keinen Hinweis")
        }
        pruefeProgramme(vorher + (try ([alt] + neue).map { try $0.name() }), "in der neuen App")
        for paar in neue { XCTAssertTrue(sichtbar(karte(try paar.name(), "start")), "\(paar.datei): nicht zu sehen") }
        bild("Neue App: alle Programme")
        try pruefeStart(neue[0])
    }

    // MARK: - N5: Uebungsfelder und Hinweis

    /// Verhalten: Given Claude liefert eine Uebung mit englischem Namen, Kategorie, Anleitung und Notizen und ein Programm mit Hinweis je
    /// Schritt, das sie als ersten Schritt nennt, Then zeigt das Training ihren Namen in der Sprache des Simulators und den Hinweis,
    /// und das Uebungs-Blatt zeigt Kategorie, Wirkung, Anleitung und Notizen.
    func testN5_UebungsfelderUndHinweisSindSichtbar() throws {
        let uebung = try KettenprobePaar("zusatz-s1-uebung-wandengel.json"), programm = try KettenprobePaar("zusatz-s1-physio-ruecken.json")
        let felder = try uebung.eingabe(mit: ["name-en", "notizen"]), name = try programm.name()
        var eingabe = programm.input
        var teile = try XCTUnwrap(eingabe["parts"] as? [KetteJson]), schritte = try XCTUnwrap(teile[0]["steps"] as? [KetteJson])
        let hinweise = schritte.compactMap { $0["hint"] as? String }, reps = try XCTUnwrap(schritte[0]["reps"] as? Int)
        XCTAssertEqual(Set(hinweise).count, 2, "Die ersten beiden Schritte sollen verschiedene Hinweise tragen")
        try anmelden()
        let uebungB = try bestelle(uebung.tool, felder)
        schritte[0]["exerciseId"] = uebungB.itemId  // einzige Aenderung: die vom Dienst vergebene Kennung
        teile[0]["steps"] = schritte
        eingabe["parts"] = teile
        let programmB = try bestelle(programm.tool, eingabe)
        try holeAb()
        for b in [uebungB, programmB] { try warteAufAngenommen(b.deliveryId) }

        oeffneProgramme()
        starteTraining(name)  // der erste Schritt zaehlt Wiederholungen und wartet auf „Fertig", nichts laeuft weg
        let nameFeld = UITestCatalog.language == "en" ? "nameEn" : "name"
        XCTAssertEqual(currentLabel(training("exerciseName")), try XCTUnwrap(felder[nameFeld] as? String), "Name im Training (\(nameFeld))")
        XCTAssertEqual(currentLabel(training("hint")), hinweise[0], "Hinweis im ersten Schritt")
        XCTAssertEqual(currentLabel(training("repsCount")).map(zahlen)?.first, reps, "Wiederholungen")
        bild("Training: Name und Hinweis")
        training("doneButton").tap()
        let pause = try XCTUnwrap(schritte[0]["restSeconds"] as? Int)
        _ = measure(timeout: TimeInterval(pause + 15)) { currentLabel(training("hint")) == hinweise[1] }
        XCTAssertEqual(currentLabel(training("hint")), hinweise[1], "Hinweis im zweiten Schritt")
        schliesse(name)

        oeffneUebungsblatt(name)
        let kategorien = try gelesen("forms", ["kind": "exercise"])["categories"] as? [KetteJson] ?? []
        let kategorie = try XCTUnwrap(kategorien.first { $0["id"] as? String == felder["category"] as? String }?["name"] as? String)
        XCTAssertEqual(currentLabel(app.meditationElement("exerciseDetail.category")), kategorie, "Kategorie im Uebungs-Blatt")
        for feld in ["effect", "instructions", "notes"] {
            XCTAssertEqual(currentLabel(app.meditationElement("exerciseDetail.\(feld)")), try XCTUnwrap(felder[feld] as? String), feld)
        }
        bild("Uebungs-Blatt mit Kategorie, Anleitung und Notizen")
    }
}
