//
//  KettenprobeErinnerungenHilfe.swift
//  LeanHealthTimerUITests
//
//  #262 (S13 Schnitt 4, Teil von #230). Gemeinsame Helfer der Klassen `KettenprobeErinnerungenUITests` und `KettenprobePaareUITests`:
//  Inhalte und Erinnerungen aus den Paaren liefern, beim System angemeldete Mitteilungen lesen, den Rahmen am Ziel pruefen.
//

import XCTest

/// Eine beim System angemeldete Mitteilung, wie `reminder.diag.pending` sie nennt (Zeilenform in CLAUDE.md).
struct KettenprobeAnmeldung {
    /// `woche`: 1 = naechste Ausloesung des Wochentags, k = Stufe der Leiter (`<wochentag>+w<k>`).
    let itemId: String, wochentag: String, woche: Int, uhrzeit: String, text: String, ziel: String
    let naechste: Date?

    init?(_ zeile: String) {
        let felder = zeile.components(separatedBy: " | ")
        guard felder.count >= 4 else { return nil }
        func angabe(_ vorn: String) -> String? { felder.dropFirst(4).first { $0.hasPrefix(vorn) }.map { String($0.dropFirst(vorn.count)) } }
        let tag = felder[1].components(separatedBy: "+w")
        itemId = felder[0]
        wochentag = tag[0]
        woche = tag.count > 1 ? Int(tag[1]) ?? 0 : 1
        uhrzeit = felder[2]
        text = felder[3]
        ziel = angabe("target=") ?? ""
        naechste = angabe("next=").flatMap { ISO8601DateFormatter().date(from: $0) }
    }
}

/// Eine gelieferte Erinnerung samt dem Inhalt, auf den sie zeigt.
struct KettenprobeErinnerung {
    let paar: KettenprobePaar, eingabe: KetteJson
    let bestellung: KettenprobeUITestCase.Bestellung
    /// nil bei einer Erinnerung ohne Zielkennung.
    let inhalt: KettenprobeUITestCase.Bestellung?
    /// #342: Zahl der Plantage, wenn das Ziel ein Stufenplan ist (je Plantag eine Mitteilung); sonst nil.
    var planTage: Int? = nil

    /// Ziel, das die App beim System anmelden soll; eine Meditation ist dort wie jede Atemuebung `breath`.
    func ziel() throws -> String {
        // #342: Erinnerung ohne Ziel meldet die App beim System ohne Ziel (leeres Feld in der Liste).
        if eingabe["target"] == nil { return "" }
        let art = try XCTUnwrap((eingabe["target"] as? KetteJson)?["type"] as? String, "\(paar.datei): target.type fehlt")
        guard let inhalt else { return art }
        return (art == "meditation" ? "breath" : art) + ":" + inhalt.itemId
    }
}

// MARK: - Liefern

extension KettenprobeUITestCase {
    static let erinnerungsArgumente = ["uitest-notifications-diag", "uitest-reminders-list", "-smartRemindersEnabled", "YES"]

    /// Alle Paare des Verzeichnisses, zur Laufzeit gelesen.
    static func allePaare() throws -> [KettenprobePaar] { try paarDateien().map { try KettenprobePaar($0) } }

    static func paarDateien() -> [String] {
        let namen = (try? FileManager.default.contentsOfDirectory(atPath: ChainDelivery.directory().path)) ?? []
        return namen.filter { $0.hasSuffix(".json") }.sorted()
    }

    /// Wechselt mitten im Test auf ein frisches Konto: App beenden und den Aufbau wiederholen. Die naechste Anmeldung beginnt leer.
    func neuesKonto() throws {
        if app.state != .notRunning { app.terminate() }
        let vorher = konto
        try setUpWithError()
        XCTAssertNotEqual(konto, vorher, "Der Pruefdienst vergibt kein neues Konto")
    }

    /// Inhalt, auf den das Erinnerungs-Paar zeigt: das eigene Paar gleichen Namens, sonst (nur Atem) genau die Felder aus dem
    /// Erinnerungs-Paar. `why` verlangt das Werkzeug; es steht dort am Aufruf, nicht am Eintrag.
    func inhalt(zu erinnerung: KettenprobePaar) throws -> (werkzeug: String, eingabe: KetteJson) {
        let kennung = try XCTUnwrap((erinnerung.input["target"] as? KetteJson)?["itemId"] as? String, "\(erinnerung.datei): Ziel ohne itemId")
        if let plan = try stufenplanInhalt(zu: erinnerung, kennung: kennung) { return plan }
        let lieferung = KetteMeditationBasis.pairObject(erinnerung.datei)?["delivery"] as? KetteJson
        let eintraege = lieferung?["items"] as? [KetteJson] ?? []
        var eintrag = try XCTUnwrap(eintraege.first { $0["itemId"] as? String == kennung }, "\(erinnerung.datei): Ziel \(kennung) fehlt in delivery")
        let art = eintrag["kind"] as? String ?? "", name = try XCTUnwrap(eintrag["name"] as? String)
        if let paar = try Self.allePaare().first(where: { $0.tool == "\(art)_create" && $0.input["name"] as? String == name }) {
            return (paar.tool, paar.input)
        }
        XCTAssertEqual(art, "breath", "\(erinnerung.datei): Ziel '\(name)' hat kein eigenes Paar")
        for feld in ["kind", "itemId", "revision"] { eintrag[feld] = nil }
        eintrag["why"] = erinnerung.input["why"]
        return ("breath_create", eintrag)
    }

    /// #342: Ziel ist ein Stufenplan (Art `challenge`): Eingabe fuer `challenge_create` aus dem Plan des Paars (Start morgen), sonst nil.
    private func stufenplanInhalt(zu erinnerung: KettenprobePaar, kennung: String) throws -> (werkzeug: String, eingabe: KetteJson)? {
        let lieferung = KetteMeditationBasis.pairObject(erinnerung.datei)?["delivery"] as? KetteJson
        let eintraege = lieferung?["items"] as? [KetteJson] ?? []
        guard var plan = eintraege.first(where: { $0["itemId"] as? String == kennung && $0["kind"] as? String == "challenge" }) else { return nil }
        for feld in ["kind", "itemId", "revision"] { plan[feld] = nil }
        plan["why"] = erinnerung.input["why"]
        let morgen = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: stichtag))!
        let c = Calendar.current.dateComponents([.year, .month, .day], from: morgen)
        plan["startDate"] = String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
        return ("challenge_create", plan)
    }

    /// Name oder Titel des Inhalts (Plaene heissen `title`).
    private func bezeichnung(_ eingabe: KetteJson) throws -> String {
        try XCTUnwrap((eingabe["name"] ?? eingabe["title"]) as? String, "Inhalt ohne name und title")
    }

    /// Liefert zu jedem Paar erst den Inhalt (jeden nur einmal), dann die Erinnerung mit dessen vergebener Kennung. `aendern` setzt
    /// weitere Felder, die der Test nennt (Uhrzeit, Tage).
    func liefereErinnerungen(_ paare: [KettenprobePaar], aendern: KetteJson = [:]) throws -> [KettenprobeErinnerung] {
        var inhalte: [String: Bestellung] = [:]
        for paar in paare where paar.input["target"] != nil {
            let (werkzeug, eingabe) = try inhalt(zu: paar), name = try bezeichnung(eingabe)
            if inhalte[name] == nil { inhalte[name] = try bestelle(werkzeug, eingabe) }
        }
        return try paare.map { paar in
            // #342: Erinnerung ohne Ziel hat keinen Inhalt; Erinnerung auf einen Stufenplan merkt dessen Plantage.
            guard paar.input["target"] != nil else {
                let felder = paar.input.merging(aendern) { $1 }
                return KettenprobeErinnerung(paar: paar, eingabe: felder, bestellung: try bestelle(paar.tool, felder), inhalt: nil)
            }
            let (werkzeug, plan) = try inhalt(zu: paar)
            var e = try liefereErinnerung(paar, an: try XCTUnwrap(inhalte[try bezeichnung(plan)]), aendern: aendern)
            if werkzeug == "challenge_create" { e.planTage = try stufen(plan).reduce(0) { $0 + ($1["days"] as? Int ?? 0) } }
            return e
        }
    }

    func liefereErinnerung(_ paar: KettenprobePaar, an inhalt: Bestellung, aendern: KetteJson = [:]) throws -> KettenprobeErinnerung {
        let felder = try eingabe(paar, ziel: inhalt).merging(aendern) { $1 }
        return KettenprobeErinnerung(paar: paar, eingabe: felder, bestellung: try bestelle(paar.tool, felder), inhalt: inhalt)
    }

    /// Holt ab und wartet, bis die App alles angenommen hat.
    func holeAb(alle bestellungen: [Bestellung], fassungen: String = "1,2", file: StaticString = #filePath, line: UInt = #line) throws {
        try holeAb(fassungen: fassungen, file: file, line: line)
        for b in bestellungen { try warteAufAngenommen(b.deliveryId, file: file, line: line) }
    }
}

// MARK: - Mitteilungen des Systems

extension KettenprobeUITestCase {
    static let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    /// Erlaubt Mitteilungen im Fenster des Systems (zweiter Knopf, in jeder Sprache); ist es schon erlaubt, kommt kein Fenster. Eigener
    /// Start, weil ein Tipp in die App das Fenster sonst von selbst ablehnte.
    func erlaubeMitteilungen() {
        app.launchArguments = ["enable-testing", "uitest-notifications-diag"]
        app.launchEnvironment = [:]
        app.launch()
        let fenster = Self.springboard.alerts.firstMatch
        if fenster.waitForExistence(timeout: 8) {
            XCTAssertEqual(fenster.buttons.count, 2, "Unerwartetes Systemfenster: \(fenster.label)")
            fenster.buttons.element(boundBy: 1).tap()
            XCTAssertTrue(waitUntilGone(fenster, timeout: 10), "Fenster fuer Mitteilungen schliesst nicht")
        }
        app.terminate()
    }

    /// Oeffnet die Erinnerungen und wartet auf die Liste der angemeldeten Mitteilungen.
    func oeffneAnmeldungen(file: StaticString = #filePath, line: UInt = #line) {
        oeffneReiter(0, file: file, line: line)
        oeffneErinnerungen(file: file, line: line)
        XCTAssertTrue(app.meditationElement("reminder.diag.pending").waitForExistence(timeout: 15), "Liste der angemeldeten Mitteilungen fehlt",
                      file: file, line: line)
    }

    /// Liest den Wert am Element selbst: ein Schnappschuss (`wert`) kuerzt lange Werte mitten in der Zeile.
    func anmeldungen() -> [KettenprobeAnmeldung] {
        let liste = app.meditationElement("reminder.diag.pending").value as? String ?? ""
        return liste.components(separatedBy: "\n").compactMap(KettenprobeAnmeldung.init)
    }

    /// Je Wochentag des Paars ist genau eine Mitteilung angemeldet, mit Uhrzeit, Text und Ziel; `erledigt`: die von heute erst wieder in
    /// einer Woche, die der anderen Tage wie geplant. Die Liste muss offen sein.
    func pruefeAnmeldung(_ e: KettenprobeErinnerung, erledigt: Bool = false, _ wann: String,
                         file: StaticString = #filePath, line: UInt = #line) throws {
        let tage = try XCTUnwrap(e.eingabe["weekdays"] as? [String]), uhrzeit = try XCTUnwrap(e.eingabe["time"] as? String)
        let text = try XCTUnwrap(e.eingabe["message"] as? String), ziel = try e.ziel()
        if let planTage = e.planTage {
            // Stufenplan: je Plantag eine Einmal-Mitteilung statt je Wochentag eine woechentliche (Spec #342-2).
            func plan() -> [KettenprobeAnmeldung] { anmeldungen().filter { $0.itemId == e.bestellung.itemId } }
            _ = measure(timeout: 20) { plan().count == planTage }
            XCTAssertEqual(plan().count, planTage, "\(e.paar.datei): je Plantag eine Mitteilung \(wann): \(plan())", file: file, line: line)
            XCTAssertTrue(plan().allSatisfy { $0.ziel == ziel && $0.uhrzeit == uhrzeit && $0.text == text },
                          "\(e.paar.datei): Ziel, Uhrzeit und Text \(wann): \(plan())", file: file, line: line)
            return
        }
        let soll = try tage.sorted().map { "\($0) \(uhrzeit) \(text) \(ziel) \(try naechste($0, uhrzeit, erledigt: erledigt))" }
        func ist() -> [String] {
            anmeldungen().filter { $0.itemId == e.bestellung.itemId && $0.woche == 1 }.sorted { $0.wochentag < $1.wochentag }
                .map { "\($0.wochentag) \($0.uhrzeit) \($0.text) \($0.ziel) \($0.naechste.map(Self.minute) ?? "-")" }
        }
        _ = measure(timeout: 20) { ist() == soll }
        XCTAssertEqual(ist(), soll, "\(e.paar.datei): angemeldete Mitteilungen \(wann)", file: file, line: line)
    }

    func pruefeNichtAngemeldet(_ e: KettenprobeErinnerung, _ wann: String, file: StaticString = #filePath, line: UInt = #line) {
        func ist() -> [KettenprobeAnmeldung] { anmeldungen().filter { $0.itemId == e.bestellung.itemId } }
        _ = measure(timeout: 20) { ist().isEmpty }
        XCTAssertTrue(ist().isEmpty, "\(e.paar.datei): \(wann) noch angemeldet: \(ist())", file: file, line: line)
    }

    private static let tagesnamen = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]

    private static func minute(_ zeitpunkt: Date) -> String {
        let form = DateFormatter()
        form.locale = Locale(identifier: "en_US_POSIX")
        form.dateFormat = "yyyy-MM-dd HH:mm"
        return form.string(from: zeitpunkt)
    }

    /// Naechste Ausloesung am Wochentag in Ortszeit; liegt sie heute und ist der Tag erledigt, eine Woche spaeter.
    private func naechste(_ wochentag: String, _ uhrzeit: String, erledigt: Bool) throws -> String {
        let cal = Calendar.current, nummer = try XCTUnwrap(Self.tagesnamen.firstIndex(of: wochentag), "Wochentag unbekannt: \(wochentag)")
        let teile = uhrzeit.split(separator: ":").compactMap { Int($0) }
        let wann = try XCTUnwrap(cal.nextDate(after: Date(), matching: DateComponents(hour: teile[0], minute: teile[1], weekday: nummer + 1),
                                              matchingPolicy: .nextTime))
        return Self.minute(erledigt && cal.isDateInToday(wann) ? cal.date(byAdding: .day, value: 7, to: wann)! : wann)
    }
}

// MARK: - Tipp auf die Mitteilung

extension KettenprobeUITestCase {
    /// Kaltstart durch den nachgestellten Tipp mit dem Ziel, das die App beim System angemeldet hat (`<art>:<kennung>`).
    func tippeAufMitteilung(ziel: String) throws {
        let teile = ziel.split(separator: ":", maxSplits: 1).map(String.init)
        XCTAssertEqual(teile.count, 2, "Angemeldetes Ziel ohne Kennung: \(ziel)")
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = ["enable-testing", "uitest-service", "uitest-disk-store", "uitest-reminder-tap"] + zusatzArgumente
        app.launchEnvironment = ["UITEST_SERVICE_URL": dienst.absoluteString, "UITEST_SERVICE_ACCOUNT": konto, "UITEST_SERVICE_FORMATS": "1,2",
                                 "UITEST_REMINDER_TARGET": json(["type": teile[0], "id": teile[1]])]
        app.launch()
        app.dismissHealthSheetIfAny()
    }

    /// Der Reiter ist offen, genau diese Zeile ist gerahmt und im Bild, und nichts ist gestartet.
    func pruefeGerahmt(_ zeilenId: String, reiter: Int, element: XCUIElement, _ was: String,
                       file: StaticString = #filePath, line: UInt = #line) {
        let rahmen = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'reminder.highlight.'"))
        XCTAssertTrue(app.meditationElement("reminder.highlight.\(zeilenId)").waitForExistence(timeout: 30), "\(was): Rahmen an \(zeilenId) fehlt",
                      file: file, line: line)
        XCTAssertEqual(Set(rahmen.allElementsBoundByIndex.map(\.identifier)), ["reminder.highlight.\(zeilenId)"], "\(was): falsche Zeile gerahmt",
                       file: file, line: line)
        XCTAssertTrue(app.tabBars.buttons.element(boundBy: reiter).isSelected, "\(was): falscher Reiter", file: file, line: line)
        XCTAssertNotNil(measure(timeout: 10) { element.exists && element.isHittable }, "\(was): Zeile nicht im Bild", file: file, line: line)
        pause(2)  // ein ungewollter Start braeuchte einen Augenblick
        XCTAssertFalse(liveStep.exists || training("roundLabel").exists, "\(was): der Tipp hat etwas gestartet", file: file, line: line)
    }
}
