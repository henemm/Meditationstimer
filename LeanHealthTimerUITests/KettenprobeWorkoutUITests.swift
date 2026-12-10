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

    private func training(_ teil: String) -> XCUIElement { app.meditationElement("workout.training.\(teil)") }

    private func zahlen(_ text: String) -> [Int] { text.split { !$0.isASCII || !$0.isNumber }.compactMap { Int($0) } }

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

    /// Wartet, bis das Training zu und die Karte wieder bedienbar ist. Quittiert nur, was nach dem Ende kommt (Hinweis „nicht in
    /// Health gespeichert" oder Anstrengungsblatt), und tippt nie auf „Schliessen".
    private func warteBisGeschlossen(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let ueberspringen = app.meditationElement("workout.effort.skip"), start = karte(name, "start")
        let ende = Date().addingTimeInterval(60)
        while Date() < ende {
            if !training("close").exists, start.exists, start.isHittable { return }
            if ueberspringen.exists, ueberspringen.isHittable { ueberspringen.tap() } else { app.acknowledgeWriteFailedAlertIfAny() }
        }
        XCTFail("Training schliesst sich nach dem Ende nicht", file: file, line: line)
    }

    private func schliesse(_ name: String) {
        training("close").tap()
        warteBisGeschlossen(name)
    }

    private func bild(_ name: String) {
        let anhang = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        anhang.name = name
        anhang.lifetime = .keepAlways
        add(anhang)
    }

    // MARK: - Karten

    private func karte(_ name: String, _ teil: String) -> XCUIElement { app.meditationElement("workout.programRow.\(name).\(teil)") }

    /// Namen aller Programmkarten (auch der nicht sichtbaren; die Liste ist nicht verzoegert aufgebaut).
    private func kartenNamen() -> [String] {
        let vorn = "workout.programRow.", hinten = ".start"
        return app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", vorn, hinten))
            .allElementsBoundByIndex.map { String($0.identifier.dropFirst(vorn.count).dropLast(hinten.count)) }.sorted()
    }

    /// Oeffnet den Workout-Reiter und gibt die Namen der Karten zurueck.
    @discardableResult
    private func oeffneProgramme(file: StaticString = #filePath, line: UInt = #line) -> [String] {
        app.tabBars.buttons.element(boundBy: 1).tap()
        XCTAssertNotNil(measure(timeout: 20) { !kartenNamen().isEmpty }, "Keine Programmkarte sichtbar", file: file, line: line)
        return kartenNamen()
    }

    private func pruefeKarten(_ erwartet: [String], _ wann: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneProgramme(file: file, line: line)
        _ = measure(timeout: 15) { kartenNamen() == erwartet.sorted() }
        XCTAssertEqual(kartenNamen(), erwartet.sorted(), "Programmkarten \(wann)", file: file, line: line)
    }

    private func tippeStart(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let start = karte(name, "start")
        XCTAssertTrue(scrollTo(start), "Karte '\(name)' laesst sich nicht starten", file: file, line: line)
        start.tap()
        app.handleProgramStartHealthPrompts()
    }

    private func starteTraining(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        tippeStart(name, file: file, line: line)
        app.dismissHealthSheetIfAny(until: training("roundLabel"))
        XCTAssertTrue(training("roundLabel").waitForExistence(timeout: 60), "Training startet nicht", file: file, line: line)
    }

    // MARK: - Dienst

    /// Anmelden und einmal abholen; gibt die Karten ohne jede Lieferung zurueck und laesst die App beendet.
    private func anmeldenUndKartenLesen() throws -> [String] {
        try anmelden()
        try holeAb()
        let namen = oeffneProgramme()
        app.terminate()
        return namen
    }

    private func einheiten() throws -> [KetteJson] { try gelesen("history")["sessions"] as? [KetteJson] ?? [] }

    /// Werkzeugaufruf bei beendeter App mit ergaenzter Kennung; gibt Liefer- und Inhaltskennung zurueck.
    private func bestelle(_ werkzeug: String, _ eingabe: KetteJson) throws -> Bestellung {
        XCTAssertEqual(app.state, .notRunning, "App muss beim Werkzeugaufruf beendet sein")
        let daten = try gelesen(werkzeug, eingabe)
        let bestellung = Bestellung(deliveryId: try XCTUnwrap(daten["deliveryId"] as? String, "\(werkzeug) ohne deliveryId: \(daten)"),
                                    itemId: try XCTUnwrap(daten["itemId"] as? String, "\(werkzeug) ohne itemId: \(daten)"))
        try pruefeWartet(bestellung.deliveryId)
        return bestellung
    }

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

        pruefeKarten(vorher + [name], "nach dem Abholen")
        starteTraining(name)
        let erste = try XCTUnwrap(try sollfolge(paar.input).first)
        let runde = try XCTUnwrap(currentLabel(training("roundLabel")))
        XCTAssertTrue(runde.contains(erste.teil ?? "-") && runde.hasSuffix("\(erste.runde) / \(erste.runden)"), "Rundenzeile: \(runde)")
        schliesse(name)

        let gezeigt = try gelesen("show", ["id": bestellung.itemId])
        XCTAssertEqual(gezeigt["kind"] as? String, "program", "Abschrift der App: \(gezeigt)")
        XCTAssertEqual((gezeigt["item"] as? KetteJson)?["name"] as? String, name, "Abschrift der App: \(gezeigt)")
    }

    // MARK: - AC-11: eigene Uebung

    /// Spielt das nur Sekunden lange Programm und liest den Namen der laufenden Uebung. Beim ersten Start kann die Health-Abfrage den
    /// ganzen Durchgang verdecken; dann folgt genau ein zweiter. Gibt die Zahl der Starts zurueck, jeder zaehlt im Rueckblick.
    private func spieleKurzes(_ name: String) -> (starts: Int, uebung: String?) {
        func gezeigteUebung(_ timeout: TimeInterval) -> String? {
            var text: String?
            _ = measure(timeout: timeout) { text = currentLabel(training("exerciseName")); return text != nil }
            return text
        }
        for start in 1...2 {
            tippeStart(name)
            var uebung = gezeigteUebung(5)
            if uebung == nil {
                app.dismissHealthSheetIfAny(until: training("roundLabel"))
                uebung = gezeigteUebung(2)
            }
            warteBisGeschlossen(name)
            print("Kettenprobe '\(name)', Start \(start): Uebung \(uebung ?? "nicht gesehen")")
            if uebung != nil { return (start, uebung) }
        }
        return (2, nil)
    }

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

        pruefeKarten(vorher + [name], "nach dem Abholen")
        let gespielt = spieleKurzes(name)
        XCTAssertEqual(gespielt.uebung, try uebung.name(), "Name der eigenen Uebung im Training")

        try holeAb()
        let gefunden = try einheiten()
        XCTAssertEqual(gefunden.count, gespielt.starts, "Rueckblick soll je Start eine Einheit zeigen: \(gefunden)")
        for einheit in gefunden { pruefeEinheit(einheit, bestellung: zweiteLieferung, name: name) }

        oeffneProgramme()
        XCTAssertTrue(scrollTo(karte(name, "info")), "Info-Knopf der Karte fehlt")
        karte(name, "info").tap()
        let knopf = app.meditationElement("workout.programInfo.exerciseInfo.0")
        XCTAssertTrue(wartetAntippbar(knopf, timeout: 15), "Info-Knopf des ersten Schritts fehlt")
        knopf.tap()
        let text = app.meditationElement("exerciseDetail.effect")
        XCTAssertTrue(text.waitForExistence(timeout: 15), "Uebungs-Blatt oeffnet nicht")
        XCTAssertEqual(currentLabel(text), wirkung, "Wirkung im Uebungs-Blatt")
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
        pruefeKarten(vorher + [name], "nach der Lieferung")
        XCTAssertEqual(currentLabel(karte(name, "symbol")), symbol)
        app.terminate()

        aenderung["itemId"] = bestellung.itemId  // einzige Ergaenzung: die vom Dienst vergebene Kennung
        let zweite = try bestelle("item_update", aenderung)
        XCTAssertEqual(zweite.itemId, bestellung.itemId)
        try holeAb(zweite.deliveryId)
        pruefeKarten(vorher + [neuerName], "nach der Aenderung")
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
        pruefeKarten(vorher, "nach der Ruecknahme")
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
        pruefeKarten(vorher + [name], "nach dem Abholen")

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
        pruefeKarten(vorher + [name], "nach dem Neustart")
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
}
