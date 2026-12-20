//
//  KettenprobeUITestCase.swift
//  LeanHealthTimerUITests
//
//  TDD RED #259 (S13 Schnitt 1, Teil von #230). Spec: docs/specs/features/feature-259-kettenprobe-meditation.md.
//  Basis der Klassen `Kettenprobe…UITests`: volle Kette gegen den laufenden Pruefdienst (`server/test/kettendienst.ts`),
//  Aufruf ueber `Scripts/kettenprobe.sh`, das `KETTE_URL` setzt. Ohne `KETTE_URL` ueberspringen sich die Tests mit Meldung.
//
//  Weg wie beim Nutzer: Claude ruft ein Werkzeug auf (`POST /test/tool` → echtes `/mcp`), die App meldet sich ueber die
//  Einstellungen an, holt beim Start ab und meldet zurueck. In die App wird hier nie eine Lieferung eingespeist.
//  Erwartete Werte kommen aus den Paaren unter `Contracts/deliveries/vertrag/`; Kennungen vergibt der Dienst.
//
//  Ablauf je Lieferung: App beenden → Werkzeug → `waiting` lesen → App neu starten → Abschrift abwarten. Die App ist beim
//  Werkzeugaufruf beendet, damit sie zwischendurch nicht von selbst abholt und `waiting` nicht vom Zufall abhaengt.
//

import Darwin
import XCTest

/// Ein Paar des Vertrags, gelesen fuer die Werkzeuge (`tool`, `input`, `update.input`, `withdraw.input`).
struct KettenprobePaar {
    let datei: String
    let tool: String
    let input: KetteJson
    /// Feste Kennung aus `delivery`; der Dienst muss eine andere vergeben.
    let festeKennung: String
    private let wurzel: KetteJson

    init(_ datei: String) throws {
        self.datei = datei
        wurzel = try XCTUnwrap(KetteMeditationBasis.pairObject(datei), "\(datei): Paar fehlt oder ist kein JSON-Objekt")
        tool = try XCTUnwrap(wurzel["tool"] as? String, "\(datei): tool fehlt")
        input = try XCTUnwrap(wurzel["input"] as? KetteJson, "\(datei): input fehlt")
        let items = (wurzel["delivery"] as? KetteJson)?["items"] as? [KetteJson]
        festeKennung = try XCTUnwrap(items?.first?["itemId"] as? String, "\(datei): delivery.items[0].itemId fehlt")
    }

    /// `update.input` bzw. `withdraw.input`, unveraendert.
    func eingabe(_ schluessel: String) throws -> KetteJson {
        try XCTUnwrap((wurzel[schluessel] as? KetteJson)?["input"] as? KetteJson, "\(datei): \(schluessel).input fehlt")
    }

    func name() throws -> String { try XCTUnwrap(input["name"] as? String, "\(datei): input.name fehlt") }

    /// `input` mit den Angaben der genannten Varianten (`change.path`, `change.value`; nur Felder der obersten Ebene).
    func eingabe(mit varianten: [String]) throws -> KetteJson {
        var eingabe = input
        for variante in varianten {
            let liste = wurzel["variants"] as? [KetteJson] ?? []
            let aenderung = try XCTUnwrap(liste.first { $0["name"] as? String == variante }?["change"] as? KetteJson, "\(datei): \(variante) fehlt")
            let feld = try XCTUnwrap(aenderung["path"] as? String)
            XCTAssertFalse(feld.contains("."), "\(datei): \(variante) aendert kein Feld der obersten Ebene")
            eingabe[feld] = aenderung["value"]
        }
        return eingabe
    }
}

class KettenprobeUITestCase: KetteMeditationBasis {
    private(set) var dienst: URL!
    /// Konto des Tests (`kontoHolen`).
    private(set) var konto = ""
    /// App-Uhr jedes folgenden Starts; nil = echte Zeit. Sie laeuft ueber Neustarts weiter. Finge sie je Start neu an, waere die naechste
    /// Abschrift fuer den Dienst nicht juenger, und er verwuerfe sie (`putTranscript` in server/src/transcripts.ts).
    var uhr: Date? {
        get { gestellt?.addingTimeInterval(Date().timeIntervalSince(gestelltUm)) }
        set {
            gestellt = newValue
            gestelltUm = Date()
        }
    }
    private var gestellt: Date?, gestelltUm = Date()
    /// Beginn des Stichtags in Ortszeit, am Testanfang einmal festgelegt.
    var stichtag = Date()
    /// Weitere Startargumente jedes folgenden Starts (Diagnose, Vorgaben), nie eine Lieferung.
    var zusatzArgumente: [String] = []
    /// Health-Einheiten, die jeder folgende Start frisch einspielt; nil = keine.
    var einheiten: KetteSeed?

    /// Antwort eines Werkzeugs (`POST /test/tool`).
    struct Werkzeugantwort {
        let isError: Bool
        let text: String
        let data: KetteJson?
    }

    /// Eine angenommene Bestellung am Dienst.
    struct Bestellung {
        let deliveryId: String
        let itemId: String
    }

    private var healthBenutzt = false

    private final class Ablage: @unchecked Sendable {
        var daten: Data?
        var status = 0
        var fehler: (any Error)?
    }

    /// Ersetzt den Aufbau der Basis bewusst ganz (kein `super`): deren Aufraeumen speist eine Ruecknahme ein.
    override func setUpWithError() throws {
        continueAfterFailure = false
        stichtag = Calendar.current.startOfDay(for: Date())
        app = XCUIApplication()
        guard let text = ProcessInfo.processInfo.environment["KETTE_URL"], !text.isEmpty else {
            throw XCTSkip("KETTE_URL fehlt: Pruefdienst laeuft nicht. Aufruf nur ueber Scripts/kettenprobe.sh")
        }
        dienst = try XCTUnwrap(URL(string: text), "KETTE_URL ist keine Adresse: \(text)")
        XCTAssertEqual(dienst.host(), "127.0.0.1", "KETTE_URL muss auf den eigenen Rechner zeigen: \(text)")
        konto = try kontoHolen()
    }

    /// Konto des Tests: ein frisches vom Pruefdienst. Wer an einem vorhandenen Konto prueft, ersetzt das (#324).
    func kontoHolen() throws -> String {
        let antwort = try http("POST", "test/neu")
        XCTAssertEqual(antwort.status, 200, "POST /test/neu: \(antwort.json)")
        return try XCTUnwrap(antwort.json["konto"] as? String, "POST /test/neu liefert kein Konto: \(antwort.json)")
    }

    override func tearDown() {
        if healthBenutzt { app.resetAuthorizationStatus(for: .health) }
        if app != nil, app.state != .notRunning { app.terminate() }
        super.tearDown()
    }

    /// Sperre: Der Einspeiseweg der Basis (auch ueber `deliver`, `withdraw`) ist in der Kettenprobe verboten.
    override func launch(delivery: String? = nil, dismissHealth: Bool = true, extra: [String] = []) {
        XCTFail("Die Kettenprobe startet die App nur ueber starte(...), nie mit einer eingespeisten Lieferung")
    }

    /// Ersetzt das Blaettern der Basis (auch unter `rowTitle` und `start`): Deren Wischen mit Schwung ueberspringt Zeilen und sucht nur nach
    /// unten weiter (#262). Scheitert, wenn das Element fehlt oder sich nicht frei hinlegen laesst.
    @discardableResult
    override func scrollTo(_ element: XCUIElement, timeout: TimeInterval = 20) -> Bool {
        if !element.waitForExistence(timeout: timeout), !sucheVonOben(element) { return false }
        return legeFrei(element)
    }

    // MARK: - Pruefdienst

    func http(_ methode: String, _ pfad: String, query: [String: String] = [:], body: KetteJson? = nil)
        throws -> (status: Int, json: KetteJson) {
        var teile = try XCTUnwrap(URLComponents(url: dienst.appending(path: pfad), resolvingAgainstBaseURL: false))
        if !query.isEmpty { teile.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) } }
        var anfrage = URLRequest(url: try XCTUnwrap(teile.url), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        anfrage.httpMethod = methode
        if let body {
            anfrage.setValue("application/json", forHTTPHeaderField: "Content-Type")
            anfrage.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let ablage = Ablage()
        let fertig = XCTestExpectation(description: "\(methode) /\(pfad)")
        URLSession.shared.dataTask(with: anfrage) { daten, antwort, fehler in
            ablage.daten = daten
            ablage.status = (antwort as? HTTPURLResponse)?.statusCode ?? 0
            ablage.fehler = fehler
            fertig.fulfill()
        }.resume()
        guard XCTWaiter().wait(for: [fertig], timeout: 40) == .completed else {
            throw ChainError("\(methode) /\(pfad): keine Antwort des Pruefdienstes")
        }
        if let fehler = ablage.fehler { throw ChainError("\(methode) /\(pfad): \(fehler)") }
        let json = ablage.daten.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? KetteJson
        return (ablage.status, json ?? [:])
    }

    /// Zahl der Sitzungen des Kontos am Dienst: Beleg, dass die Anmeldung wirklich dort ankam.
    func sitzungen() throws -> Int {
        let antwort = try http("GET", "test/konto", query: ["konto": konto])
        XCTAssertEqual(antwort.status, 200, "GET /test/konto: \(antwort.json)")
        return try XCTUnwrap(antwort.json["sitzungen"] as? Int, "GET /test/konto ohne sitzungen: \(antwort.json)")
    }

    /// Ein Werkzeug so, wie Claude es aufruft.
    func werkzeug(_ name: String, _ argumente: KetteJson = [:]) throws -> Werkzeugantwort {
        let antwort = try http("POST", "test/tool", body: ["konto": konto, "name": name, "arguments": argumente])
        XCTAssertEqual(antwort.status, 200, "Werkzeug \(name): \(antwort.json)")
        return Werkzeugantwort(isError: try XCTUnwrap(antwort.json["isError"] as? Bool, "\(name): isError fehlt: \(antwort.json)"),
                               text: antwort.json["text"] as? String ?? "", data: antwort.json["data"] as? KetteJson)
    }

    /// Werkzeug, das gelingen muss; gibt seine JSON-Antwort zurueck.
    func gelesen(_ name: String, _ argumente: KetteJson = [:], file: StaticString = #filePath, line: UInt = #line)
        throws -> KetteJson {
        let antwort = try werkzeug(name, argumente)
        XCTAssertFalse(antwort.isError, "\(name) abgelehnt: \(antwort.text)", file: file, line: line)
        return try XCTUnwrap(antwort.data, "\(name) ohne JSON-Antwort: \(antwort.text)", file: file, line: line)
    }

    /// Liefert `input` des Paars unveraendert; prueft Zustand, vergebene Kennung und dass die Lieferung wartet.
    func liefere(_ paar: KettenprobePaar, file: StaticString = #filePath, line: UInt = #line) throws -> Bestellung {
        XCTAssertEqual(app.state, .notRunning, "App muss beim Werkzeugaufruf beendet sein", file: file, line: line)
        let daten = try gelesen(paar.tool, paar.input, file: file, line: line)
        let bestellung = Bestellung(
            deliveryId: try XCTUnwrap(daten["deliveryId"] as? String, "\(paar.datei): deliveryId fehlt: \(daten)", file: file, line: line),
            itemId: try XCTUnwrap(daten["itemId"] as? String, "\(paar.datei): itemId fehlt: \(daten)", file: file, line: line))
        XCTAssertNotEqual(bestellung.itemId, paar.festeKennung, "Kennung soll der Dienst vergeben, nicht das Paar", file: file, line: line)
        try pruefeWartet(bestellung.deliveryId, file: file, line: line)
        return bestellung
    }

    /// Werkzeugaufruf bei beendeter App mit angepasster Eingabe (Kennung, Startdatum); gibt Liefer- und Inhaltskennung zurueck.
    func bestelle(_ werkzeug: String, _ eingabe: KetteJson, file: StaticString = #filePath, line: UInt = #line) throws -> Bestellung {
        XCTAssertEqual(app.state, .notRunning, "App muss beim Werkzeugaufruf beendet sein", file: file, line: line)
        let daten = try gelesen(werkzeug, eingabe, file: file, line: line)
        let bestellung = Bestellung(
            deliveryId: try XCTUnwrap(daten["deliveryId"] as? String, "\(werkzeug) ohne deliveryId: \(daten)", file: file, line: line),
            itemId: try XCTUnwrap(daten["itemId"] as? String, "\(werkzeug) ohne itemId: \(daten)", file: file, line: line))
        try pruefeWartet(bestellung.deliveryId, file: file, line: line)
        return bestellung
    }

    /// Eintrag einer Lieferung in `delivery_status`.
    func lieferstatus(_ deliveryId: String) throws -> KetteJson {
        let liste = try gelesen("delivery_status", ["deliveryId": deliveryId])["deliveries"] as? [KetteJson]
        let eintrag = try XCTUnwrap(liste?.first, "delivery_status kennt \(deliveryId) nicht")
        XCTAssertEqual(eintrag["deliveryId"] as? String, deliveryId)
        return eintrag
    }

    func pruefeWartet(_ deliveryId: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let eintrag = try lieferstatus(deliveryId)
        XCTAssertEqual(eintrag["state"] as? String, "waiting", "Lieferung soll warten: \(eintrag)", file: file, line: line)
    }

    /// Fragt `delivery_status` ab, bis die App `accepted` gemeldet hat; `rejected` scheitert sofort mit Grund.
    func warteAufAngenommen(_ deliveryId: String, timeout: TimeInterval = 60,
                            file: StaticString = #filePath, line: UInt = #line) throws {
        let ende = Date().addingTimeInterval(timeout)
        var eintrag = try lieferstatus(deliveryId)
        while eintrag["state"] as? String != "accepted", eintrag["state"] as? String != "rejected", Date() < ende {
            pause(0.5)
            eintrag = try lieferstatus(deliveryId)
        }
        XCTAssertEqual(eintrag["state"] as? String, "accepted", "App hat die Lieferung nicht angenommen: \(eintrag)", file: file, line: line)
    }

    /// Zeitpunkt der letzten Abschrift am Dienst, nil ohne Abschrift.
    func abschriftZeit() throws -> String? { try gelesen("overview")["generatedAt"] as? String }

    // MARK: - App

    /// Startet die App an der Probe-Weiche. `leer` nur beim ersten Start je Test. `adresse` weicht nur fuer AC-23 ab.
    func starte(leer: Bool = false, fassungen: String = "1,2", adresse: URL? = nil,
                file: StaticString = #filePath, line: UInt = #line) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = ["enable-testing", "uitest-service", "uitest-disk-store"] + (leer ? ["uitest-reset-store"] : []) + zusatzArgumente
        app.launchEnvironment = ["UITEST_SERVICE_URL": (adresse ?? dienst).absoluteString, "UITEST_SERVICE_ACCOUNT": konto,
                                 "UITEST_SERVICE_FORMATS": fassungen]
        if let einheiten {
            XCTAssertTrue(einheiten.listsAreParallel, "Minuten und Tage der Einheiten passen nicht zusammen", file: file, line: line)
            app.launchArguments.append("uitest-seed-session")
            app.launchEnvironment["UITEST_SEED_KIND"] = einheiten.kind
            app.launchEnvironment["UITEST_SEED_MINUTES"] = einheiten.minutes
            if let tage = einheiten.daysAgo { app.launchEnvironment["UITEST_SEED_DAYS_AGO"] = tage }
            app.launchEnvironment["UITEST_SEED_RESET"] = "1"
        }
        FesteUhr.anwenden(auf: app, zeitpunkt: uhr)
        app.launch()
        app.dismissHealthSheetIfAny()
        let reiter = app.tabBars.buttons.element(boundBy: 0)
        XCTAssertTrue(reiter.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht", file: file, line: line)
        reiter.tap()
    }

    /// Einstellungen → Claude-Verbindung, Weg des Nutzers.
    func oeffneClaudeSeite(file: StaticString = #filePath, line: UInt = #line) {
        let zahnrad = app.buttons.matching(identifier: "gearshape").firstMatch
        XCTAssertTrue(wartetAntippbar(zahnrad, timeout: 30), "Knopf Einstellungen nicht antippbar", file: file, line: line)
        zahnrad.tap()
        let zeile = app.meditationElement("claudeSettings.link")
        XCTAssertTrue(scrollTo(zeile), "Zeile Claude-Verbindung nicht erreichbar", file: file, line: line)
        zeile.tap()
    }

    /// Erster Start mit leerem Stand, danach Anmeldung beim Dienst. Vorher muss die Seite „nicht angemeldet" zeigen und
    /// das Konto am Dienst `vorher` Sitzungen haben (neues Konto: keine), danach genau eine mehr. Laesst die App beendet zurueck.
    func anmelden(fassungen: String = "1,2", vorher: Int = 0, file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(try sitzungen(), vorher, "Sitzungen des Kontos vor der Anmeldung", file: file, line: line)
        starte(leer: true, fassungen: fassungen, file: file, line: line)
        oeffneClaudeSeite(file: file, line: line)
        XCTAssertTrue(app.schalteClaudeZustimmungEin(), "Schalter der Zustimmung geht nicht an", file: file, line: line)
        let knopf = app.meditationElement("claudeSettings.signInStandIn")
        _ = scrollTo(knopf)
        XCTAssertTrue(wartetAntippbar(knopf, timeout: 15), "Anmeldeknopf fehlt: App startet nicht abgemeldet", file: file, line: line)
        knopf.tap()
        XCTAssertTrue(wartetAntippbar(app.meditationElement("claudeSettings.signOut"), timeout: 30),
                      "App ist nach dem Tipp nicht angemeldet, Hinweis: \(currentLabel(app.meditationElement("claudeSettings.hint")) ?? "-")",
                      file: file, line: line)
        XCTAssertEqual(try sitzungen(), vorher + 1, "Die Anmeldung kam nicht am Pruefdienst an", file: file, line: line)
        app.terminate()
    }

    /// Prueft auf der Einstellungsseite, dass die App angemeldet ist (gespeicherte Sitzung).
    func pruefeAngemeldet(file: StaticString = #filePath, line: UInt = #line) {
        oeffneClaudeSeite(file: file, line: line)
        XCTAssertTrue(wartetAntippbar(app.meditationElement("claudeSettings.signOut"), timeout: 15),
                      "App ist nicht mehr angemeldet", file: file, line: line)
        XCTAssertFalse(app.meditationElement("claudeSettings.signInStandIn").exists, "Anmeldeknopf steht trotz Sitzung da",
                       file: file, line: line)
    }

    /// Abholen wie beim Nutzer: App neu starten. Fertig ist es, wenn der Dienst eine neuere Abschrift hat; die App sendet
    /// sie erst, nachdem sie alles Wartende abgeholt hat. Damit ist auch „es kam nichts an" belegt, nicht nur vermutet.
    func holeAb(fassungen: String = "1,2", file: StaticString = #filePath, line: UInt = #line) throws {
        if app.state != .notRunning { app.terminate() }
        let vorher = try abschriftZeit()
        pause(1.1)  // `generatedAt` hat ganze Sekunden
        starte(fassungen: fassungen, file: file, line: line)
        let ende = Date().addingTimeInterval(60)
        var jetzt = try abschriftZeit()
        while jetzt == nil || jetzt == vorher, Date() < ende {
            pause(0.5)
            jetzt = try abschriftZeit()
        }
        XCTAssertNotNil(jetzt, "Nach dem Start kam nie eine Abschrift am Dienst an", file: file, line: line)
        XCTAssertNotEqual(jetzt, vorher, "Nach dem Start kam keine neue Abschrift am Dienst an", file: file, line: line)
    }

    /// Holt ab und wartet auf `accepted`.
    func holeAb(_ deliveryId: String, file: StaticString = #filePath, line: UInt = #line) throws {
        try holeAb(file: file, line: line)
        try warteAufAngenommen(deliveryId, file: file, line: line)
    }

    func wartetAntippbar(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        _ = element.waitForExistence(timeout: timeout)
        return measure(timeout: 10) { element.exists && element.isHittable } != nil
    }

    /// Namen aller Zeilen der Liste „Meditationen" (nicht nur der sichtbaren; die Liste ist nicht verzoegert aufgebaut).
    func zeilenNamen() -> [String] {
        let vorn = "atem.row.", hinten = ".symbol"
        return app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", vorn, hinten))
            .allElementsBoundByIndex.map { String($0.identifier.dropFirst(vorn.count).dropLast(hinten.count)) }.sorted()
    }

    /// Die Zeile ist genau einmal da und laesst sich ins Bild holen.
    func pruefeZeile(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertNotNil(measure(timeout: 20) { zeilenNamen().contains(name) },
                        "'\(name)' fehlt unter Meditationen: \(zeilenNamen())", file: file, line: line)
        XCTAssertEqual(zeilenNamen().filter { $0 == name }.count, 1, "'\(name)' steht mehrfach da", file: file, line: line)
        rowTitle(name, file: file, line: line)
    }

    /// Die Liste ist aufgebaut (andere Zeilen stehen da), aber ohne `name`.
    func pruefeKeineZeile(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertNotNil(measure(timeout: 20) { !zeilenNamen().isEmpty }, "Liste Meditationen ist leer", file: file, line: line)
        XCTAssertNotNil(measure(timeout: 5) { !zeilenNamen().contains(name) },
                        "'\(name)' steht unter Meditationen, soll aber fehlen: \(zeilenNamen())", file: file, line: line)
    }

    // MARK: - Bilder

    /// Haengt ein ruhiges Bild an (#261 AC-28), wartet dafuer hoechstens 10 s. Ruhig heisst: kein Ladekreis und drei gleiche Aufnahmen in
    /// Folge. Die Abstaende sind ungleich, damit eine Drehung sie nicht zufaellig gleich aussehen laesst. Wie es ausging, steht im Protokoll.
    func bild(_ name: String) {
        let beginn = Date(), ladekreis = app.activityIndicators.firstMatch
        var aufnahme = XCUIScreen.main.screenshot(), ruhig = false
        while !ruhig, Date().timeIntervalSince(beginn) < 10 {
            let davor = ladekreis.exists
            aufnahme = XCUIScreen.main.screenshot()
            let erste = aufnahme.pngRepresentation
            let gleich = [0.3, 0.55].allSatisfy { abstand in
                pause(abstand)
                aufnahme = XCUIScreen.main.screenshot()
                return aufnahme.pngRepresentation == erste
            }
            ruhig = gleich && !davor && !ladekreis.exists
        }
        let dauer = String(format: "%.1f", Date().timeIntervalSince(beginn))
        XCTContext.runActivity(named: "Bild '\(name)': " + (ruhig ? "ruhig nach \(dauer) s" : "noch nicht ruhig nach \(dauer) s")) { vorgang in
            let anhang = XCTAttachment(screenshot: aufnahme)
            anhang.name = name
            anhang.lifetime = .keepAlways
            vorgang.add(anhang)
        }
    }

    // MARK: - Toter Port

    /// Adresse auf 127.0.0.1, deren Port nachweislich niemand bedient: freien Port vom System geben lassen, schliessen,
    /// Verbindungsversuch muss abgelehnt werden.
    func toteAdresse() throws -> URL {
        let s = socket(AF_INET, SOCK_STREAM, 0)
        guard s >= 0 else { throw ChainError("socket: errno \(errno)") }
        var adresse = Self.lokal(port: 0)
        var laenge = socklen_t(MemoryLayout<sockaddr_in>.size)
        let gebunden = withUnsafeMutablePointer(to: &adresse) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(s, $0, laenge) == 0 && getsockname(s, $0, &laenge) == 0 }
        }
        close(s)
        guard gebunden else { throw ChainError("bind/getsockname: errno \(errno)") }
        let port = UInt16(bigEndian: adresse.sin_port)
        XCTAssertTrue(istTot(port), "Port \(port) ist belegt")
        return try XCTUnwrap(URL(string: "http://127.0.0.1:\(port)"))
    }

    /// Wahr nur bei ausdruecklicher Ablehnung (ECONNREFUSED).
    func istTot(_ port: UInt16) -> Bool {
        let s = socket(AF_INET, SOCK_STREAM, 0)
        guard s >= 0 else { return false }
        defer { close(s) }
        var adresse = Self.lokal(port: port)
        let ergebnis = withUnsafePointer(to: &adresse) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        return ergebnis != 0 && errno == ECONNREFUSED
    }

    private static func lokal(port: UInt16) -> sockaddr_in {
        var a = sockaddr_in()
        a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        a.sin_family = sa_family_t(AF_INET)
        a.sin_port = port.bigEndian
        a.sin_addr.s_addr = inet_addr("127.0.0.1")
        return a
    }
}

// MARK: - Stichtag und Startdatum

extension KettenprobeUITestCase {
    var heute: String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: stichtag)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    /// Uhrzeit (Ortszeit) `versatz` Tage nach dem Stichtag.
    func zeit(_ versatz: Int, _ stunde: Int, _ minute: Int) -> Date {
        let cal = Calendar.current
        return cal.date(bySettingHour: stunde, minute: minute, second: 0, of: cal.date(byAdding: .day, value: versatz, to: stichtag)!)!
    }

    func mittags(_ versatz: Int) -> Date { zeit(versatz, 12, 0) }

    /// Nur fuer die echte Sitzung: App mit echter Uhr. Endet der Tag in weniger als zehn Minuten, beginnt der Test erst nach Mitternacht.
    func echteZeit() {
        let warten = Self.wartezeit(ab: Date())
        if warten > 0 {
            XCTContext.runActivity(named: "Warte \(Int(warten)) s bis nach Mitternacht, der Test braucht einen ganzen Tag") { _ in pause(warten) }
        }
        stichtag = Calendar.current.startOfDay(for: Date())
        uhr = nil
    }

    /// Sekunden bis kurz nach Mitternacht (Ortszeit), wenn weniger als `reserve` uebrig ist, sonst 0.
    static func wartezeit(ab jetzt: Date, reserve: TimeInterval = 600, kalender: Calendar = .current) -> TimeInterval {
        let mitternacht = kalender.date(byAdding: .day, value: 1, to: kalender.startOfDay(for: jetzt))!
        let rest = mitternacht.timeIntervalSince(jetzt)
        return rest < reserve ? rest + 5 : 0
    }

    /// `input` des Paars; ein Startdatum wird auf den Stichtag gesetzt.
    func eingabeAbHeute(_ felder: KetteJson) throws -> KetteJson {
        guard felder["startDate"] != nil else { return felder }
        XCTAssertEqual(felder["startDate"] as? String, "+1", "Paar traegt kein Platzhalter-Datum mehr")
        var eingabe = felder
        eingabe["startDate"] = heute
        return eingabe
    }

    func liefereAbHeute(_ paar: KettenprobePaar) throws -> Bestellung { try bestelle(paar.tool, try eingabeAbHeute(paar.input)) }

    func stufen(_ eingabe: KetteJson) throws -> [KetteJson] { try XCTUnwrap(eingabe["stages"] as? [KetteJson], "Paar ohne stages") }

    func impulse(_ stufe: KetteJson) throws -> [String] {
        let liste = try XCTUnwrap((stufe["content"] as? KetteJson)?["impulses"] as? [KetteJson], "Stufe ohne Impulse")
        return liste.compactMap { $0["text"] as? String }
    }
}

// MARK: - Reiter und Karten unter „Heute"

extension KettenprobeUITestCase {
    func oeffneReiter(_ index: Int, file: StaticString = #filePath, line: UInt = #line) {
        if app.healthSheetCoversApp { app.dismissHealthSheetIfAny() }
        let reiter = app.tabBars.buttons.element(boundBy: index)
        XCTAssertTrue(wartetAntippbar(reiter, timeout: 30), "Reiter \(index) nicht antippbar", file: file, line: line)
        reiter.tap()
    }

    /// Oeffnet „Heute" und wartet, bis die Liste steht (der Knopf des mitgelieferten NoAlc ist immer da).
    func oeffneHeute(file: StaticString = #filePath, line: UInt = #line) {
        oeffneReiter(2, file: file, line: line)
        XCTAssertTrue(sichtbar(app.meditationElement("generic_💧")), "Tracker-Reiter ist nicht aufgebaut", file: file, line: line)
        nachOben()
    }

    func nachOben() { for _ in 0..<3 { app.swipeDown() } }

    /// Holt ein Element in den freien Bereich, siehe `scrollTo`.
    @discardableResult
    func sichtbar(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool { scrollTo(element, timeout: timeout) }

    /// Karten-Gewohnheiten (`tracker_create` mit `answer`) tragen `card-` vor der Kennung, Challenges nicht.
    func kartenId(_ b: Bestellung, gewohnheit: Bool) -> String { "challengeCard_" + (gewohnheit ? "card-" : "") + b.itemId }

    func karte(_ id: String) -> XCUIElement { app.meditationElement(id) }

    func in_(_ id: String, _ teil: String) -> XCUIElement {
        karte(id).descendants(matching: .any).matching(identifier: teil).firstMatch
    }

    /// Kennungen aller Karten unter „Heute", jede so oft, wie sie dasteht (zwei Karten mit gleicher Kennung ergeben zwei Eintraege).
    /// Die Liste baut sich beim Blaettern auf, deshalb einmal ganz durch; je Kennung zaehlt die groesste Anzahl in einer Ansicht.
    func alleKarten(file: StaticString = #filePath, line: UInt = #line) -> [String] {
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
    func kartenIn(_ baum: any XCUIElementSnapshot) -> [String: Int] {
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
    func pruefeKarten(_ erwartet: [String], _ wann: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneHeute(file: file, line: line)
        for id in erwartet { XCTAssertTrue(sichtbar(karte(id), timeout: 20), "Karte \(id) fehlt \(wann)", file: file, line: line) }
        XCTAssertEqual(alleKarten(file: file, line: line), erwartet.sorted(), "Karten \(wann)", file: file, line: line)
    }

    func wert(_ element: XCUIElement) -> String? { (try? element.snapshot())?.value as? String }

    /// Wartet auf einen Pruefwert. Nur mit `ausHealth`: Health kommt verzoegert an; bleibt der Wert aus, laedt ein Wechsel in den
    /// Hintergrund einmal neu, im Protokoll sichtbar.
    func erwarteWert(_ id: String, _ teil: String, _ erwartet: String, ausHealth: Bool = false,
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

    func pruefeText(_ id: String, _ teil: String, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(sichtbar(karte(id), timeout: 20), "Karte \(id) fehlt", file: file, line: line)
        _ = measure(timeout: 10) { currentLabel(in_(id, teil)) == text }
        XCTAssertEqual(currentLabel(in_(id, teil)), text, "\(teil) an \(id)", file: file, line: line)
    }

    /// Tippt die Notiz in das Feld der Karte und schliesst die Tastatur.
    func schreibe(_ text: String, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let feld = in_(id, "challengeInlineNote")
        XCTAssertTrue(sichtbar(feld), "Notizfeld fehlt an \(id)", file: file, line: line)
        feld.tap()
        feld.typeText(text + "\n")
    }

    func schliesseAb(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let knopf = in_(id, "challengeCompleteButton")
        XCTAssertTrue(sichtbar(knopf), "Knopf zum Abschliessen fehlt an \(id)", file: file, line: line)
        knopf.tap()
    }
}

// MARK: - Rollen ohne Schwung

extension KettenprobeUITestCase {
    /// Obergrenze der Schritte je Weg; eine Liste endet frueher, weil sich dann nichts mehr bewegt.
    private static let hoechstensSchritte = 40

    /// Was weder Kopfzeile, Zahnrad, Reiterleiste noch Tastatur verdeckt. Ein Blatt verdeckt die Reiterleiste, dann zaehlt sie nicht.
    private func freierBereich() -> CGRect {
        let fenster = app.frame, leiste = app.tabBars.firstMatch, tastatur = app.keyboards.firstMatch
        let zahnrad = app.buttons.matching(identifier: "gearshape").firstMatch
        var oben = fenster.minY + 60, unten = fenster.maxY - 34
        for kopf in app.navigationBars.allElementsBoundByIndex.map(\.frame) where kopf.maxY < fenster.midY { oben = max(oben, kopf.maxY) }
        if zahnrad.exists, zahnrad.isHittable { oben = max(oben, zahnrad.frame.maxY) }
        if leiste.exists, leiste.isHittable { unten = min(unten, leiste.frame.minY) }
        if tastatur.exists, !tastatur.frame.isEmpty { unten = min(unten, tastatur.frame.minY) }
        return CGRect(x: fenster.minX, y: oben, width: fenster.width, height: max(unten - oben, 1))
    }

    /// Zieht den Inhalt um `strecke` (positiv: weiter nach unten in der Liste). Gemessen: langsam rollt er genau um die Strecke weniger 10 pt
    /// Anlauf; ab Tempo 500 bleibt trotz Anhalten Schwung. Am linken Rand, neben den Karten: Dort liegt weder Auswahlrad noch Knopf.
    private func ziehe(_ strecke: CGFloat, in bereich: CGRect) {
        let ursprung = app.coordinate(withNormalizedOffset: .zero)
        let von = ursprung.withOffset(CGVector(dx: 10, dy: bereich.midY + strecke / 2))
        let nach = ursprung.withOffset(CGVector(dx: 10, dy: bereich.midY - strecke / 2))
        von.press(forDuration: 0.05, thenDragTo: nach, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// Lage der Texte und Knoepfe; bleibt sie nach einem Schritt gleich, ist das Ende der Liste erreicht. nil, wenn nicht lesbar.
    private func lage() -> [String]? {
        func flach(_ knoten: any XCUIElementSnapshot) -> [any XCUIElementSnapshot] { [knoten] + knoten.children.flatMap(flach) }
        guard let baum = try? app.snapshot() else { return nil }
        return flach(baum).filter { $0.elementType == .staticText || $0.elementType == .button }
            .map { "\($0.identifier)|\($0.label)|\(Int($0.frame.minY.rounded()))" }
    }

    /// Sucht ein noch nicht geladenes Element: bis zum Anfang der Liste, dann bis zum Ende. Jeder Schritt ist kuerzer als der freie Bereich,
    /// deshalb kann keine Zeile uebersprungen werden. Im Blatt sind die Schritte nach oben klein, sonst schloesse das Ziehen das Blatt.
    private func sucheVonOben(_ element: XCUIElement) -> Bool {
        let leiste = app.tabBars.firstMatch, imBlatt = !(leiste.exists && leiste.isHittable)
        for nachUnten in [false, true] {
            var vorher = lage()
            for _ in 0..<Self.hoechstensSchritte {
                if element.exists { return true }
                let bereich = freierBereich(), schritt = bereich.height * 0.6
                ziehe(nachUnten ? schritt : -(imBlatt ? min(schritt, 100) : schritt), in: bereich)
                let nachher = lage()
                if nachher != nil, nachher == vorher { break }
                vorher = nachher
            }
        }
        return element.exists
    }

    /// Rollt ein vorhandenes Element in dosierten Schritten in den freien Bereich; die Richtung folgt aus seiner Lage. Was hoeher ist als
    /// der Bereich oder am Listenende nicht weiter rollt, muss mit seiner Mitte frei liegen.
    private func legeFrei(_ element: XCUIElement) -> Bool {
        for _ in 0..<Self.hoechstensSchritte {
            guard element.exists else { return false }
            let bereich = freierBereich(), rahmen = element.frame
            let passt = rahmen.height <= bereich.height
            let frei = passt ? rahmen.minY >= bereich.minY && rahmen.maxY <= bereich.maxY : abs(rahmen.midY - bereich.midY) < 30
            if frei { return wartetAntippbar(element, timeout: 2) }
            let weg = rahmen.midY - bereich.midY, grenze = bereich.height * 0.6
            ziehe(max(-grenze, min(grenze, weg + (weg > 0 ? 10 : -10))), in: bereich)
            if element.exists, abs(element.frame.minY - rahmen.minY) < 1 {
                let mitteFrei = rahmen.midY > bereich.minY && rahmen.midY < bereich.maxY
                return mitteFrei && wartetAntippbar(element, timeout: 2)
            }
        }
        return false
    }
}

// MARK: - Gewohnheiten-Liste

extension KettenprobeUITestCase {
    /// Zeile der Liste mit dem gelieferten Namen.
    func zeile(_ name: String) -> XCUIElement { app.cells.containing(.staticText, identifier: name).firstMatch }

    func inZeile(_ name: String, _ teil: String) -> XCUIElement {
        zeile(name).descendants(matching: .any).matching(identifier: teil).firstMatch
    }

    func tippe(_ name: String, _ teil: String, file: StaticString = #filePath, line: UInt = #line) {
        let knopf = inZeile(name, teil)
        XCTAssertTrue(sichtbar(knopf), "\(teil) fehlt in der Zeile '\(name)'", file: file, line: line)
        knopf.tap()
    }

    func zahlen(_ text: String) -> [Int] { text.split { !$0.isASCII || !$0.isNumber }.compactMap { Int($0) } }
}

// MARK: - Health

extension KettenprobeUITestCase {
    /// Erlaubt Health frisch und loescht die eigenen Einheiten der laufenden Woche der App-Uhr. Danach fragt kein Start mehr, und keine
    /// Einheit eines frueheren Laufs fuellt eine Karte. Zwei Starts, weil der Simulator zwei Blaetter nicht zugleich zeigt.
    func erlaubeHealth() {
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
}

// MARK: - Programmkarten und Training

extension KettenprobeUITestCase {
    func karte(_ name: String, _ teil: String) -> XCUIElement { app.meditationElement("workout.programRow.\(name).\(teil)") }

    /// Namen aller Programmkarten (auch der nicht sichtbaren; die Liste ist nicht verzoegert aufgebaut).
    func kartenNamen() -> [String] {
        let vorn = "workout.programRow.", hinten = ".start"
        return app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", vorn, hinten))
            .allElementsBoundByIndex.map { String($0.identifier.dropFirst(vorn.count).dropLast(hinten.count)) }.sorted()
    }

    /// Oeffnet den Workout-Reiter und gibt die Namen der Karten zurueck.
    @discardableResult
    func oeffneProgramme(file: StaticString = #filePath, line: UInt = #line) -> [String] {
        app.tabBars.buttons.element(boundBy: 1).tap()
        XCTAssertNotNil(measure(timeout: 20) { !kartenNamen().isEmpty }, "Keine Programmkarte sichtbar", file: file, line: line)
        return kartenNamen()
    }

    func pruefeProgramme(_ erwartet: [String], _ wann: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneProgramme(file: file, line: line)
        _ = measure(timeout: 15) { kartenNamen() == erwartet.sorted() }
        XCTAssertEqual(kartenNamen(), erwartet.sorted(), "Programmkarten \(wann)", file: file, line: line)
    }

    /// Anmelden und einmal abholen; gibt die Karten ohne jede Lieferung zurueck und laesst die App beendet.
    func anmeldenUndKartenLesen() throws -> [String] {
        try anmelden()
        try holeAb()
        let namen = oeffneProgramme()
        app.terminate()
        return namen
    }

    func training(_ teil: String) -> XCUIElement { app.meditationElement("workout.training.\(teil)") }

    func tippeStart(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let start = karte(name, "start")
        XCTAssertTrue(scrollTo(start), "Karte '\(name)' laesst sich nicht starten", file: file, line: line)
        start.tap()
        app.handleProgramStartHealthPrompts()
    }

    func starteTraining(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        tippeStart(name, file: file, line: line)
        app.dismissHealthSheetIfAny(until: training("roundLabel"))
        XCTAssertTrue(training("roundLabel").waitForExistence(timeout: 60), "Training startet nicht", file: file, line: line)
    }

    func schliesse(_ name: String) {
        training("close").tap()
        warteBisGeschlossen(name)
    }

    /// Wartet, bis das Training zu und die Karte wieder bedienbar ist. Quittiert nur, was nach dem Ende kommt (Hinweis „nicht in
    /// Health gespeichert" oder Anstrengungsblatt), und tippt nie auf „Schliessen".
    func warteBisGeschlossen(_ name: String, frist: TimeInterval = 60, file: StaticString = #filePath, line: UInt = #line) {
        let ueberspringen = app.meditationElement("workout.effort.skip"), start = karte(name, "start")
        let ende = Date().addingTimeInterval(frist)
        while Date() < ende {
            if !training("close").exists, start.exists, start.isHittable { return }
            if ueberspringen.exists, ueberspringen.isHittable { ueberspringen.tap() } else { app.acknowledgeWriteFailedAlertIfAny() }
        }
        XCTFail("Training schliesst sich nach dem Ende nicht", file: file, line: line)
    }

    /// Spielt das nur Sekunden lange Programm und liest den Namen der laufenden Uebung. Beim ersten Start kann die Health-Abfrage den
    /// ganzen Durchgang verdecken; dann folgt genau ein zweiter. Gibt die Zahl der Starts zurueck, jeder zaehlt im Rueckblick.
    func spieleKurzes(_ name: String) -> (starts: Int, uebung: String?) {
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
}

// MARK: - Erinnerungen

extension KettenprobeUITestCase {
    /// `input` eines Erinnerungs-Paars mit der vom Dienst vergebenen Kennung des Ziels; sonst unveraendert.
    func eingabe(_ erinnerung: KettenprobePaar, ziel: Bestellung) throws -> KetteJson {
        var eingabe = erinnerung.input
        var target = try XCTUnwrap(eingabe["target"] as? KetteJson, "\(erinnerung.datei): input.target fehlt")
        XCTAssertNotNil(target["itemId"], "\(erinnerung.datei): Ziel ohne itemId")
        target["itemId"] = ziel.itemId
        eingabe["target"] = target
        return eingabe
    }

    /// Reiter Meditation (dort steht das Zahnrad) → Einstellungen → Erinnerungen, Weg des Nutzers. Die Zeilen zeigt die Liste im
    /// Simulator nur mit `uitest-reminders-list` in `zusatzArgumente`.
    func oeffneErinnerungen(file: StaticString = #filePath, line: UInt = #line) {
        oeffneReiter(0, file: file, line: line)
        let zahnrad = app.buttons.matching(identifier: "gearshape").firstMatch
        XCTAssertTrue(wartetAntippbar(zahnrad, timeout: 30), "Knopf Einstellungen nicht antippbar", file: file, line: line)
        zahnrad.tap()
        let zeile = app.meditationElement("settings.smartReminders")
        XCTAssertTrue(scrollTo(zeile), "Zeile Erinnerungen nicht erreichbar", file: file, line: line)
        zeile.tap()
        XCTAssertTrue(app.switches.firstMatch.waitForExistence(timeout: 15), "Seite Erinnerungen oeffnet nicht", file: file, line: line)
    }

    /// Zeile der Erinnerung mit der vergebenen Kennung.
    func erinnerungsZeile(_ b: Bestellung) -> XCUIElement { app.meditationElement("reminder.row.\(b.itemId)") }

    /// Die Zeile zeigt Titel und Uhrzeit aus dem Paar (Uhrzeit in der Schreibweise des Simulators).
    func pruefeErinnerungszeile(_ b: Bestellung, _ eingabe: KetteJson, file: StaticString = #filePath, line: UInt = #line) throws {
        let titel = try XCTUnwrap(eingabe["title"] as? String), zeit = try XCTUnwrap(eingabe["time"] as? String)
        let teile = zeit.split(separator: ":").compactMap { Int($0) }
        XCTAssertEqual(teile.count, 2, "Uhrzeit nicht lesbar: \(zeit)", file: file, line: line)
        let form = DateFormatter()
        form.timeStyle = .short
        let uhrzeit = form.string(from: self.zeit(0, teile[0], teile[1]))
        XCTAssertTrue(scrollTo(erinnerungsZeile(b)), "Erinnerung '\(titel)' fehlt in der Liste", file: file, line: line)
        let text = currentLabel(erinnerungsZeile(b)) ?? ""
        XCTAssertTrue(text.contains(titel), "Titel '\(titel)' fehlt in '\(text)'", file: file, line: line)
        XCTAssertTrue(text.contains(uhrzeit), "Uhrzeit '\(uhrzeit)' fehlt in '\(text)'", file: file, line: line)
    }
}

// MARK: - Bedienung und Rueckblick der Gewohnheiten (#267, #261; gemeinsam seit #324)

extension KettenprobeUITestCase {
    /// Reiter Tracker, ohne auf die Liste zu warten (`oeffneHeute` wartet).
    func oeffneTracker() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        app.tabBars.buttons.element(boundBy: 2).tap()
        app.dismissHealthSheetIfAny()
    }

    /// Antwortet auf die Karte unter „Heute“: Zahl (nil bei einer reinen Notiz-Karte), optional Notiz, Abschliessen.
    /// Kennungen: challengeCard_card-<itemId>, checkinScale_<n>, challengeInlineNote, challengeCompleteButton, challengeDoneState.
    func beantworte(_ itemId: String, wert: Int?, notiz: String?, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let karte = app.meditationElement("challengeCard_card-\(itemId)")
        XCTAssertTrue(karte.waitForExistence(timeout: 30) || scrollTo(karte, timeout: 0), "Karte \(itemId) fehlt unter Heute", file: file, line: line)
        func innen(_ id: String) -> XCUIElement { karte.descendants(matching: .any).matching(identifier: id).firstMatch }
        if let wert {
            let zahl = innen("checkinScale_\(wert)")
            XCTAssertTrue(zahl.waitForExistence(timeout: 10), "checkinScale_\(wert) fehlt", file: file, line: line)
            if !zahl.isHittable { scrollTo(zahl) }
            zahl.tap()
        }
        if let notiz {
            let feld = innen("challengeInlineNote")
            XCTAssertTrue(feld.waitForExistence(timeout: 10), "challengeInlineNote fehlt", file: file, line: line)
            if !feld.isHittable { scrollTo(feld) }
            feld.tap()
            feld.typeText(notiz)
        }
        let abschliessen = innen("challengeCompleteButton")
        XCTAssertTrue(abschliessen.waitForExistence(timeout: 10), "challengeCompleteButton fehlt", file: file, line: line)
        if !abschliessen.isHittable { scrollTo(abschliessen) }
        abschliessen.tap()
        // Bestaetigung nur abwarten (kein Befund): ob die Antwort ankommt, beweist allein der Rueckblick am Dienst.
        let erledigt = innen("challengeDoneState")
        // Eine Abfrage, die kein Attribut eines evtl. verschwundenen Elements liest (sonst "Failed to get matching snapshot").
        let nochGewaehlt = karte.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND selected == true", "checkinScale_\(wert ?? 0)")).firstMatch
        _ = measure(timeout: 10) { erledigt.exists || (wert != nil && !nochGewaehlt.exists) }
    }

    /// Zeile der Gewohnheit in der Tracker-Liste (gefunden ueber den gelieferten Namen) und ihr Stufen-Knopf `generic_<icon>`.
    func tippeStufe(zeile name: String, symbol: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let zeile = self.zeile(name)
        if !zeile.waitForExistence(timeout: 20) { scrollTo(zeile, timeout: 0) }
        XCTAssertTrue(zeile.exists, "Zeile '\(name)' steht nicht in der Tracker-Liste", file: file, line: line)
        let knopf = zeile.descendants(matching: .any)["generic_\(symbol)"].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "generic_\(symbol) fehlt in der Zeile", file: file, line: line)
        // #229 Runde 8: dosiert frei hinlegen (#262) statt isHittable direkt nach swipeUp (ungueltiger Aktivierungspunkt).
        XCTAssertTrue(scrollTo(knopf), "generic_\(symbol) laesst sich nicht frei hinlegen", file: file, line: line)
        knopf.tap()
        app.dismissHealthSheetIfAny()
    }

    /// Plus-Knopf der Zaehler-Zeile (Symbolkennung `plus.circle.fill`).
    func tippePlus(zeile name: String, mal anzahl: Int, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let zeile = self.zeile(name)
        if !zeile.waitForExistence(timeout: 20) { scrollTo(zeile, timeout: 0) }
        let knopf = zeile.buttons["plus.circle.fill"].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "Plus-Knopf fehlt in der Zeile '\(name)'", file: file, line: line)
        // #229 Runde 8: dosiert frei hinlegen (#262) statt isHittable direkt nach swipeUp (ungueltiger Aktivierungspunkt).
        XCTAssertTrue(scrollTo(knopf), "Plus-Knopf in der Zeile '\(name)' laesst sich nicht frei hinlegen", file: file, line: line)
        for _ in 0..<anzahl { knopf.tap() }
    }

    /// Schliesst den Impuls des Tages ab (Blatt mit Notiz): Karte `challengeCard_<id>`, `challengeCompleteButton`, `challengeSheetNote`,
    /// `challengeSheetConfirm`.
    func schliesseImpulsAb(_ itemId: String, notiz: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let karte = app.meditationElement("challengeCard_\(itemId)")
        XCTAssertTrue(karte.waitForExistence(timeout: 30) || scrollTo(karte, timeout: 0), "Karte \(itemId) fehlt unter Heute", file: file, line: line)
        let knopf = karte.descendants(matching: .any).matching(identifier: "challengeCompleteButton").firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "challengeCompleteButton fehlt", file: file, line: line)
        if !knopf.isHittable { scrollTo(knopf) }
        knopf.tap()
        let feld = app.meditationElement("challengeSheetNote")
        XCTAssertTrue(feld.waitForExistence(timeout: 10), "challengeSheetNote fehlt: das Blatt oeffnet nicht", file: file, line: line)
        feld.tap()
        feld.typeText(notiz)
        let bestaetigen = app.meditationElement("challengeSheetConfirm")
        XCTAssertTrue(bestaetigen.waitForExistence(timeout: 10), "challengeSheetConfirm fehlt", file: file, line: line)
        bestaetigen.tap()
        let erledigt = karte.descendants(matching: .any).matching(identifier: "challengeDoneState").firstMatch
        _ = measure(timeout: 10) { erledigt.exists }
    }

    /// Beantwortet die Frage des Tages in der Karte (Feld `challengeInlineNote`, `challengeCompleteButton`).
    func beantworteFrage(_ itemId: String, notiz: String, file: StaticString = #filePath, line: UInt = #line) {
        oeffneTracker()
        let karte = app.meditationElement("challengeCard_\(itemId)")
        XCTAssertTrue(karte.waitForExistence(timeout: 30) || scrollTo(karte, timeout: 0), "Karte \(itemId) fehlt unter Heute", file: file, line: line)
        let feld = karte.descendants(matching: .any).matching(identifier: "challengeInlineNote").firstMatch
        XCTAssertTrue(feld.waitForExistence(timeout: 10), "challengeInlineNote fehlt: heute steht keine Frage an", file: file, line: line)
        if !feld.isHittable { scrollTo(feld) }
        feld.tap()
        feld.typeText(notiz)
        let knopf = karte.descendants(matching: .any).matching(identifier: "challengeCompleteButton").firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "challengeCompleteButton fehlt", file: file, line: line)
        if !knopf.isHittable { scrollTo(knopf) }
        knopf.tap()
        let erledigt = karte.descendants(matching: .any).matching(identifier: "challengeDoneState").firstMatch
        _ = measure(timeout: 10) { erledigt.exists }
    }

    func rueckblick() throws -> KetteJson { try gelesen("history") }

    /// Vergleicht die Zeile mit der Erwartung; Abweichung scheitert mit dem Rueckblick im Text.
    func pruefeZeile(_ id: String, _ erwartet: KetteJson, _ meldung: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let ist = try rueckblick()
        if let abweichung = RueckwegVergleich.abweichung(ist, id: id, erwartet: erwartet) {
            XCTFail("\(meldung):\n\(abweichung)\nhistory.trackers: \(String(describing: ist["trackers"]))", file: file, line: line)
        }
    }

    /// Fragt `history` bis zu 30 Sekunden ab, bis die Zeile der Erwartung entspricht; die App wird dabei nicht angefasst.
    func warteAufZeile(_ id: String, _ erwartet: KetteJson, _ meldung: String, frist: TimeInterval = 30,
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

    func status(_ name: String, _ modus: String) -> String {
        sichtbar(zeile(name))
        return currentLabel(inZeile(name, "trackerStatus_\(modus)")) ?? ""
    }

    /// Oeffnet im Kalender das Tagesblatt des Stichtags.
    func oeffneTagesblatt(file: StaticString = #filePath, line: UInt = #line) {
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

    /// Die Gewohnheit steht mit ihrem Namen im Tagesblatt, mit Eintrag von heute (`filled`; ohne Eintrag `empty`). `nurName`: Eine Karte, die
    /// sich selbst fuellt, hat keinen eigenen Eintrag.
    func pruefeEintragImTagesblatt(_ name: String, nurName: Bool = false, file: StaticString = #filePath, line: UInt = #line) {
        let vorn = "dayDetail.habitRow."
        let reihe = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", vorn))
            .containing(.staticText, identifier: name).firstMatch
        for _ in 0..<6 where !reihe.exists { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(reihe.exists, "'\(name)' fehlt im Tagesblatt", file: file, line: line)
        guard reihe.exists, !nurName else { return }
        let uuid = String(reihe.identifier.dropFirst(vorn.count))
        XCTAssertEqual(wert(app.meditationElement("dayDetail.habitValue.\(uuid)")), "filled", "'\(name)' ohne Eintrag im Tagesblatt",
                       file: file, line: line)
    }
}

extension XCUIApplication {
    /// Zustimmung auf der Claude-Seite (#338): schaltet ein, falls aus; wahr, wenn der Schalter danach an ist.
    func schalteClaudeZustimmungEin() -> Bool { stelleClaudeZustimmung(an: true) }

    /// Tippt den Schalter selbst, nicht die ganze Zeile.
    func stelleClaudeZustimmung(an: Bool) -> Bool {
        let zeile = switches.matching(identifier: "claudeSettings.consentToggle").firstMatch
        let soll = an ? "1" : "0"
        _ = zeile.waitForExistence(timeout: 10)
        for _ in 0..<8 where !(zeile.exists && zeile.isHittable) { swipeUp() }
        guard zeile.exists else { return false }
        if zeile.value as? String == soll { return true }
        let knopf = zeile.switches.firstMatch
        (knopf.exists ? knopf : zeile).tap()
        let erreicht = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", soll), object: zeile)
        return XCTWaiter().wait(for: [erreicht], timeout: 5) == .completed
    }
}
