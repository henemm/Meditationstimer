//
//  KettenprobeMeditationUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #259 (S13 Schnitt 1). Spec: docs/specs/features/feature-259-kettenprobe-meditation.md, Test Plan.
//  Aufruf: Scripts/kettenprobe.sh KettenprobeMeditationUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//
//  Je Test ein neues Konto; Werkzeug am laufenden Dienst → Anmeldung → Abholen → Abspielen → Rueckmeldung.
//  Erwartete Werte stammen aus den Paaren des Vertrags, nie aus festem sichtbarem Text; keine Sprache wird erzwungen.
//

import XCTest

final class KettenprobeMeditationUITests: KettenprobeUITestCase {

    private var holdTap: XCUIElement { app.meditationElement("atem.session.holdTap") }

    /// Restzeit der Stille liegt kurz nach dem Start knapp unter `sekunden`.
    private func pruefeRestzeit(_ sekunden: Int, file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(remaining.waitForExistence(timeout: 10), "Restzeit atem.session.remaining fehlt", file: file, line: line)
        let rest = try XCTUnwrap(remainingSeconds(), "Restzeit nicht lesbar: \(currentLabel(remaining) ?? "-")", file: file, line: line)
        XCTAssertTrue((sekunden - 20...sekunden).contains(rest), "Restzeit soll bei \(sekunden) s beginnen, ist \(rest) s", file: file, line: line)
    }

    private func ersteSekunden(_ inhalt: KetteJson) throws -> Int {
        try XCTUnwrap(sections(inhalt).first?["seconds"] as? Int, "Paar ohne seconds im ersten Abschnitt")
    }

    /// Felder von `liveactivity.held` (`kind`, `label`, `paused`); nil, solange keine Live Activity laeuft.
    private func gehalten() -> [String: String]? {
        guard let wert = (try? app.meditationElement("liveactivity.held").snapshot())?.value as? String, wert != "none" else { return nil }
        var felder: [String: String] = [:]
        for paar in wert.split(separator: "|") {
            let teile = paar.split(separator: "=", maxSplits: 1).map(String.init)
            if teile.count == 2 { felder[teile[0]] = teile[1] }
        }
        return felder
    }

    /// Wim-Hof-Folge: Gesamtzahl der Abschnitte, Position (1-basiert) und Beginn (Sekunden) des ersten Haltens bis Tippen.
    private func halten(_ inhalt: KetteJson) throws -> (total: Int, position: Int, sekundenDavor: Int) {
        let index = try XCTUnwrap(sections(inhalt).firstIndex { $0["untilTap"] as? Bool == true }, "Paar ohne Halten bis Tippen")
        let davor = (0..<index).reduce(0) {
            $0 + roundSeconds(inhalt, section: $1) * max((sections(inhalt)[$1]["rounds"] as? Int) ?? 1, 1)
        }
        return (resolvedCount(inhalt), index + 1, davor)
    }

    // MARK: - AC-1, AC-18, AC-20: Anmeldung am Dienst

    /// Verhalten: Given ein neues Konto, When der Nutzer sich anmeldet, Then hat das Konto am Dienst genau eine Sitzung; sie
    /// uebersteht den Neustart der App (Schluesselbund) ohne neue Anmeldung, und die App gleicht sich damit ab.
    func testAC01_18_20_AnmeldungErreichtDienstUndUeberstehtNeustart() throws {
        try anmelden()
        XCTAssertNil(try abschriftZeit(), "Vor dem ersten Abholen darf es keine Abschrift geben")
        try holeAb()
        pruefeAngemeldet()
        XCTAssertEqual(try sitzungen(), 1, "Neustart darf keine neue Sitzung anlegen oder die alte beenden")
    }

    // MARK: - AC-2: Lieferprobe

    /// Verhalten: Given angemeldet, When Claude „Zazen 25" liefert, Then wartet die Lieferung, erscheint nach dem Abholen
    /// ohne Zutun unter Meditationen, laesst sich starten und steht am Dienst auf `accepted`.
    func testAC02_ZazenKommtAnUndIstStartbar() throws {
        let paar = try KettenprobePaar("s4-zazen-25.json")
        let name = try paar.name()
        try anmelden()
        try holeAb()
        pruefeKeineZeile(name)
        app.terminate()

        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)

        pruefeZeile(name)
        try start(name)
        expectLive(["section": "1/\(resolvedCount(paar.input))", "ended": "0"], within: 10, "Zazen laeuft")
        try pruefeRestzeit(try ersteSekunden(paar.input))
        endSession()

        // Die App fuehrt den Inhalt unter der Kennung des Dienstes (Abschrift).
        let gezeigt = try gelesen("show", ["id": bestellung.itemId])
        XCTAssertEqual((gezeigt["item"] as? KetteJson)?["name"] as? String, name, "Abschrift der App: \(gezeigt)")
    }

    // MARK: - AC-6, AC-14: Aendern und Zuruecknehmen

    /// Verhalten: Given Zazen 25 ist da, When Claude aendert und danach zuruecknimmt, Then zeigt die App nach dem jeweils
    /// naechsten Abholen neuen Namen und neue Dauer bzw. nichts mehr.
    func testAC06_14_AendernUndZuruecknehmen() throws {
        let paar = try KettenprobePaar("s4-zazen-25.json")
        let alt = try paar.name()
        var aenderung = try paar.eingabe("update")
        let felder = try XCTUnwrap(aenderung["fields"] as? KetteJson, "update.input.fields fehlt")
        let neu = try XCTUnwrap(felder["name"] as? String)
        XCTAssertNotEqual(alt, neu, "update soll den Namen aendern")
        XCTAssertNotEqual(try ersteSekunden(paar.input), try ersteSekunden(felder), "update soll die Dauer aendern")

        try anmelden()
        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)
        pruefeZeile(alt)
        app.terminate()

        aenderung["itemId"] = bestellung.itemId  // einzige Ergaenzung: die vom Dienst vergebene Kennung
        let geaendert = try gelesen("item_update", aenderung)
        XCTAssertEqual(geaendert["itemId"] as? String, bestellung.itemId)
        let zweite = try XCTUnwrap(geaendert["deliveryId"] as? String, "item_update ohne deliveryId: \(geaendert)")
        try pruefeWartet(zweite)
        try holeAb(zweite)
        pruefeZeile(neu)
        pruefeKeineZeile(alt)
        try start(neu)
        try pruefeRestzeit(try ersteSekunden(felder))
        endSession()
        app.terminate()

        var ruecknahme = try paar.eingabe("withdraw")
        ruecknahme["itemId"] = bestellung.itemId
        let zurueck = try gelesen("item_withdraw", ruecknahme)
        let dritte = try XCTUnwrap(zurueck["deliveryId"] as? String, "item_withdraw ohne deliveryId: \(zurueck)")
        try pruefeWartet(dritte)
        try holeAb(dritte)
        pruefeKeineZeile(neu)
        pruefeKeineZeile(alt)
    }

    // MARK: - AC-7, AC-16: aeltere App

    /// Verhalten: Given die App nimmt nur Fassung 1 an, When eine Lieferung der Fassung 2 bereitliegt, Then kommt sie trotz
    /// Abholen nicht an, bleibt `waiting` und nennt in `note` den Grund; nimmt die App auch Fassung 2 an, kommt sie an.
    func testAC07_16_AeltereAppLaesstLieferungMitHinweisWarten() throws {
        let paar = try KettenprobePaar("s5-koerperreise-am-abend.json")
        let name = try paar.name()
        try anmelden(fassungen: "1")
        let bestellung = try liefere(paar)

        try holeAb(fassungen: "1")
        pruefeKeineZeile(name)
        let wartend = try lieferstatus(bestellung.deliveryId)
        XCTAssertEqual(wartend["state"] as? String, "waiting", "Aeltere App darf die Lieferung nicht bekommen: \(wartend)")
        let hinweis = try XCTUnwrap(wartend["note"] as? String, "Wartende Lieferung nennt keinen Grund (note): \(wartend)")
        XCTAssertTrue(hinweis.contains("Fassung 2"), "note nennt die Fassung nicht: \(hinweis)")

        try holeAb(bestellung.deliveryId)
        pruefeZeile(name)
        XCTAssertNil(try lieferstatus(bestellung.deliveryId)["note"], "Angenommene Lieferung braucht keinen Hinweis mehr")
    }

    // MARK: - AC-8: Ablehnung

    /// Verhalten: When Claude eine ungueltige Meditation liefert, Then nennt der Dienst Feldpfad und Ausweg, nichts wartet, und
    /// die Liste in der App ist nach dem Abholen unveraendert. Ungueltiger Wert und Pfad aus `Contracts/deliveries/invalid/`.
    func testAC08_UngueltigeLieferungAendertNichts() throws {
        let url = ChainDelivery.directory().deletingLastPathComponent()
            .appendingPathComponent("invalid/breath-silence-seconds-3601.json")
        let beispiel = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? KetteJson)
        let falsch = try XCTUnwrap((beispiel["delivery"] as? KetteJson)?["items"] as? [KetteJson]).first
        let wert = try ersteSekunden(try XCTUnwrap(falsch))
        let pfad = try XCTUnwrap(((beispiel["expected"] as? KetteJson)?["errors"] as? [KetteJson])?.first?["path"] as? String)

        let paar = try KettenprobePaar("s4-zazen-25.json")
        var eingabe = paar.input
        var abschnitte = sections(eingabe)
        abschnitte[0]["seconds"] = wert
        eingabe["sections"] = abschnitte

        try anmelden()
        try holeAb()
        XCTAssertNotNil(measure(timeout: 20) { !zeilenNamen().isEmpty }, "Liste Meditationen ist leer")
        let vorher = zeilenNamen()
        app.terminate()

        let antwort = try werkzeug(paar.tool, eingabe)
        XCTAssertTrue(antwort.isError, "Dienst nimmt ungueltige Lieferung an: \(antwort.text)")
        XCTAssertTrue(antwort.text.contains(pfad), "Antwort nennt den Feldpfad \(pfad) nicht: \(antwort.text)")
        let ausweg = antwort.text.components(separatedBy: "Ausweg:").dropFirst().first?.trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertFalse((ausweg ?? "").isEmpty, "Antwort nennt keinen Ausweg: \(antwort.text)")
        XCTAssertEqual((try gelesen("delivery_status")["deliveries"] as? [KetteJson])?.count, 0, "Abgelehntes darf nicht bereitliegen")

        try holeAb()
        pruefeKeineZeile(try paar.name())
        XCTAssertEqual(zeilenNamen(), vorher, "Liste Meditationen hat sich geaendert")
    }

    // MARK: - AC-10: Inhalte ueber die Kette

    /// Verhalten (a): Der gelieferte Satz des ersten Abschnitts steht waehrend der Sitzung unter dem Ring.
    func testAC10a_SatzJeAbschnittErscheint() throws {
        let paar = try KettenprobePaar("s5-koerperreise-am-abend.json")
        let satz = try XCTUnwrap(sections(paar.input).first?["text"] as? String, "Paar ohne Satz")
        try anmelden()
        try holeAb(try liefere(paar).deliveryId)
        try start(try paar.name())
        XCTAssertTrue(sectionText.waitForExistence(timeout: 10), "Satz atem.session.sectionText fehlt")
        XCTAssertEqual(currentLabel(sectionText), satz)
        endSession()
    }

    /// Verhalten (b): Wim-Hof-Runden laufen bis ins Halten bis Tippen, es laeuft nicht von selbst ab, und ein Tipp fuehrt zum
    /// naechsten Abschnitt.
    func testAC10b_HaltenBisTippenFuehrtWeiter() throws {
        let paar = try KettenprobePaar("s2-wim-hof-runden.json")
        let folge = try halten(paar.input)
        try anmelden()
        try holeAb(try liefere(paar).deliveryId)
        try start(try paar.name())
        expectLive(["kind": "timed", "section": "1/\(folge.total)"], within: 10, "Erster Abschnitt")
        XCTAssertFalse(holdTap.exists, "Halten darf im ersten Abschnitt noch nicht da sein")

        let halt = ["kind": "hold", "section": "\(folge.position)/\(folge.total)"]
        expectLive(halt, within: TimeInterval(folge.sekundenDavor + 20), "Halten bis Tippen")
        XCTAssertTrue(wartetAntippbar(holdTap, timeout: 5), "Tipp-Flaeche atem.session.holdTap nicht antippbar")
        pause(4)  // laenger als die Tipp-Sperre von 1 s
        expectLive(halt, within: 1, "Halten laeuft nicht von selbst ab")
        holdTap.tap()
        expectLive(["kind": "timed", "section": "\(folge.position + 1)/\(folge.total)"], within: 5, "Naechster Abschnitt nach dem Tipp")
        XCTAssertTrue(waitUntilGone(holdTap, timeout: 5), "Tipp-Flaeche bleibt nach dem Halten stehen")
        endSession()
    }

    /// Verhalten (c): Der Sperrbildschirm haelt denselben Abschnitt wie die Sitzung, erst den laufenden, dann das Halten.
    func testAC10c_SperrbildschirmHaeltGemeldetenZustand() throws {
        let paar = try KettenprobePaar("s11-wim-hof-sperrbildschirm.json")
        let folge = try halten(paar.input)
        try anmelden()
        try holeAb(try liefere(paar).deliveryId)
        try start(try paar.name())
        expectLive(["kind": "timed", "section": "1/\(folge.total)"], within: 10, "Erster Abschnitt")

        /// Position und Gesamtzahl stehen als ganze Zahlen im Text, gleich in welcher Sprache („9" nicht in „19").
        func pruefeGehalten(_ kind: String, position: Int, timeout: TimeInterval) {
            let passt = measure(timeout: timeout) {
                guard let g = gehalten(), g["kind"] == kind, g["paused"] == "0", let text = g["label"] else { return false }
                let zahlen = text.split { !$0.isASCII || !$0.isNumber }.compactMap { Int($0) }
                return zahlen.contains(position) && zahlen.contains(folge.total) && text == currentLabel(sectionLabel)
            }
            XCTAssertNotNil(passt, "Sperrbildschirm soll \(kind) und '\(currentLabel(sectionLabel) ?? "-")' halten, haelt: \(gehalten() ?? [:])")
        }
        pruefeGehalten("timed", position: 1, timeout: 20)
        expectLive(["kind": "hold", "section": "\(folge.position)/\(folge.total)"],
                   within: TimeInterval(folge.sekundenDavor + 20), "Halten bis Tippen")
        pruefeGehalten("hold", position: folge.position, timeout: 10)
        endSession()
    }

    // MARK: - AC-15, AC-22: bis zum Ende, Neustart, Rueckblick

    /// Verhalten: „Kurze Stille" laeuft ueber beide Abschnitte bis zum Ende und schliesst sich; nach dem Neustart ist sie noch
    /// da, und Claude sieht die Einheit im Rueckblick.
    func testAC15_22_BisZumEndeNeustartUndRueckblick() throws {
        let paar = try KettenprobePaar("zusatz-s4-stille-kurz.json")
        let name = try paar.name()
        let dauer = silenceSeconds(paar.input), erster = try ersteSekunden(paar.input), total = resolvedCount(paar.input)
        XCTAssertEqual(total, 2, "Paar soll zwei Abschnitte haben")
        try anmelden()
        let bestellung = try liefere(paar)
        try holeAb(bestellung.deliveryId)
        let einheiten = { try self.gelesen("history")["sessions"] as? [KetteJson] ?? [] }
        XCTAssertEqual(try einheiten().count, 0, "Vor der Sitzung darf der Rueckblick leer sein")

        try start(name)
        expectLive(["section": "1/\(total)"], within: 5, "Abschnitt 1")
        expectLive(["section": "2/\(total)"], within: TimeInterval(erster + 10), "Wechsel in Abschnitt 2")
        XCTAssertTrue(waitUntilGone(liveStep, timeout: TimeInterval(dauer - erster + 30)), "Sitzung schliesst sich am Ende nicht")
        XCTAssertTrue(scrollTo(rowInfo(name)), "Nach dem Ende ist die Liste nicht wieder bedienbar")

        try holeAb()
        pruefeZeile(name)
        let gefunden = try einheiten()
        XCTAssertEqual(gefunden.count, 1, "Rueckblick soll genau eine Einheit zeigen: \(gefunden)")
        let einheit = try XCTUnwrap(gefunden.first)
        XCTAssertEqual(einheit["programId"] as? String, bestellung.itemId, "Einheit traegt nicht die Kennung des Dienstes")
        XCTAssertEqual(einheit["programName"] as? String, name)
        XCTAssertEqual(einheit["completed"] as? Bool, true, "Einheit gilt als abgebrochen")
        let sekunden = try XCTUnwrap(einheit["durationSeconds"] as? Int)
        XCTAssertTrue((dauer - 2...dauer + 8).contains(sekunden), "Dauer soll \(dauer) s sein, ist \(sekunden) s")
    }

    // MARK: - AC-23: Netzfehler

    /// Verhalten: Given gueltige Sitzung, When der Dienst nicht erreichbar ist, Then wartet die Lieferung, Vorhandenes bleibt,
    /// die App ist bedienbar und angemeldet; ist der Dienst wieder da, kommt die Lieferung an.
    func testAC23_ToterDienstVerliertNichts() throws {
        let vorhanden = try KettenprobePaar("s4-zazen-25.json"), spaeter = try KettenprobePaar("zusatz-s4-stille-kurz.json")
        let alt = try vorhanden.name(), neu = try spaeter.name()
        try anmelden()
        try holeAb(try liefere(vorhanden).deliveryId)
        pruefeZeile(alt)
        app.terminate()
        let bestellung = try liefere(spaeter)
        let abschrift = try abschriftZeit()

        let tot = try toteAdresse()
        let port = UInt16(try XCTUnwrap(tot.port))
        starte(adresse: tot)
        pruefeZeile(alt)
        pruefeKeineZeile(neu)
        try start(alt)
        endSession()
        pruefeAngemeldet()
        XCTAssertTrue(istTot(port), "Port \(port) wurde waehrend des Tests belegt: Aussage ungueltig")
        try pruefeWartet(bestellung.deliveryId)
        XCTAssertEqual(try abschriftZeit(), abschrift, "App hat trotz toter Adresse den Dienst erreicht")
        XCTAssertEqual(try sitzungen(), 1, "Netzfehler darf die Sitzung nicht beenden")

        try holeAb(bestellung.deliveryId)
        pruefeZeile(neu)
        pruefeZeile(alt)
        XCTAssertEqual(try sitzungen(), 1, "Es darf keine neue Anmeldung noetig gewesen sein")
    }
}
