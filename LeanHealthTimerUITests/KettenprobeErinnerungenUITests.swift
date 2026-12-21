//
//  KettenprobeErinnerungenUITests.swift
//  LeanHealthTimerUITests
//
//  #262 (S13 Schnitt 4, Teil von #230). Spec: docs/specs/fast/feat-262-kettenprobe-abschluss.md.
//  Aufruf: Scripts/kettenprobe.sh KettenprobeErinnerungenUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//
//  Je Test ein neues Konto; Werkzeug am laufenden Dienst → Anmeldung → Abholen → Mitteilung beim System → Tipp → Inhalt.
//  Alles laeuft nach der echten Uhr, denn die Mitteilungen plant das System. Vom `input` der Paare weichen nur die vergebenen Kennungen ab
//  und, wo der Test es nennt, die Uhrzeit; `testAC13_ErledigtEntfaellt` nimmt ausserdem die Tage der taeglichen Erinnerung.
//

import XCTest

final class KettenprobeErinnerungenUITests: KettenprobeUITestCase {

    override func setUpWithError() throws {
        try super.setUpWithError()
        zusatzArgumente = Self.erinnerungsArgumente
    }

    private func uhrzeit(_ zeitpunkt: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: zeitpunkt)
        return String(format: "%02d:%02d", c.hour!, c.minute!)
    }

    // MARK: - AC-5, AC-21: echte Mitteilung

    /// Verhalten: Given „Zazen 25" ist geliefert, When Claude die Erinnerung mit der festen Kennung aus dem Paar schickt, Then lehnt der
    /// Dienst ab und nichts kommt dazu; mit der vergebenen Kennung kommt sie an. When Henning die Erinnerungen einschaltet und die Mitteilung
    /// des Systems antippt, Then oeffnet die App „Meditationen" mit genau dieser Zeile gerahmt, und nichts startet.
    func testAC05_21_EchteMitteilungOeffnetDenInhalt() throws {
        let paar = try KettenprobePaar("s10b-zazen-25-2000.json"), (werkzeugName, meditation) = try inhalt(zu: paar)
        let name = try XCTUnwrap(meditation["name"] as? String)
        erlaubeMitteilungen()
        erlaubeHealth()
        zusatzArgumente = []  // ohne Pruefwege: den Schalter tippt der Test selbst an
        try anmelden()
        let inhaltB = try bestelle(werkzeugName, meditation)
        try pruefeFesteKennungAbgelehnt(paar, wartend: [inhaltB.deliveryId])

        let minute = Calendar.current.dateInterval(of: .minute, for: Date().addingTimeInterval(240))!.start
        let erinnerung = try liefereErinnerung(paar, an: inhaltB, aendern: ["time": uhrzeit(minute)])
        try holeAb(alle: [inhaltB, erinnerung.bestellung])
        pruefeZeile(name)
        schalteErinnerungenEin()
        try pruefeErinnerungszeile(erinnerung.bestellung, erinnerung.eingabe)
        bild("Erinnerungen eingeschaltet")

        starte()
        oeffneHeute()  // anderer Reiter, damit der Wechsel sichtbar ist
        XCTAssertLessThan(Date(), minute, "Aufbau dauerte zu lange, die Mitteilung kam schon")
        XCUIDevice.shared.press(.home)
        let titel = try XCTUnwrap(paar.input["title"] as? String), text = try XCTUnwrap(paar.input["message"] as? String)
        let mitteilung = Self.springboard.descendants(matching: .any).matching(identifier: "NotificationShortLookView").firstMatch
        XCTAssertTrue(mitteilung.waitForExistence(timeout: max(0, minute.timeIntervalSinceNow) + 30), "Mitteilung '\(text)' erscheint nicht")
        let gezeigt = currentLabel(mitteilung) ?? ""
        let aufnahme = XCTAttachment(screenshot: XCUIScreen.main.screenshot())  // sofort: das Banner steht nur kurz
        aufnahme.name = "Mitteilung des Systems"
        aufnahme.lifetime = .keepAlways
        add(aufnahme)
        mitteilung.tap()
        XCTAssertTrue(gezeigt.contains(titel) && gezeigt.contains(text), "Mitteilung zeigt '\(gezeigt)' statt '\(titel)', '\(text)'")
        pruefeGerahmt(inhaltB.itemId, reiter: 0, element: app.meditationElement("atem.row.\(name).start"), name)
        bild("Nach dem Tipp: Zazen 25 gerahmt")
    }

    private func pruefeFesteKennungAbgelehnt(_ paar: KettenprobePaar, wartend: [String]) throws {
        let abgelehnt = try werkzeug(paar.tool, paar.input)
        XCTAssertTrue(abgelehnt.isError, "Dienst nimmt die feste Kennung an: \(abgelehnt.text)")
        XCTAssertTrue(abgelehnt.text.contains("target.itemId"), "Ablehnung nennt den Feldpfad nicht: \(abgelehnt.text)")
        let ausweg = abgelehnt.text.components(separatedBy: "Ausweg:").dropFirst().first?.trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertFalse((ausweg ?? "").isEmpty, "Ablehnung nennt keinen Ausweg: \(abgelehnt.text)")
        let liste = try gelesen("delivery_status")["deliveries"] as? [KetteJson] ?? []
        XCTAssertEqual(liste.compactMap { $0["deliveryId"] as? String }, wartend, "Abgelehntes darf nicht bereitliegen")
    }

    /// Einstellungen → Erinnerungen → Schalter, wie Henning. Der Schalter steht anfangs auf aus und ist frei, weil alles erlaubt ist.
    private func schalteErinnerungenEin() {
        oeffneErinnerungen()
        let schalter = app.switches.firstMatch
        XCTAssertNotNil(measure(timeout: 15) { schalter.isEnabled }, "Schalter ist gesperrt, obwohl alles erlaubt ist")
        XCTAssertEqual(wert(schalter), "0", "Erinnerungen sind schon eingeschaltet")
        let knopf = schalter.switches.firstMatch  // der Schalter selbst, nicht die ganze Zeile
        (knopf.exists ? knopf : schalter).tap()
        app.dismissHealthSheetIfAny()
        XCTAssertNotNil(measure(timeout: 10) { wert(schalter) == "1" }, "Schalter laesst sich nicht einschalten")
    }

    // MARK: - AC-13: jedes Ziel

    /// Verhalten: Given Inhalte und Erinnerungen an Meditation, Atemuebung, Programm und Karte sind angekommen, Then ist jede mit Uhrzeit,
    /// Wochentagen und Text aus dem Paar angemeldet, und der Tipp oeffnet jeweils genau diesen Inhalt.
    func testAC13_JedesZielGeplantUndGeoeffnet() throws {
        let paare = try ["s10-zazen-25-erinnerung.json", "s10-wenn-dann-anker.json", "s10-kraft-zu-hause-erinnerung.json",
                         "s10-schlaf-check-erinnerung.json"].map { try KettenprobePaar($0) }
        let arten = paare.compactMap { ($0.input["target"] as? KetteJson)?["type"] as? String }
        XCTAssertEqual(arten, ["meditation", "breath", "workout", "card"], "Paare sollen alle vier Ziele tragen")
        erlaubeMitteilungen()
        erlaubeHealth()
        try anmelden()
        let erinnerungen = try liefereErinnerungen(paare)
        try holeAb(alle: erinnerungen.flatMap { [$0.inhalt!, $0.bestellung] })
        oeffneAnmeldungen()
        for e in erinnerungen {
            try pruefeAnmeldung(e, "nach dem Abholen")
            try pruefeErinnerungszeile(e.bestellung, e.eingabe)
        }
        bild("Vier Erinnerungen")
        let angemeldet = anmeldungen()

        for (art, e) in zip(arten, erinnerungen) {
            let ziele = Set(angemeldet.filter { $0.itemId == e.bestellung.itemId }.map(\.ziel))
            XCTAssertEqual(ziele.count, 1, "\(e.paar.datei): uneinheitliches Ziel \(ziele)")
            try tippeAufMitteilung(ziel: try XCTUnwrap(ziele.first))
            let kennung = e.inhalt!.itemId, name = try XCTUnwrap(try inhalt(zu: e.paar).eingabe["name"] as? String)
            switch art {
            case "workout": pruefeGerahmt(kennung, reiter: 1, element: karte(name, "start"), name)
            case "card": pruefeGerahmt("card-\(kennung)", reiter: 2, element: karte(kartenId(e.inhalt!, gewohnheit: true)), name)
            default: pruefeGerahmt(kennung, reiter: 0, element: app.meditationElement("atem.row.\(name).start"), name)
            }
            bild("Nach dem Tipp: \(name)")
        }
    }

    // MARK: - AC-13: erledigt entfaellt

    /// Verhalten: Given drei Erinnerungen fuer heute, eine Stunde voraus, an Atemuebung, Programm und Karte, When der Inhalt bis zum Ende
    /// laeuft bzw. beantwortet ist, Then entfaellt genau dessen Mitteilung von heute, die der anderen Tage bleiben, auch nach dem Neustart.
    func testAC13_ErledigtEntfaellt() throws {
        warteAufGenugTag()
        erlaubeMitteilungen()
        erlaubeHealth()
        try anmelden()
        let (atem, programm, frage) = try liefereDreiFuerHeute()
        let alle = [atem, programm, frage], atemEingabe = try inhalt(zu: atem.paar).eingabe
        let atemName = try XCTUnwrap(atemEingabe["name"] as? String)
        func pruefe(erledigt: Int, _ wann: String) throws {
            oeffneAnmeldungen()
            for (i, e) in alle.enumerated() { try pruefeAnmeldung(e, erledigt: i < erledigt, wann) }
        }
        try pruefe(erledigt: 0, "vor dem Ueben")
        bild("Drei Erinnerungen fuer heute")

        starte()
        try start(atemName)
        let dauer = roundSeconds(atemEingabe) * (try XCTUnwrap(atemEingabe["rounds"] as? Int))
        XCTAssertTrue(waitUntilGone(liveStep, timeout: TimeInterval(dauer + 60)), "Atemuebung schliesst sich am Ende nicht")
        XCTAssertTrue(scrollTo(rowInfo(atemName)), "Nach dem Ende ist die Liste nicht wieder bedienbar")
        try pruefe(erledigt: 1, "nach der Atemuebung")

        starte()
        oeffneProgramme()
        XCTAssertNotNil(spieleKurzes(try KettenprobePaar(Self.kurzesProgramm).name()).uebung, "Training lief nicht sichtbar")
        try pruefe(erledigt: 2, "nach dem Training")

        starte()
        oeffneHeute()
        let id = kartenId(frage.inhalt!, gewohnheit: true), stufe = in_(id, "checkinScale_4")
        XCTAssertTrue(sichtbar(stufe), "Skala fehlt")
        stufe.tap()
        schliesseAb(id)
        erwarteWert(id, "challengeDoneState", "4")
        try pruefe(erledigt: 3, "nach der Antwort")
        starte()
        try pruefe(erledigt: 3, "nach dem Neustart")
        bild("Alles erledigt: heute keine Mitteilung mehr")
    }

    private static let kurzesProgramm = "zusatz-s1-programm-eigene-uebung.json"

    /// Die Erinnerungen liegen eine Stunde voraus und muessen heute noch kommen. Endet der Tag zu bald, beginnt der Test nach Mitternacht.
    private func warteAufGenugTag() {
        let warten = Self.wartezeit(ab: Date(), reserve: 70 * 60)
        guard warten > 0 else { return }
        XCTContext.runActivity(named: "Warte \(Int(warten)) s bis nach Mitternacht, die Erinnerungen sollen heute noch kommen") { _ in pause(warten) }
    }

    /// „Eine Minute atmen", das nur Sekunden lange Programm mit seiner eigenen Uebung und der Schlaf-Check, je mit einer Erinnerung. Die Paare
    /// fuer Atem und Programm gelten nicht an jedem Tag; ihre Tage kommen deshalb aus dem taeglichen Paar.
    private func liefereDreiFuerHeute() throws -> (KettenprobeErinnerung, KettenprobeErinnerung, KettenprobeErinnerung) {
        let anAtem = try KettenprobePaar("s10-wenn-dann-anker.json"), anProgramm = try KettenprobePaar("s10-kraft-zu-hause-erinnerung.json")
        let anKarte = try KettenprobePaar("s10b-schlaf-check-taeglich.json")
        let tage = try XCTUnwrap(anKarte.input["weekdays"] as? [String])
        XCTAssertEqual(tage.count, 7, "Paar soll taeglich gelten")
        let uebung = try KettenprobePaar("zusatz-s1-uebung-wandengel.json"), programm = try KettenprobePaar(Self.kurzesProgramm)
        let uebungB = try liefere(uebung)
        var eingabe = programm.input, schritte = try XCTUnwrap(programm.input["steps"] as? [KetteJson])
        schritte[0]["exerciseId"] = uebungB.itemId
        eingabe["steps"] = schritte
        let programmB = try bestelle(programm.tool, eingabe)

        let felder: KetteJson = ["time": uhrzeit(Date().addingTimeInterval(3600)), "weekdays": tage]
        let zwei = try liefereErinnerungen([anAtem, anKarte], aendern: felder)
        let dritte = try liefereErinnerung(anProgramm, an: programmB, aendern: felder)
        try holeAb(alle: [uebungB, programmB, dritte.bestellung] + zwei.flatMap { [$0.inhalt!, $0.bestellung] })
        return (zwei[0], dritte, zwei[1])
    }

    // MARK: - AC-14: Aendern und Zuruecknehmen

    /// Verhalten: Given eine Erinnerung an „Zazen 25" ist angemeldet, When Claude die Uhrzeit aendert und sie danach zuruecknimmt, Then ist
    /// nach dem jeweils naechsten Abholen nur die neue Uhrzeit bzw. nichts mehr angemeldet, und der Inhalt bleibt.
    func testAC14_AendernUndZuruecknehmen() throws {
        let paar = try KettenprobePaar("s10b-zazen-25-2000.json")
        erlaubeMitteilungen()
        try anmelden()
        let alt = try XCTUnwrap(try liefereErinnerungen([paar]).first), inhaltB = alt.inhalt!
        try holeAb(alle: [inhaltB, alt.bestellung])
        oeffneAnmeldungen()
        try pruefeAnmeldung(alt, "nach der Lieferung")
        app.terminate()

        var aenderung = try paar.eingabe("update"), felder = try XCTUnwrap(aenderung["fields"] as? KetteJson, "update.input.fields fehlt")
        var ziel = try XCTUnwrap(felder["target"] as? KetteJson)
        ziel["itemId"] = inhaltB.itemId
        felder["target"] = ziel
        aenderung["fields"] = felder
        aenderung["itemId"] = alt.bestellung.itemId
        XCTAssertNotEqual(felder["time"] as? String, paar.input["time"] as? String, "update aendert die Uhrzeit nicht")
        let neu = KettenprobeErinnerung(paar: paar, eingabe: felder, bestellung: try bestelle("item_update", aenderung), inhalt: inhaltB)
        XCTAssertEqual(neu.bestellung.itemId, alt.bestellung.itemId)
        try holeAb(alle: [neu.bestellung])
        oeffneAnmeldungen()
        try pruefeAnmeldung(neu, "nach der Aenderung")
        try pruefeErinnerungszeile(neu.bestellung, felder)
        bild("Nach der Aenderung")
        app.terminate()

        var ruecknahme = try KettenprobePaar("s4-zazen-25.json").eingabe("withdraw")
        ruecknahme["itemId"] = alt.bestellung.itemId
        let dritte = try XCTUnwrap(try gelesen("item_withdraw", ruecknahme)["deliveryId"] as? String, "item_withdraw ohne deliveryId")
        try pruefeWartet(dritte)
        try holeAb(dritte)
        pruefeZeile(try XCTUnwrap(try inhalt(zu: paar).eingabe["name"] as? String))
        oeffneAnmeldungen()
        pruefeNichtAngemeldet(neu, "nach der Ruecknahme")
        XCTAssertFalse(erinnerungsZeile(neu.bestellung).exists, "Zurueckgenommene Erinnerung steht noch in der Liste")
        bild("Nach der Ruecknahme")
    }

    // MARK: - AC-16: aeltere App

    /// Verhalten: Given die App meldet Fassung 1, Then kommen ein Programm ohne neue Angaben und eine Erinnerung ohne Zielkennung an; ein
    /// Programm mit Teilen, Wiederholungen und Seitenwechsel und eine Erinnerung mit Zielkennung warten mit Hinweis. Mit Fassung 2 kommt alles.
    func testAC16_AeltereAppBekommtNeueZieleNicht() throws {
        let altesProgramm = try KettenprobePaar("zusatz-s1-tabata-klassisch.json"), neuesProgramm = try KettenprobePaar("s1-kraft-zu-hause.json")
        let paar = try KettenprobePaar("s10-kraft-zu-hause-erinnerung.json")
        for angabe in ["parts", "reps", "bothSides"] { XCTAssertTrue(json(neuesProgramm.input).contains("\"\(angabe)\""), "Paar ohne \(angabe)") }
        erlaubeMitteilungen()
        try anmelden(fassungen: "1")
        let altB = try liefere(altesProgramm), neuB = try liefere(neuesProgramm)
        var ohneKennung = paar.input, ziel = try XCTUnwrap(paar.input["target"] as? KetteJson)
        ziel["itemId"] = nil
        ohneKennung["target"] = ziel
        let frei = KettenprobeErinnerung(paar: paar, eingabe: ohneKennung, bestellung: try bestelle(paar.tool, ohneKennung), inhalt: nil)
        let gezielt = try liefereErinnerung(paar, an: altB)  // das Ziel kommt an, nur die Kennung am Ziel ist neu

        try holeAb(fassungen: "1")
        for b in [altB, frei.bestellung] { try warteAufAngenommen(b.deliveryId) }
        for b in [neuB, gezielt.bestellung] {
            let eintrag = try lieferstatus(b.deliveryId)
            XCTAssertEqual(eintrag["state"] as? String, "waiting", "Aeltere App darf sie nicht bekommen: \(eintrag)")
            XCTAssertTrue((eintrag["note"] as? String ?? "").contains("Fassung 2"), "Hinweis fehlt: \(eintrag)")
        }
        var namen = oeffneProgramme()
        XCTAssertTrue(namen.contains(try altesProgramm.name()), "Programm ohne neue Angaben fehlt: \(namen)")
        XCTAssertFalse(namen.contains(try neuesProgramm.name()), "Programm mit neuen Angaben steht in der aelteren App: \(namen)")
        oeffneAnmeldungen()
        try pruefeAnmeldung(frei, "in der aelteren App")
        pruefeNichtAngemeldet(gezielt, "in der aelteren App")
        bild("Aeltere App: nur die Erinnerung ohne Zielkennung")

        try holeAb(alle: [neuB, gezielt.bestellung])
        namen = oeffneProgramme()
        for name in [try altesProgramm.name(), try neuesProgramm.name()] { XCTAssertTrue(namen.contains(name), "'\(name)' fehlt in der neuen App: \(namen)") }
        oeffneAnmeldungen()
        for e in [frei, gezielt] { try pruefeAnmeldung(e, "in der neuen App") }
    }
    // MARK: - #342 Runde 342-1: Erinnerung ohne Ziel (Fassung 3), AC-15 Kettenprobe, AC-16 Gegenprobe

    /// Verhalten (#342 AC-15): Given `reminder_create` ohne `target` am lokalen Dienst und die App meldet Fassung 3, When die App
    /// abgleicht, Then steht die Erinnerung in der Liste, ist ohne Ziel angemeldet, und `delivery_status` meldet sie als angenommen.
    func testAC342_15_ErinnerungOhneZielKommtMitFassung3An() throws {
        let paar = try KettenprobePaar("reminder-wirkung-ohne-ziel.json")
        XCTAssertNil(paar.input["target"], "Aufbau: das Paar hat kein target")
        erlaubeMitteilungen()
        try anmelden(fassungen: "1,2,3")
        let b = try bestelle(paar.tool, paar.input)
        let eintrag = try lieferstatus(b.deliveryId)
        // delivery_status nennt die Fassung nicht als Feld; nur eine wartende /3 trägt den Hinweis mit „Fassung 3“ (AC-8).
        XCTAssertTrue((eintrag["note"] as? String)?.contains("Fassung 3") == true, "Dienst schreibt Fassung 3: \(eintrag)")
        try holeAb(fassungen: "1,2,3")
        try warteAufAngenommen(b.deliveryId)
        XCTAssertEqual(try lieferstatus(b.deliveryId)["state"] as? String, "accepted")
        oeffneAnmeldungen()
        try pruefeErinnerungszeile(b, paar.input)
        let tage = try XCTUnwrap(paar.input["weekdays"] as? [String])
        let ist = anmeldungen().filter { $0.itemId == b.itemId && $0.woche == 1 }
        XCTAssertEqual(Set(ist.map(\.wochentag)), Set(tage), "angemeldete Tage")
        XCTAssertTrue(ist.allSatisfy { $0.ziel.isEmpty && $0.uhrzeit == "09:30" }, "ohne Ziel, zur gelieferten Zeit: \(ist)")
        bild("Erinnerung ohne Ziel")
    }

    /// Verhalten (#342 AC-16): Given dieselbe Lieferung und die App meldet nur Fassung 1 und 2, When sie abgleicht, Then erscheint nichts
    /// in der Liste, und `delivery_status` zeigt die Lieferung als `waiting` mit Hinweis, nicht als abgelehnt.
    func testAC342_16_AeltereAppBekommtErinnerungOhneZielNicht() throws {
        let paar = try KettenprobePaar("reminder-wirkung-ohne-ziel.json")
        erlaubeMitteilungen()
        try anmelden(fassungen: "1,2")
        let b = try bestelle(paar.tool, paar.input)
        try holeAb(fassungen: "1,2")
        let eintrag = try lieferstatus(b.deliveryId)
        XCTAssertEqual(eintrag["state"] as? String, "waiting", "Aeltere App darf sie nicht bekommen: \(eintrag)")
        XCTAssertFalse((eintrag["note"] as? String ?? "").isEmpty, "Hinweis fehlt: \(eintrag)")
        XCTAssertTrue((eintrag["note"] as? String ?? "").contains("Fassung 3"), "Hinweis nennt Fassung 3 nicht: \(eintrag)")
        oeffneAnmeldungen()
        XCTAssertTrue(anmeldungen().filter { $0.itemId == b.itemId }.isEmpty, "Nichts darf angemeldet sein")
        XCTAssertFalse(erinnerungsZeile(b).exists, "Erinnerung darf in der aelteren App nicht in der Liste stehen")
    }

    // MARK: - #342 Runde 342-2: Stufenplan als Ziel (Fassung 3), AC-20 Kettenprobe, AC-21 Gegenprobe

    /// Legt den Plan aus dem Paar ueber das echte Werkzeug `challenge_create` an (Eingabe = Plan aus `delivery`, Start morgen) und
    /// bestellt die Erinnerung darauf mit der vergebenen Kennung. Gibt Plan, Erinnerung und deren Eingabe zurueck.
    private func bestellePlanMitErinnerung() throws -> (plan: Bestellung, erinnerung: Bestellung, eingabe: KetteJson, tage: Int) {
        let paar = try KettenprobePaar("reminder-wirkung-ziel-stufenplan.json")
        let lieferung = try XCTUnwrap(KetteMeditationBasis.pairObject(paar.datei)?["delivery"] as? KetteJson, "Paar ohne delivery")
        var plan = try XCTUnwrap((lieferung["items"] as? [KetteJson])?.first { $0["kind"] as? String == "challenge" }, "Paar ohne Plan")
        for feld in ["kind", "itemId", "revision"] { plan[feld] = nil }
        plan["why"] = paar.input["why"]
        let morgen = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: stichtag))!
        let c = Calendar.current.dateComponents([.year, .month, .day], from: morgen)
        plan["startDate"] = String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
        let tage = try stufen(plan).reduce(0) { $0 + ($1["days"] as? Int ?? 0) }
        XCTAssertGreaterThan(tage, 0, "Aufbau: Plan ohne Tage")
        let planB = try bestelle("challenge_create", plan)
        var eingabe = paar.input
        var ziel = try XCTUnwrap(eingabe["target"] as? KetteJson)
        XCTAssertEqual(ziel["type"] as? String, "challenge", "Aufbau: Paar zielt auf einen Stufenplan")
        ziel["itemId"] = planB.itemId
        eingabe["target"] = ziel
        return (planB, try bestelle(paar.tool, eingabe), eingabe, tage)
    }

    /// Verhalten (#342 AC-20): Given Plan und Erinnerung ueber die echten Werkzeuge am lokalen Dienst und die App meldet Fassung 3,
    /// When die App abgleicht, Then steht die Erinnerung in der Liste, ist je Plantag mit dem Plan als Ziel angemeldet, und
    /// `delivery_status` meldet sie als angenommen.
    func testAC342_20_ErinnerungAufStufenplanKommtMitFassung3An() throws {
        erlaubeMitteilungen()
        try anmelden(fassungen: "1,2,3")
        let (plan, b, eingabe, tage) = try bestellePlanMitErinnerung()
        let eintrag = try lieferstatus(b.deliveryId)
        XCTAssertTrue((eintrag["note"] as? String)?.contains("Fassung 3") == true, "Dienst schreibt Fassung 3: \(eintrag)")
        try holeAb(fassungen: "1,2,3")
        try warteAufAngenommen(plan.deliveryId)
        try warteAufAngenommen(b.deliveryId)
        XCTAssertEqual(try lieferstatus(b.deliveryId)["state"] as? String, "accepted")
        oeffneAnmeldungen()
        try pruefeErinnerungszeile(b, eingabe)
        let ist = anmeldungen().filter { $0.itemId == b.itemId }
        XCTAssertEqual(ist.count, tage, "je Plantag eine Mitteilung: \(ist)")
        XCTAssertTrue(ist.allSatisfy { $0.ziel == "challenge:\(plan.itemId)" && $0.uhrzeit == "17:30" }, "Ziel Plan, gelieferte Zeit: \(ist)")
        bild("Erinnerung auf Stufenplan")
    }

    /// Verhalten (#342 AC-21): Given dieselbe Erinnerung und die App meldet nur Fassung 1 und 2, When sie abgleicht, Then erscheint
    /// nichts in der Liste, und `delivery_status` zeigt die Lieferung als `waiting` mit Hinweis auf Fassung 3, nicht als abgelehnt.
    func testAC342_21_AeltereAppBekommtErinnerungAufStufenplanNicht() throws {
        erlaubeMitteilungen()
        try anmelden(fassungen: "1,2")
        let (_, b, _, _) = try bestellePlanMitErinnerung()
        try holeAb(fassungen: "1,2")
        let eintrag = try lieferstatus(b.deliveryId)
        XCTAssertEqual(eintrag["state"] as? String, "waiting", "Aeltere App darf sie nicht bekommen: \(eintrag)")
        XCTAssertTrue((eintrag["note"] as? String ?? "").contains("Fassung 3"), "Hinweis nennt Fassung 3 nicht: \(eintrag)")
        oeffneAnmeldungen()
        XCTAssertTrue(anmeldungen().filter { $0.itemId == b.itemId }.isEmpty, "Nichts darf angemeldet sein")
        XCTAssertFalse(erinnerungsZeile(b).exists, "Erinnerung darf in der aelteren App nicht in der Liste stehen")
    }
}
