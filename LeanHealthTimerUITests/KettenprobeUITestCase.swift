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
}

class KettenprobeUITestCase: KetteMeditationBasis {
    private(set) var dienst: URL!
    /// Frisches Konto je Test (`POST /test/neu`).
    private(set) var konto = ""
    /// Feste App-Uhr jedes folgenden Starts; nil = echte Zeit.
    var uhr: Date?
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

    private final class Ablage: @unchecked Sendable {
        var daten: Data?
        var status = 0
        var fehler: (any Error)?
    }

    /// Ersetzt den Aufbau der Basis bewusst ganz (kein `super`): deren Aufraeumen speist eine Ruecknahme ein.
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        guard let text = ProcessInfo.processInfo.environment["KETTE_URL"], !text.isEmpty else {
            throw XCTSkip("KETTE_URL fehlt: Pruefdienst laeuft nicht. Aufruf nur ueber Scripts/kettenprobe.sh")
        }
        dienst = try XCTUnwrap(URL(string: text), "KETTE_URL ist keine Adresse: \(text)")
        XCTAssertEqual(dienst.host(), "127.0.0.1", "KETTE_URL muss auf den eigenen Rechner zeigen: \(text)")
        let antwort = try http("POST", "test/neu")
        XCTAssertEqual(antwort.status, 200, "POST /test/neu: \(antwort.json)")
        konto = try XCTUnwrap(antwort.json["konto"] as? String, "POST /test/neu liefert kein Konto: \(antwort.json)")
    }

    override func tearDown() {
        if app != nil, app.state != .notRunning { app.terminate() }
        super.tearDown()
    }

    /// Sperre: Der Einspeiseweg der Basis (auch ueber `deliver`, `withdraw`) ist in der Kettenprobe verboten.
    override func launch(delivery: String? = nil, dismissHealth: Bool = true, extra: [String] = []) {
        XCTFail("Die Kettenprobe startet die App nur ueber starte(...), nie mit einer eingespeisten Lieferung")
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
        app.launchArguments = ["enable-testing", "uitest-service", "uitest-disk-store"] + (leer ? ["uitest-reset-store"] : [])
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
    /// das Konto am Dienst ohne Sitzung sein, danach genau eine Sitzung haben. Laesst die App beendet zurueck.
    func anmelden(fassungen: String = "1,2", file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(try sitzungen(), 0, "Neues Konto hat schon eine Sitzung", file: file, line: line)
        starte(leer: true, fassungen: fassungen, file: file, line: line)
        oeffneClaudeSeite(file: file, line: line)
        let knopf = app.meditationElement("claudeSettings.signInStandIn")
        XCTAssertTrue(wartetAntippbar(knopf, timeout: 15), "Anmeldeknopf fehlt: App startet nicht abgemeldet", file: file, line: line)
        knopf.tap()
        XCTAssertTrue(wartetAntippbar(app.meditationElement("claudeSettings.signOut"), timeout: 30),
                      "App ist nach dem Tipp nicht angemeldet, Hinweis: \(currentLabel(app.meditationElement("claudeSettings.hint")) ?? "-")",
                      file: file, line: line)
        XCTAssertEqual(try sitzungen(), 1, "Die Anmeldung kam nicht am Pruefdienst an", file: file, line: line)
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
