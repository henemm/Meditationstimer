//
//  KettenprobeGewohnheitenUITests.swift
//  LeanHealthTimerUITests
//
//  #261 (S13 Schnitt 3, Teil von #230). Spec: docs/specs/fast/feat-261-kettenprobe-gewohnheiten.md.
//  Aufruf: Scripts/kettenprobe.sh KettenprobeGewohnheitenUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//
//  Je Test ein neues Konto; Werkzeug am laufenden Dienst → Anmeldung → Abholen → Karte → Antwort oder Sitzung → Neustart.
//  Vom `input` der Paare weicht nur ab, was der Dienst vergibt oder verlangt: Kennungen und das Startdatum („+1" ist ein Platzhalter).
//  Gesucht wird ueber Kennungen, Pruefwerte und gelieferte Namen; keine Sprache wird erzwungen.
//

import XCTest

final class KettenprobeGewohnheitenUITests: KettenprobeUITestCase {

    private var healthBenutzt = false

    /// Jeder Test laeuft an einem Stichtag, am Testanfang einmal festgelegt, mit der App-Uhr ab mittags. So kippt kein Ergebnis, wenn der
    /// Lauf ueber Mitternacht geht. Ausnahme: die echte Sitzung (`echteZeit`).
    override func setUpWithError() throws {
        try super.setUpWithError()
        stichtag = Calendar.current.startOfDay(for: Date())
        uhr = mittags(0)
    }

    override func tearDown() {
        if healthBenutzt { app.resetAuthorizationStatus(for: .health) }
        super.tearDown()
    }

    // MARK: - Lieferung

    /// Beginn des Stichtags in Ortszeit.
    private var stichtag = Date()

    private var heute: String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: stichtag)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    /// Uhrzeit (Ortszeit) `versatz` Tage nach dem Stichtag.
    private func zeit(_ versatz: Int, _ stunde: Int, _ minute: Int) -> Date {
        let cal = Calendar.current
        return cal.date(bySettingHour: stunde, minute: minute, second: 0, of: cal.date(byAdding: .day, value: versatz, to: stichtag)!)!
    }

    private func mittags(_ versatz: Int) -> Date { zeit(versatz, 12, 0) }

    private var gestelltUm = Date()

    /// Die gestellte App-Uhr laeuft ueber Neustarts weiter. Finge sie je Start neu an, waere die naechste Abschrift fuer den Dienst nicht
    /// juenger, und er verwuerfe sie (`putTranscript` in server/src/transcripts.ts).
    override var uhr: Date? {
        get { super.uhr?.addingTimeInterval(Date().timeIntervalSince(gestelltUm)) }
        set {
            super.uhr = newValue
            gestelltUm = Date()
        }
    }

    /// Nur fuer die echte Sitzung: App mit echter Uhr. Endet der Tag in weniger als zehn Minuten, beginnt der Test erst nach Mitternacht.
    private func echteZeit() {
        let warten = Self.wartezeit(ab: Date())
        if warten > 0 {
            XCTContext.runActivity(named: "Warte \(Int(warten)) s bis nach Mitternacht, der Test braucht einen ganzen Tag") { _ in pause(warten) }
        }
        stichtag = Calendar.current.startOfDay(for: Date())
        uhr = nil
    }

    /// Sekunden bis kurz nach Mitternacht (Ortszeit), wenn weniger als `reserve` uebrig ist, sonst 0.
    private static func wartezeit(ab jetzt: Date, reserve: TimeInterval = 600, kalender: Calendar = .current) -> TimeInterval {
        let mitternacht = kalender.date(byAdding: .day, value: 1, to: kalender.startOfDay(for: jetzt))!
        let rest = mitternacht.timeIntervalSince(jetzt)
        return rest < reserve ? rest + 5 : 0
    }

    /// `input` des Paars; ein Startdatum wird auf den Stichtag gesetzt.
    private func eingabeAbHeute(_ felder: KetteJson) throws -> KetteJson {
        guard felder["startDate"] != nil else { return felder }
        XCTAssertEqual(felder["startDate"] as? String, "+1", "Paar traegt kein Platzhalter-Datum mehr")
        var eingabe = felder
        eingabe["startDate"] = heute
        return eingabe
    }

    private func liefereAbHeute(_ paar: KettenprobePaar) throws -> Bestellung { try bestelle(paar.tool, try eingabeAbHeute(paar.input)) }

    private func stufen(_ eingabe: KetteJson) throws -> [KetteJson] { try XCTUnwrap(eingabe["stages"] as? [KetteJson], "Paar ohne stages") }

    private func impulse(_ stufe: KetteJson) throws -> [String] {
        let liste = try XCTUnwrap((stufe["content"] as? KetteJson)?["impulses"] as? [KetteJson], "Stufe ohne Impulse")
        return liste.compactMap { $0["text"] as? String }
    }

    // MARK: - Karten unter „Heute"

    /// Karten-Gewohnheiten (`tracker_create` mit `answer`) tragen `card-` vor der Kennung, Challenges nicht.
    private func kartenId(_ b: Bestellung, gewohnheit: Bool) -> String { "challengeCard_" + (gewohnheit ? "card-" : "") + b.itemId }

    private func karte(_ id: String) -> XCUIElement { app.meditationElement(id) }

    private func in_(_ id: String, _ teil: String) -> XCUIElement {
        karte(id).descendants(matching: .any).matching(identifier: teil).firstMatch
    }

    private func oeffneReiter(_ index: Int, file: StaticString = #filePath, line: UInt = #line) {
        if app.healthSheetCoversApp { app.dismissHealthSheetIfAny() }
        let reiter = app.tabBars.buttons.element(boundBy: index)
        XCTAssertTrue(wartetAntippbar(reiter, timeout: 30), "Reiter \(index) nicht antippbar", file: file, line: line)
        reiter.tap()
    }

    /// Oeffnet „Heute" und wartet, bis die Liste steht (der Knopf des mitgelieferten NoAlc ist immer da).
    private func oeffneHeute(file: StaticString = #filePath, line: UInt = #line) {
        oeffneReiter(2, file: file, line: line)
        XCTAssertTrue(sichtbar(app.meditationElement("generic_💧")), "Tracker-Reiter ist nicht aufgebaut", file: file, line: line)
        nachOben()
    }

    private func nachOben() { for _ in 0..<3 { app.swipeDown() } }

    /// Holt ein Element in den antippbaren Bereich: erst ganz nach oben, dann schrittweise nach unten.
    @discardableResult
    private func sichtbar(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        _ = element.waitForExistence(timeout: timeout)
        if element.exists, element.isHittable { return true }
        nachOben()
        for _ in 0..<10 where !(element.exists && element.isHittable) { app.swipeUp(velocity: .slow) }
        return element.exists && element.isHittable
    }

    /// Kennungen aller Karten unter „Heute", jede so oft, wie sie dasteht (zwei Karten mit gleicher Kennung ergeben zwei Eintraege).
    /// Die Liste baut sich beim Blaettern auf, deshalb einmal ganz durch; je Kennung zaehlt die groesste Anzahl in einer Ansicht.
    private func alleKarten(file: StaticString = #filePath, line: UInt = #line) -> [String] {
        nachOben()
        var anzahl: [String: Int] = [:]
        for _ in 0..<6 {
            guard let baum = try? app.snapshot() else {
                XCTFail("Ansicht nicht lesbar, Karten nicht gezaehlt", file: file, line: line)
                return []
            }
            anzahl.merge(kartenIn(baum)) { max($0, $1) }
            app.swipeUp()
        }
        nachOben()
        return anzahl.flatMap { Array(repeating: $0.key, count: $0.value) }.sorted()
    }

    /// Anzahl je Kennung in einem Schnappschuss. Dieselbe Karte kann im Baum mehrfach stehen: ein Element innerhalb einer Karte gleicher
    /// Kennung oder mit genau deren Rahmen zaehlt nicht noch einmal.
    private func kartenIn(_ baum: any XCUIElementSnapshot) -> [String: Int] {
        var rahmen: [String: [CGRect]] = [:]
        func gehe(_ knoten: any XCUIElementSnapshot, in aeussere: Set<String>) {
            let id = knoten.identifier
            var innen = aeussere
            if id.hasPrefix("challengeCard_"), innen.insert(id).inserted, !rahmen[id, default: []].contains(knoten.frame) {
                rahmen[id, default: []].append(knoten.frame)
            }
            knoten.children.forEach { gehe($0, in: innen) }
        }
        gehe(baum, in: [])
        return rahmen.mapValues(\.count)
    }

    /// Genau die erwarteten Karten stehen da, jede genau einmal.
    private func pruefeKarten(_ erwartet: [String], _ wann: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneHeute(file: file, line: line)
        for id in erwartet { XCTAssertTrue(sichtbar(karte(id), timeout: 20), "Karte \(id) fehlt \(wann)", file: file, line: line) }
        XCTAssertEqual(alleKarten(file: file, line: line), erwartet.sorted(), "Karten \(wann)", file: file, line: line)
    }

    private func wert(_ element: XCUIElement) -> String? { (try? element.snapshot())?.value as? String }

    /// Wartet auf einen Pruefwert. Nur mit `ausHealth`: Health kommt verzoegert an; bleibt der Wert aus, laedt ein Wechsel in den
    /// Hintergrund einmal neu, im Protokoll sichtbar.
    private func erwarteWert(_ id: String, _ teil: String, _ erwartet: String, ausHealth: Bool = false,
                             file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(sichtbar(karte(id), timeout: 20), "Karte \(id) fehlt", file: file, line: line)
        if measure(timeout: 10, { wert(in_(id, teil)) == erwartet }) == nil, ausHealth {
            XCTContext.runActivity(named: "Ausweichstufe Health: \(teil) nach 10 s nicht '\(erwartet)', Wechsel in den Hintergrund") { _ in
                XCUIDevice.shared.press(.home)
                app.activate()
                oeffneHeute(file: file, line: line)
                sichtbar(karte(id), timeout: 20)
                _ = measure(timeout: 20) { wert(in_(id, teil)) == erwartet }
            }
        }
        XCTAssertEqual(wert(in_(id, teil)), erwartet, "Wert von \(teil) an \(id)", file: file, line: line)
    }

    private func pruefeText(_ id: String, _ teil: String, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(sichtbar(karte(id), timeout: 20), "Karte \(id) fehlt", file: file, line: line)
        _ = measure(timeout: 10) { currentLabel(in_(id, teil)) == text }
        XCTAssertEqual(currentLabel(in_(id, teil)), text, "\(teil) an \(id)", file: file, line: line)
    }

    /// Tippt die Notiz in das Feld der Karte und schliesst die Tastatur.
    private func schreibe(_ text: String, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let feld = in_(id, "challengeInlineNote")
        XCTAssertTrue(sichtbar(feld), "Notizfeld fehlt an \(id)", file: file, line: line)
        feld.tap()
        feld.typeText(text + "\n")
    }

    private func schliesseAb(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let knopf = in_(id, "challengeCompleteButton")
        XCTAssertTrue(sichtbar(knopf), "Knopf zum Abschliessen fehlt an \(id)", file: file, line: line)
        knopf.tap()
    }

    /// Schliesst einen Impuls-Tag ueber das Blatt ab. Nur ein verspaetetes Health-Blatt rechtfertigt einen zweiten Tipp.
    private func schliesseTagAb(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let titel = app.meditationElement("challengeSheetTitle")
        schliesseAb(id, file: file, line: line)
        if !titel.waitForExistence(timeout: 10), app.healthSheetCoversApp {
            app.dismissHealthSheetIfAny()
            schliesseAb(id, file: file, line: line)
        }
        XCTAssertTrue(titel.waitForExistence(timeout: 10), "Blatt zum Abschliessen oeffnet nicht", file: file, line: line)
        app.meditationElement("challengeSheetConfirm").tap()
        XCTAssertTrue(waitUntilGone(titel, timeout: 10), "Blatt schliesst nicht", file: file, line: line)
        XCTAssertTrue(in_(id, "challengeDoneState").waitForExistence(timeout: 10), "Tag ist nicht erledigt", file: file, line: line)
    }

    // MARK: - Tracker-Liste und Kalender

    /// Zeile der Liste mit dem gelieferten Namen.
    private func zeile(_ name: String) -> XCUIElement { app.cells.containing(.staticText, identifier: name).firstMatch }

    private func inZeile(_ name: String, _ teil: String) -> XCUIElement {
        zeile(name).descendants(matching: .any).matching(identifier: teil).firstMatch
    }

    private func tippe(_ name: String, _ teil: String, file: StaticString = #filePath, line: UInt = #line) {
        let knopf = inZeile(name, teil)
        XCTAssertTrue(sichtbar(knopf), "\(teil) fehlt in der Zeile '\(name)'", file: file, line: line)
        knopf.tap()
    }

    private func status(_ name: String, _ modus: String) -> String {
        sichtbar(zeile(name))
        return currentLabel(inZeile(name, "trackerStatus_\(modus)")) ?? ""
    }

    private func zahlen(_ text: String) -> [Int] { text.split { !$0.isASCII || !$0.isNumber }.compactMap { Int($0) } }

    /// Oeffnet im Kalender das Tagesblatt des Stichtags.
    private func oeffneTagesblatt(file: StaticString = #filePath, line: UInt = #line) {
        oeffneReiter(3, file: file, line: line)
        let zelle = app.meditationElement("calendar.day.\(heute)")
        XCTAssertTrue(zelle.waitForExistence(timeout: 20), "Heute fehlt im Kalender", file: file, line: line)
        // Der Kalender fragt beim ersten Oeffnen Health an und rollt nach dem Laden noch einmal: Blatt ablehnen, erst tippen, wenn die
        // Zelle steht. Eine verdeckte Zelle zaehlt nicht als ruhig.
        var lage: CGRect?
        let ruhig = measure(timeout: 180) {  // das Ablehnen des langen Blatts braucht allein rund 60 s
            if app.healthSheetCoversApp { app.dismissHealthSheetIfAny(); lage = nil; return false }
            guard zelle.isHittable else { lage = nil; return false }
            defer { lage = zelle.frame; pause(1) }
            return zelle.frame == lage
        }
        XCTAssertNotNil(ruhig, "Heute ist im Kalender nicht antippbar", file: file, line: line)
        zelle.tap()
        XCTAssertTrue(app.meditationElement("dayDetail.habitsSection").waitForExistence(timeout: 10), "Tagesblatt oeffnet nicht",
                      file: file, line: line)
    }

    /// Die Gewohnheit hat heute einen Eintrag im Tagesblatt (`filled`; ohne Eintrag `empty`).
    private func pruefeEintragImTagesblatt(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let vorn = "dayDetail.habitRow."
        let reihe = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", vorn))
            .containing(.staticText, identifier: name).firstMatch
        for _ in 0..<6 where !reihe.exists { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(reihe.exists, "'\(name)' fehlt im Tagesblatt", file: file, line: line)
        guard reihe.exists else { return }
        let uuid = String(reihe.identifier.dropFirst(vorn.count))
        XCTAssertEqual(wert(app.meditationElement("dayDetail.habitValue.\(uuid)")), "filled", "'\(name)' ohne Eintrag im Tagesblatt",
                       file: file, line: line)
    }

    // MARK: - Health

    /// Erlaubt Health frisch und loescht die eigenen Einheiten der laufenden Woche der App-Uhr. Danach fragt kein Start mehr, und keine
    /// Einheit eines frueheren Laufs fuellt eine Karte. Zwei Starts, weil der Simulator zwei Blaetter nicht zugleich zeigt.
    private func erlaubeHealth() {
        healthBenutzt = true
        app.resetAuthorizationStatus(for: .health)
        for mitEinheiten in [false, true] {
            app.launchArguments = ["enable-testing"] + (mitEinheiten ? ["uitest-seed-session"] : [])
            app.launchEnvironment = mitEinheiten ? ["UITEST_SEED_KIND": "meditation", "UITEST_SEED_MINUTES": "", "UITEST_SEED_RESET": "1"] : [:]
            FesteUhr.anwenden(auf: app, zeitpunkt: uhr)
            app.launch()
            XCTAssertTrue(app.allowAllHealthSheets(timeout: 30, quiet: 3), "Health-Blatt nicht erlaubt (mit Einheiten: \(mitEinheiten))")
            app.terminate()
        }
    }

    // MARK: - AC-4: Lieferprobe, Karten mit Frage

    /// Verhalten: Given angemeldet und „Heute" ohne Karte, When Claude Skala mit Notiz, Notiz und eine Wochenfrage liefert, Then warten
    /// alle, stehen nach einem Abholen je einmal unter „Heute", nehmen ihre Antwort an und behalten sie ueber den Neustart.
    func testAC04_FrageKommtAnUndWirdBeantwortet() throws {
        let schlaf = try KettenprobePaar("s6-schlaf-check.json"), dank = try KettenprobePaar("zusatz-s6-dankbarkeit.json")
        let woche = try KettenprobePaar("zusatz-s9-wochenrueckblick-sonntag.json")
        let paare = [schlaf, dank, woche]
        try anmelden()
        try holeAb()
        pruefeKarten([], "vor der Lieferung")
        app.terminate()

        let bestellungen = try paare.map { try liefere($0) }
        try holeAb()
        for b in bestellungen { try warteAufAngenommen(b.deliveryId) }
        let ids = bestellungen.map { kartenId($0, gewohnheit: true) }
        pruefeKarten(ids, "nach dem Abholen")
        for (id, paar) in zip(ids, paare) { pruefeText(id, "challengeQuestionText", try XCTUnwrap(paar.input["text"] as? String)) }
        erwarteWert(ids[2], "challengeWeekLine_card-\(bestellungen[2].itemId)", "0/1")

        let notiz = "Probe 261"
        let stufe = in_(ids[0], "checkinScale_4")
        XCTAssertTrue(sichtbar(stufe), "Skala fehlt")
        stufe.tap()
        for id in ids {
            schreibe(notiz, id)
            schliesseAb(id)
        }
        func pruefeAntworten() {
            erwarteWert(ids[0], "challengeDoneState", "4")
            for id in ids.prefix(2) {
                XCTAssertTrue(sichtbar(in_(id, "challengeDoneNote")), "Notiz fehlt an \(id)")
                XCTAssertTrue((currentLabel(in_(id, "challengeDoneNote")) ?? "").contains(notiz), "Notiz an \(id) nicht wie eingegeben")
            }
            erwarteWert(ids[2], "challengeWeekLine_card-\(bestellungen[2].itemId)", "1/1")
            XCTAssertFalse(in_(ids[2], "challengeCompleteButton").exists, "Erreichte Woche nimmt weiter Antworten an")
        }
        pruefeAntworten()
        bild("Karten beantwortet")

        starte()
        pruefeKarten(ids, "nach dem Neustart")
        pruefeAntworten()
    }

    // MARK: - AC-12: Antwortarten der Tracker-Liste

    /// Verhalten: When Claude je eine Gewohnheit mit Haken, Zaehler, Stufen, Bemerken und Vermeiden liefert, Then steht jede in der Liste,
    /// nimmt einen Eintrag an, und nach dem Neustart steht jeder Eintrag noch da, auch im Tagesblatt des Kalenders.
    func testAC12_JedeAntwortartWirdEingetragen() throws {
        let haken = try KettenprobePaar("zusatz-s6-bestand-ja-nein.json"), zaehler = try KettenprobePaar("zusatz-s6-bestand-zaehler.json")
        let stufen = try KettenprobePaar("zusatz-s6-bestand-stufen.json"), bemerken = try KettenprobePaar("zusatz-s6-bestand-bewusstsein.json")
        let vermeiden = try KettenprobePaar("zusatz-s6-bestand-vermeiden.json")
        let paare = [haken, zaehler, stufen, bemerken, vermeiden], namen = try paare.map { try $0.name() }
        let ziel = try XCTUnwrap(zaehler.input["dailyGoal"] as? Int)
        let stufe = try XCTUnwrap((stufen.input["levels"] as? [KetteJson])?.first), stufenName = try XCTUnwrap(stufe["name"] as? String)
        XCTAssertEqual(Set(paare.compactMap { $0.input["mode"] as? String }).count, 5, "Paare sollen fuenf verschiedene Arten tragen")

        try anmelden()
        try holeAb()
        oeffneHeute()
        for name in namen { XCTAssertFalse(sichtbar(zeile(name), timeout: 1), "'\(name)' steht schon vor der Lieferung da") }
        app.terminate()
        let bestellungen = try paare.map { try liefere($0) }
        try holeAb()
        for b in bestellungen { try warteAufAngenommen(b.deliveryId) }
        oeffneHeute()
        for name in namen { XCTAssertTrue(sichtbar(zeile(name)), "'\(name)' fehlt nach dem Abholen") }
        XCTAssertEqual(zahlen(status(namen[1], "counter")), [0, ziel], "Zaehler vor dem Eintrag")
        XCTAssertFalse(status(namen[2], "levels").contains(stufenName), "Stufe steht schon vor dem Eintrag da")

        tippe(namen[0], "circle")
        tippe(namen[1], "plus.circle.fill")
        tippe(namen[2], "generic_" + (try XCTUnwrap(stufe["icon"] as? String)))
        tippe(namen[3], "trackerQuickLog_awareness")
        tippe(namen[4], "trackerQuickLog_avoidance")
        func pruefeEintraege(_ wann: String) {
            XCTAssertTrue(sichtbar(zeile(namen[0])) && inZeile(namen[0], "checkmark.circle.fill").waitForExistence(timeout: 5), "Haken fehlt \(wann)")
            XCTAssertNotNil(measure(timeout: 5) { zahlen(status(namen[1], "counter")) == [1, ziel] }, "Zaehler \(wann)")
            XCTAssertNotNil(measure(timeout: 5) { status(namen[2], "levels").contains(stufenName) }, "Stufe \(wann)")
            XCTAssertNotNil(measure(timeout: 5) { zahlen(status(namen[3], "awareness")).first == 1 }, "Bemerken \(wann)")
        }
        pruefeEintraege("nach dem Eintrag")
        bild("Gewohnheiten eingetragen")

        starte()
        oeffneHeute()
        pruefeEintraege("nach dem Neustart")
        // Der Rueckfall bei „Vermeiden" aendert die Zeile nicht (0 Tage vorher wie nachher); er steht nur im Tagesblatt.
        oeffneTagesblatt()
        bild("Tagesblatt")
        for name in namen { pruefeEintragImTagesblatt(name) }
    }

    // MARK: - AC-4, AC-15, AC-22: echte Sitzung fuellt die Karte

    /// Verhalten: Given „Meditation einueben" (erste Stufe zwei Minuten) ist offen, When die mitgelieferte Meditation bis zum Ende laeuft,
    /// Then fuellt sich die Karte von selbst, bleibt es nach dem Neustart, und Claude sieht genau diese Sitzung im Rueckblick.
    func testAC04_15_22_EchteSitzungFuelltKarte() throws {
        let plan = try KettenprobePaar("s8-meditation-einueben.json"), atem = try KettenprobePaar("zusatz-s2-abendatem-kreis.json")
        let name = try atem.name()
        let ziel = try XCTUnwrap((try stufen(plan.input).first?["content"] as? KetteJson)?["goal"] as? KetteJson)
        let minuten = try XCTUnwrap(ziel["minutes"] as? Int)
        let dauer = (try XCTUnwrap(atem.input["sections"] as? [KetteJson])).reduce(0) { summe, abschnitt in
            let zug = ["inhaleSeconds", "holdInSeconds", "exhaleSeconds", "holdOutSeconds"].reduce(0) { $0 + (abschnitt[$1] as? Int ?? 0) }
            return summe + zug * (abschnitt["rounds"] as? Int ?? 0)
        }
        XCTAssertEqual(ziel["type"] as? String, "meditation")
        XCTAssertTrue((minuten * 60..<minuten * 60 + 60).contains(dauer), "Meditation soll das Ziel knapp erfuellen: \(dauer) s")

        echteZeit()  // Tagebuch und Health tragen die echte Zeit der Sitzung, eine gestellte Uhr passte nicht dazu
        erlaubeHealth()
        try anmelden()
        let karteB = try liefereAbHeute(plan), atemB = try liefere(atem)
        try holeAb()
        for b in [karteB, atemB] { try warteAufAngenommen(b.deliveryId) }
        let id = kartenId(karteB, gewohnheit: false)
        pruefeKarten([id], "nach dem Abholen")
        erwarteWert(id, "challengeGoalLine_\(karteB.itemId)", "meditation:\(minuten)")
        XCTAssertFalse(in_(id, "challengeDoneState").exists, "Karte ist schon vor der Sitzung erfuellt")
        bild("Meditation einueben: offen")

        oeffneReiter(0)
        try start(name)
        XCTAssertTrue(waitUntilGone(liveStep, timeout: TimeInterval(dauer + 60)), "Sitzung schliesst sich am Ende nicht")
        XCTAssertTrue(scrollTo(rowInfo(name)), "Nach dem Ende ist die Liste nicht wieder bedienbar")
        bild("Nach dem Ende der Sitzung")
        func pruefeGefuellt(_ wann: String) throws {
            oeffneHeute()
            let tage = try XCTUnwrap(try stufen(plan.input).first?["days"] as? Int)
            erwarteWert(id, "challengeDots", "x" + String(repeating: "-", count: tage - 1), ausHealth: true)
            XCTAssertTrue(in_(id, "challengeDoneState").exists, "Karte ist \(wann) nicht erledigt")
            XCTAssertFalse(in_(id, "challengeCompleteButton").exists, "Ziel-Karte bietet Eintragen an")
        }
        try pruefeGefuellt("nach der Sitzung")
        bild("Meditation einueben: von selbst erfuellt")

        try holeAb()
        pruefeZeile(name)
        try pruefeGefuellt("nach dem Neustart")
        let gefunden = try gelesen("history")["sessions"] as? [KetteJson] ?? []
        XCTAssertEqual(gefunden.count, 1, "Rueckblick soll genau eine Einheit zeigen: \(gefunden)")
        let einheit = try XCTUnwrap(gefunden.first)
        XCTAssertEqual(einheit["programId"] as? String, atemB.itemId, "Einheit traegt nicht die Kennung des Dienstes")
        XCTAssertEqual(einheit["programName"] as? String, name)
        XCTAssertEqual(einheit["completed"] as? Bool, true, "Einheit gilt als abgebrochen")
    }

    // MARK: - AC-12: Wochenrhythmus

    /// Verhalten: Given „Kraft dreimal die Woche" steht auf 0 von 3, When an drei Tagen der Woche genug trainiert wurde, Then ist die Woche
    /// erreicht. Die App-Uhr steht in der Mitte der Vorwoche, damit drei Tage sicher in einer Woche liegen; die Einheiten sind echte
    /// Health-Einheiten, nur ihre Entstehung ist abgekuerzt.
    func testAC12_WochenrhythmusWirdErreicht() throws {
        let paar = try KettenprobePaar("s9-kraft-dreimal-die-woche.json")
        let mal = try XCTUnwrap((paar.input["rhythm"] as? KetteJson)?["times"] as? Int)
        let ziel = try XCTUnwrap((paar.input["answer"] as? KetteJson)?["goal"] as? KetteJson)
        let minuten = try XCTUnwrap(ziel["minutes"] as? Int)
        XCTAssertEqual(mal, 3)
        XCTAssertEqual(ziel["type"] as? String, "workout")

        uhr = FesteUhr.wochenmitte1000
        erlaubeHealth()
        try anmelden()
        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)
        let id = kartenId(bestellung, gewohnheit: true), wochenzeile = "challengeWeekLine_card-\(bestellung.itemId)"
        pruefeKarten([id], "nach dem Abholen")
        erwarteWert(id, wochenzeile, "0/\(mal)")
        XCTAssertFalse(in_(id, "challengeCompleteButton").exists, "Selbstfuellende Karte bietet Eintragen an")

        einheiten = KetteSeed(kind: "workout", minutes: Array(repeating: "\(minuten)", count: mal).joined(separator: ","), daysAgo: "0,1,2")
        starte()
        einheiten = nil
        oeffneHeute()
        erwarteWert(id, wochenzeile, "\(mal)/\(mal)", ausHealth: true)
        erwarteWert(id, "challengeWeekDots_card-\(bestellung.itemId)", "xxx----")
        bild("Kraft dreimal die Woche: erreicht")
        starte()
        oeffneHeute()
        erwarteWert(id, wochenzeile, "\(mal)/\(mal)", ausHealth: true)
    }

    // MARK: - AC-8, AC-12: Ziel-Stufe auf eine gelieferte Gewohnheit

    /// Verhalten: Given ein Plan verweist auf eine Gewohnheit, die der Dienst nicht kennt, Then lehnt er mit Feldpfad und Ausweg ab und
    /// nichts wartet; When Claude erst die Gewohnheit, dann den Plan mit ihrer vergebenen Kennung liefert, Then fuellt der Haken die Karte.
    func testAC08_12_ZielStufeAufGelieferteGewohnheit() throws {
        let gewohnheit = try KettenprobePaar("zusatz-s6-bestand-ja-nein.json"), plan = try KettenprobePaar("zusatz-s8-tracker-claude.json")
        let name = try gewohnheit.name()
        var eingabe = try eingabeAbHeute(plan.input)
        try anmelden()

        let abgelehnt = try werkzeug(plan.tool, eingabe)
        XCTAssertTrue(abgelehnt.isError, "Dienst nimmt eine unbekannte Gewohnheit an: \(abgelehnt.text)")
        XCTAssertTrue(abgelehnt.text.contains("stages[0].content.goal.trackerId"), "Ablehnung nennt den Feldpfad nicht: \(abgelehnt.text)")
        let ausweg = abgelehnt.text.components(separatedBy: "Ausweg:").dropFirst().first?.trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertFalse((ausweg ?? "").isEmpty, "Ablehnung nennt keinen Ausweg: \(abgelehnt.text)")
        XCTAssertEqual((try gelesen("delivery_status")["deliveries"] as? [KetteJson])?.count, 0, "Abgelehntes darf nicht bereitliegen")

        let gewohnheitB = try liefere(gewohnheit)
        var liste = try stufen(eingabe)
        var inhalt = try XCTUnwrap(liste[0]["content"] as? KetteJson), ziel = try XCTUnwrap(inhalt["goal"] as? KetteJson)
        XCTAssertEqual(ziel["trackerId"] as? String, gewohnheit.festeKennung, "Plan-Paar verweist nicht auf das Gewohnheits-Paar")
        ziel["trackerId"] = gewohnheitB.itemId
        inhalt["goal"] = ziel
        liste[0]["content"] = inhalt
        eingabe["stages"] = liste
        let planB = try bestelle(plan.tool, eingabe)
        try holeAb()
        for b in [gewohnheitB, planB] { try warteAufAngenommen(b.deliveryId) }

        let id = kartenId(planB, gewohnheit: false)
        pruefeKarten([id], "nach dem Abholen")
        erwarteWert(id, "challengeGoalLine_\(planB.itemId)", "tracker:\(name)")
        XCTAssertFalse(in_(id, "challengeDoneState").exists, "Karte ist schon vor dem Haken erfuellt")
        tippe(name, "circle")
        XCTAssertTrue(inZeile(name, "checkmark.circle.fill").waitForExistence(timeout: 5), "Haken sitzt nicht")
        func pruefeErfuellt(_ wann: String) throws {
            oeffneReiter(0)   // Reiterwechsel laedt die Quelle neu, wie beim Nutzer
            oeffneHeute()
            let tage = try XCTUnwrap(liste[0]["days"] as? Int)
            erwarteWert(id, "challengeDots", "x" + String(repeating: "-", count: tage - 1))
            XCTAssertTrue(in_(id, "challengeDoneState").exists, "Karte ist \(wann) nicht erledigt")
        }
        try pruefeErfuellt("nach dem Haken")
        bild("Gemuese jeden Abend: vom Haken erfuellt")
        starte()
        try pruefeErfuellt("nach dem Neustart")
    }

    // MARK: - AC-12, AC-22: Stufenplan bis zum Ende

    /// Verhalten: „Abendroutine aufbauen" laeuft Tag fuer Tag mit vorgestellter App-Uhr durch alle Stufen; jeder Tag zeigt Stufe, Tag und
    /// Impuls aus dem Paar und wird abgeschlossen. Am Tag danach steht der Abschluss, am uebernaechsten keine Karte mehr.
    func testAC12_22_StufenplanBisZumEnde() throws {
        let paar = try KettenprobePaar("zusatz-s7-abendroutine.json")
        let liste = try stufen(paar.input)
        XCTAssertEqual(liste.count, 3, "Paar soll drei Stufen haben")
        try anmelden()
        let bestellung = try liefereAbHeute(paar)
        try holeAb(bestellung.deliveryId)
        let id = kartenId(bestellung, gewohnheit: false)
        pruefeKarten([id], "nach dem Abholen")

        var tag = 0
        for (i, stufe) in liste.enumerated() {
            let tage = try XCTUnwrap(stufe["days"] as? Int), texte = try impulse(stufe)
            XCTAssertEqual(texte.count, tage, "Stufe \(i + 1) soll je Tag einen Impuls haben")
            for t in 0..<tage {
                if tag > 0 {
                    uhr = mittags(tag)
                    starte()
                    oeffneHeute()
                }
                erwarteWert(id, "challengeDayLabel", "\(i + 1)/\(liste.count) \(t + 1)/\(tage)")
                pruefeText(id, "challengeImpulseText", texte[t])
                let davor = String(repeating: "x", count: t), danach = String(repeating: "-", count: tage - t - 1)
                erwarteWert(id, "challengeDots", davor + "o" + danach)
                schliesseTagAb(id)
                erwarteWert(id, "challengeDots", davor + "x" + danach)
                if t == 0 { bild("Abendroutine: Stufe \(i + 1), Tag \(t + 1) abgeschlossen") }
                tag += 1
            }
        }

        uhr = mittags(tag)
        starte()
        pruefeKarten([id], "am Tag nach dem Ende")
        let ende = in_(id, "challengeClosingText")
        XCTAssertTrue(ende.waitForExistence(timeout: 10), "Abschluss fehlt am Tag nach dem Ende")
        XCTAssertEqual(zahlen(currentLabel(ende) ?? ""), [tag], "Abschluss nennt nicht die Zahl der Tage")
        XCTAssertFalse(in_(id, "challengeCompleteButton").exists, "Abschluss darf keinen Knopf haben")
        bild("Abendroutine: nach dem Ende")

        uhr = mittags(tag + 1)
        starte()
        pruefeKarten([], "zwei Tage nach dem Ende")
    }

    /// Verhalten: Given ein Stufenplan ab dem Stichtag, When die App um 23:58 Uhr offen ist, Then zeigt die Karte Tag 1 mit dem ersten
    /// Impuls; When sie um 00:02 Uhr des Folgetags neu startet, Then zeigt sie Tag 2 mit dem zweiten.
    func testAC22_TageswechselUmMitternacht() throws {
        let paar = try KettenprobePaar("zusatz-s7-abendroutine.json")
        let liste = try stufen(paar.input), texte = try impulse(liste[0]), tage = try XCTUnwrap(liste[0]["days"] as? Int)
        XCTAssertGreaterThanOrEqual(texte.count, 2, "Erste Stufe braucht zwei Impulse")
        XCTAssertNotEqual(texte[0], texte[1], "Gleiche Impulse belegen keinen Tageswechsel")
        try anmelden()
        let bestellung = try liefereAbHeute(paar)
        try holeAb(bestellung.deliveryId)
        let id = kartenId(bestellung, gewohnheit: false), vorher = zeit(0, 23, 58), nachher = zeit(1, 0, 2)

        uhr = vorher
        starte()
        oeffneHeute()
        XCTAssertLessThan(try XCTUnwrap(uhr), zeit(1, 0, 0), "Start dauerte zu lange: App-Uhr ist schon ueber Mitternacht")
        erwarteWert(id, "challengeDayLabel", "1/\(liste.count) 1/\(tage)")
        pruefeText(id, "challengeImpulseText", texte[0])
        bild("Tageswechsel: 23:58 Uhr, Tag 1")

        uhr = nachher
        starte()
        oeffneHeute()
        erwarteWert(id, "challengeDayLabel", "1/\(liste.count) 2/\(tage)")
        pruefeText(id, "challengeImpulseText", texte[1])
        bild("Tageswechsel: 00:02 Uhr, Tag 2")
    }

    // MARK: - AC-14: Aendern und Zuruecknehmen

    /// Verhalten: Given eine Frage und ein Stufenplan sind da, When Claude beide aendert und danach zuruecknimmt, Then zeigt „Heute" nach
    /// dem jeweils naechsten Abholen je genau eine Karte mit dem neuen Text bzw. keine mehr.
    func testAC14_AendernUndZuruecknehmen() throws {
        let frage = try KettenprobePaar("s6-schlaf-check.json"), plan = try KettenprobePaar("s7-dehnen-einfuehren.json")
        func text(_ paar: KettenprobePaar, _ felder: KetteJson) throws -> String {
            paar.tool == "tracker_create" ? try XCTUnwrap(felder["text"] as? String) : try XCTUnwrap(try impulse(try stufen(felder)[0]).first)
        }
        let teil = { (paar: KettenprobePaar) in paar.tool == "tracker_create" ? "challengeQuestionText" : "challengeImpulseText" }
        let paare = [frage, plan]
        try anmelden()
        let bestellungen = try paare.map { try liefereAbHeute($0) }
        let ids = zip(paare, bestellungen).map { kartenId($1, gewohnheit: $0.tool == "tracker_create") }
        try holeAb()
        for b in bestellungen { try warteAufAngenommen(b.deliveryId) }
        pruefeKarten(ids, "nach der Lieferung")
        for (id, paar) in zip(ids, paare) { pruefeText(id, teil(paar), try text(paar, paar.input)) }
        app.terminate()

        var neu: [String] = [], geaendert: [Bestellung] = []
        for (paar, b) in zip(paare, bestellungen) {
            var aenderung = try paar.eingabe("update")
            let felder = try eingabeAbHeute(try XCTUnwrap(aenderung["fields"] as? KetteJson, "update.input.fields fehlt"))
            aenderung["fields"] = felder
            aenderung["itemId"] = b.itemId
            neu.append(try text(paar, felder))
            XCTAssertNotEqual(neu.last, try text(paar, paar.input), "\(paar.datei): update aendert den Text nicht")
            geaendert.append(try bestelle("item_update", aenderung))
            XCTAssertEqual(geaendert.last?.itemId, b.itemId)
        }
        try holeAb()
        for b in geaendert { try warteAufAngenommen(b.deliveryId) }
        pruefeKarten(ids, "nach der Aenderung")
        for (i, id) in ids.enumerated() { pruefeText(id, teil(paare[i]), neu[i]) }
        bild("Nach der Aenderung")
        app.terminate()

        var ruecknahmen: [String] = []
        for (paar, b) in zip(paare, bestellungen) {
            var ruecknahme = try paar.eingabe("withdraw")
            ruecknahme["itemId"] = b.itemId
            ruecknahmen.append(try XCTUnwrap(try gelesen("item_withdraw", ruecknahme)["deliveryId"] as? String, "item_withdraw ohne deliveryId"))
            try pruefeWartet(ruecknahmen[ruecknahmen.count - 1])
        }
        try holeAb()
        for deliveryId in ruecknahmen { try warteAufAngenommen(deliveryId) }
        pruefeKarten([], "nach der Ruecknahme")
        bild("Nach der Ruecknahme")
    }

    // MARK: - AC-16: aeltere App

    /// Verhalten: Given die App meldet Fassung 1, Then bekommt sie nur die Lieferung ohne neue Angaben; Frage, Wochenrhythmus, Stufenplan
    /// und Ziel-Stufe warten mit Hinweis. Mit der neuen Fassung kommen alle an.
    func testAC16_AeltereAppBekommtNurFassungEins() throws {
        let alt = try KettenprobePaar("s3-handy-beim-essen-weg.json")
        let neue = try ["s6-schlaf-check.json", "s9-kraft-dreimal-die-woche.json", "s7-dehnen-einfuehren.json", "s8-meditation-einueben.json"]
            .map { try KettenprobePaar($0) }
        try anmelden(fassungen: "1")
        let wartende = try neue.map { try liefereAbHeute($0) }
        let altB = try liefereAbHeute(alt)

        try holeAb(fassungen: "1")
        try warteAufAngenommen(altB.deliveryId)
        let altId = kartenId(altB, gewohnheit: false)
        pruefeKarten([altId], "in der aelteren App")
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
        pruefeKarten([altId] + zip(neue, wartende).map { kartenId($1, gewohnheit: $0.tool == "tracker_create") }, "in der neuen App")
    }
}
