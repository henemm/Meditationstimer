//
//  ModellGewohnheitenUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #324 (AC-2, AC-3). Spec: docs/specs/fast/feat-324-modellprobe.md, Festlegungen: DOCS/context/feat-324-modellprobe.md.
//  Aufruf: Scripts/modellprobe.sh app   (nie direkt: ohne den Modell-Lauf davor fehlen Konto und Lieferungen)
//
//  Das Modell hat die zehn Arten selbst geliefert, aus Saetzen in Alltagssprache. Dieser Test meldet die App am selben Konto an, traegt je
//  Art einmal ein, liest den Rueckblick und nimmt das Paket zurueck. Namen, Texte und Werte sind je Lauf andere: Sie kommen aus
//  `KETTE_VORLAUF` (Konto, Art, Name, Kennung) und vom Dienst (`show`), nie aus dieser Datei.
//
//  Ein Test statt zehn: Alle Arten haengen an einem Modell-Lauf und einem Konto, die Ruecknahme steht am Ende. Bis zur Anmeldung beendet
//  ein Fehler den Test; danach laeuft er weiter, damit jede Art ihr eigenes Ergebnis und ihr eigenes Bild `modell-<art>` hat.
//  Echte Uhr: Der Stufenplan beginnt am echten heutigen Tag, und der Dienst prueft mit echter Zeit.
//

import XCTest

final class ModellGewohnheitenUITests: KettenprobeUITestCase {

    private struct Lieferung {
        let art: String, name: String, itemId: String
        var karte: String { "challengeCard_" + (art == "stufenplan" ? "" : "card-") + itemId }
    }

    private static let arten = ["zaehler", "ja-nein", "stufen", "bewusstsein", "vermeiden", "skala", "notiz", "woche", "selbstfuellend", "stufenplan"]
    /// Arten mit Karte unter „Heute"; die uebrigen stehen als Zeile in der Liste.
    private static let mitKarte: Set<String> = ["skala", "notiz", "woche", "selbstfuellend", "stufenplan"]

    private var lieferungen: [Lieferung] = []
    /// Inhalt je Art, wie ihn die App nach dem Abholen zurueckmeldet (`show`).
    private var inhalte: [String: KetteJson] = [:]
    /// Erwartete Tage je Art nach dem Eintrag.
    private var eingetragen: [String: KetteJson] = [:]

    // MARK: - Vorlauf

    /// Konto des Modell-Laufs statt eines frischen. Fehlt der Vorlauf oder sind es nicht genau die zehn Arten, scheitert der Test.
    override func kontoHolen() throws -> String {
        let text = try XCTUnwrap(ProcessInfo.processInfo.environment["KETTE_VORLAUF"], "KETTE_VORLAUF fehlt. Aufruf nur ueber Scripts/modellprobe.sh app")
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? KetteJson, "KETTE_VORLAUF ist kein JSON-Objekt: \(text)")
        lieferungen = try XCTUnwrap(json["lieferungen"] as? [KetteJson], "KETTE_VORLAUF ohne lieferungen: \(text)").map { eintrag in
            Lieferung(art: try XCTUnwrap(eintrag["art"] as? String, "Lieferung ohne art: \(eintrag)"),
                      name: try XCTUnwrap(eintrag["name"] as? String, "Lieferung ohne name: \(eintrag)"),
                      itemId: try XCTUnwrap(eintrag["itemId"] as? String, "Lieferung ohne itemId: \(eintrag)"))
        }
        guard lieferungen.map(\.art).sorted() == Self.arten.sorted() else {
            throw ChainError("KETTE_VORLAUF traegt nicht genau die zehn Arten: \(lieferungen.map(\.art))")
        }
        let konto = try XCTUnwrap(json["konto"] as? String, "KETTE_VORLAUF ohne konto: \(text)")
        XCTAssertFalse(konto.isEmpty, "KETTE_VORLAUF mit leerem konto")
        return konto
    }

    // MARK: - Ablauf je Art

    /// Fuehrt die Pruefung je Art aus; ein Fehler bleibt bei seiner Art, die naechste laeuft trotzdem.
    private func jeArt(_ was: String, _ arten: [String] = ModellGewohnheitenUITests.arten, _ pruefung: (Lieferung) throws -> Void) {
        for lieferung in lieferungen.filter({ arten.contains($0.art) }).sorted(by: { Self.arten.firstIndex(of: $0.art)! < Self.arten.firstIndex(of: $1.art)! }) {
            XCTContext.runActivity(named: "\(lieferung.art): \(was)") { _ in
                do { try pruefung(lieferung) } catch { XCTFail("\(lieferung.art), \(was): \(error)") }
            }
        }
    }

    private func inhalt(_ art: String) throws -> KetteJson { try XCTUnwrap(inhalte[art], "\(art): Inhalt nicht gelesen (show)") }

    private func lieferung(_ art: String) throws -> Lieferung { try XCTUnwrap(lieferungen.first { $0.art == art }) }

    /// `answer`, `rhythm` und die uebrigen Angaben einer Karte.
    private func karteninhalt(_ art: String) throws -> KetteJson { try XCTUnwrap(try inhalt(art)["card"] as? KetteJson, "\(art): keine Karte") }

    private func mal(_ art: String) throws -> Int {
        try XCTUnwrap((try karteninhalt(art)["rhythm"] as? KetteJson)?["times"] as? Int, "\(art): ohne Rhythmus")
    }

    private func wochenzeile(_ l: Lieferung) -> String { "challengeWeekLine_card-\(l.itemId)" }

    private func notiz(_ art: String) -> String { "Probe 324 \(art)" }

    /// Datum, zu dem ein Eintrag von jetzt zaehlt: vor dem Tagesbeginn der Gewohnheit (`dayStartHour`, nur Stufen) der Vortag.
    private func tagJetzt(_ inhalt: KetteJson) -> String {
        guard let beginn = inhalt["dayStartHour"] as? Int, Calendar.current.component(.hour, from: Date()) < beginn else { return heute }
        let c = Calendar.current.dateComponents([.year, .month, .day], from: mittags(-1))
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    /// Skalenwert, der den Tag nach der gelieferten Regel (`fulfilled`) erfuellt.
    private func erfuellenderWert(_ art: String) throws -> Int {
        let regel = try karteninhalt(art)["fulfilled"] as? KetteJson, grenze = regel?["value"] as? Int
        switch (regel?["rule"] as? String, grenze) {
        case ("atLeast", let grenze?): return max(4, grenze)
        case ("atMost", let grenze?): return min(4, grenze)
        default: return 4
        }
    }

    // MARK: - Uhr

    /// Die Pruefung braucht rund eine Dreiviertelstunde an einem Tag, und die eingespielte Einheit beginnt elf Minuten vor jetzt. Reicht der
    /// Tag nicht, beginnt der Test eine Viertelstunde nach Mitternacht.
    private func warteAufGenugTag() {
        let vorlauf: TimeInterval = 15 * 60, seitMitternacht = Date().timeIntervalSince(Calendar.current.startOfDay(for: Date()))
        let bisMorgen = Self.wartezeit(ab: Date(), reserve: 45 * 60)
        let warten = bisMorgen > 0 ? bisMorgen + vorlauf : max(0, vorlauf - seitMitternacht)
        if warten > 0 { XCTContext.runActivity(named: "Warte \(Int(warten)) s, der Test braucht genug vom Tag") { _ in pause(warten) } }
        echteZeit()
    }

    // MARK: - Erwartung am Rueckblick

    /// Erwartete Zeile von `history.trackers`: ohne Eintrag (`mit` falsch) bzw. mit genau dem einen Eintrag.
    private func rueckblickZeile(_ l: Lieferung, mit: Bool) throws -> KetteJson {
        var zeile: KetteJson = ["id": l.itemId, "name": l.name]
        // Vermeiden zaehlt auch Tage ohne Eintrag: gelungen mit 0.
        let ohne: [KetteJson] = l.art == "vermeiden" ? [["date": heute, "fulfilled": true, "value": 0]] : []
        zeile["days"] = mit ? [try XCTUnwrap(eingetragen[l.art], "\(l.art): nichts eingetragen")] : ohne
        if let modus = try inhalt(l.art)["mode"] as? String { zeile["mode"] = modus }
        if ["woche", "selbstfuellend"].contains(l.art) { zeile["week"] = ["met": mit ? 1 : 0, "of": try mal(l.art)] as KetteJson }
        return zeile
    }

    /// Tage seit dem Start des Stufenplans und der Impuls von heute.
    private func impulsVonHeute(_ l: Lieferung) throws -> (tag: Int, tage: Int, impuls: KetteJson) {
        let plan = try inhalt(l.art), start = try XCTUnwrap(plan["startDate"] as? String, "Stufenplan ohne startDate")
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

    private func planZeile(_ l: Lieferung) throws -> KetteJson {
        let (tag, _, impuls) = try impulsVonHeute(l), frage = impuls["kind"] as? String == "question"
        return ["id": l.itemId, "title": l.name,
                "counts": ["done": 1, "made_up": 0, "skipped": tag, "open": 0] as KetteJson,
                "notes": [["date": heute, frage ? "question" : "impulse": try XCTUnwrap(impuls["text"] as? String), "note": notiz(l.art)] as KetteJson],
                "goals": [KetteJson](), "goalsMissing": [["stage": 1, "reason": "notStarted"] as KetteJson], "completed": false]
    }

    // MARK: - AC-2, AC-3

    /// Verhalten: Given das Modell hat je Art eine Gewohnheit bzw. einen Stufenplan geliefert, When sich die App an diesem Konto anmeldet und
    /// oeffnet, Then steht jede ohne Zutun da und nimmt ihren Eintrag an, der Rueckblick zeigt jeden Eintrag mit richtigem Wert, die
    /// Uebersicht nennt alle; nach der Ruecknahme des Pakets ist nichts davon mehr als Lieferung von Claude aktiv.
    func testModellLieferungenErscheinenNehmenEintraegeAnUndVerschwinden() throws {
        warteAufGenugTag()
        erlaubeHealth()
        try anmelden(vorher: 1)   // eine Sitzung hat das Konto schon vom Modell-Lauf
        continueAfterFailure = true

        try holeAb()
        try pruefeAngenommen()
        try pruefeSichtbar()
        trageEin()
        pruefeTagesblatt()
        fuelleSelbstfuellende()
        try holeAb()
        try pruefeRueckblick()
        try pruefeUebersicht()
        app.terminate()
        try nimmPaketZurueck()
    }

    /// Alle zehn Lieferungen hat die App angenommen; liest danach den Inhalt je Art.
    private func pruefeAngenommen() throws {
        func offen() throws -> [String] {
            let liste = try XCTUnwrap(try gelesen("delivery_status")["deliveries"] as? [KetteJson], "delivery_status ohne deliveries")
            let angenommen = Set(liste.filter { $0["state"] as? String == "accepted" }
                .flatMap { ($0["items"] as? [KetteJson] ?? []).compactMap { $0["itemId"] as? String } })
            return lieferungen.filter { !angenommen.contains($0.itemId) }.map(\.art)
        }
        let ende = Date().addingTimeInterval(60)
        while try !offen().isEmpty, Date() < ende { pause(0.5) }
        XCTAssertEqual(try offen(), [], "Diese Arten hat die App nicht angenommen")
        jeArt("Inhalt lesen") { l in
            inhalte[l.art] = try XCTUnwrap(try gelesen("show", ["id": l.itemId])["item"] as? KetteJson, "show ohne item")
        }
    }

    /// Ohne Zutun sichtbar, noch ohne Eintrag. Frage-Karten zeigen unter „Heute" ihre Frage; ihr Name steht erst im Tagesblatt.
    private func pruefeSichtbar() throws {
        pruefeKarten(lieferungen.filter { Self.mitKarte.contains($0.art) }.map(\.karte), "nach dem Abholen")
        jeArt("sichtbar, ohne Eintrag") { l in
            switch l.art {
            case "skala", "notiz", "woche":
                pruefeText(l.karte, "challengeQuestionText", try XCTUnwrap(try karteninhalt(l.art)["text"] as? String, "Karte ohne Frage"))
            case "selbstfuellend":
                pruefeText(l.karte, "challengeQuestionText", l.name)
            case "stufenplan":
                let (_, _, impuls) = try impulsVonHeute(l), frage = impuls["kind"] as? String == "question"
                pruefeText(l.karte, "challengeTitle", l.name)
                pruefeText(l.karte, frage ? "challengeQuestionText" : "challengeImpulseText", try XCTUnwrap(impuls["text"] as? String))
            default:
                XCTAssertTrue(sichtbar(zeile(l.name)), "'\(l.name)' fehlt in der Liste")
                XCTAssertEqual(app.cells.containing(.staticText, identifier: l.name).count, 1, "'\(l.name)' steht nicht genau einmal da")
            }
            if ["woche", "selbstfuellend"].contains(l.art) { erwarteWert(l.karte, wochenzeile(l), "0/\(try mal(l.art))") }
            if Self.mitKarte.contains(l.art) { XCTAssertFalse(in_(l.karte, "challengeDoneState").exists, "schon vor dem Eintrag erledigt") }
            if l.art == "stufenplan" {
                let plan = try XCTUnwrap((try rueckblick()["challenges"] as? [KetteJson])?.first { $0["id"] as? String == l.itemId }, "fehlt in history.challenges")
                XCTAssertEqual((plan["counts"] as? KetteJson)?["done"] as? Int, 0, "Rueckblick zeigt vor dem Eintrag schon einen erledigten Tag")
            } else {
                try warteAufZeile(l.itemId, try rueckblickZeile(l, mit: false), "\(l.art): Rueckblick vor dem Eintrag")
            }
        }
    }

    /// Je Art der Eintrag aus der Tabelle der Spec, der Stand danach in der App und ein Bild.
    private func trageEin() {
        jeArt("eintragen", Self.arten.filter { $0 != "selbstfuellend" }) { l in
            defer { bild("modell-\(l.art)") }
            let inhalt = try inhalt(l.art)
            oeffneHeute()
            switch l.art {
            case "zaehler":
                let ziel = try XCTUnwrap(inhalt["dailyGoal"] as? Int, "Zaehler ohne Tagesziel")
                XCTAssertEqual(zahlen(status(l.name, "counter")), [0, ziel], "Zaehler vor dem Eintrag")
                tippePlus(zeile: l.name, mal: 1)
                eingetragen[l.art] = ["date": heute, "fulfilled": 1 >= ziel, "value": 1]
                XCTAssertNotNil(measure(timeout: 5) { zahlen(status(l.name, "counter")) == [1, ziel] }, "Zaehler steht nicht auf 1 von \(ziel)")
            case "ja-nein":
                tippe(l.name, "circle")
                eingetragen[l.art] = ["date": heute, "fulfilled": true]
                XCTAssertTrue(inZeile(l.name, "checkmark.circle.fill").waitForExistence(timeout: 5), "Haken fehlt")
            case "stufen":
                let stufe = try XCTUnwrap((inhalt["levels"] as? [KetteJson])?.first { $0["effect"] as? String == "success" }, "keine Stufe mit Erfolg")
                let name = try XCTUnwrap(stufe["name"] as? String)
                XCTAssertFalse(status(l.name, "levels").contains(name), "Stufe steht schon vor dem Eintrag da")
                let tag = tagJetzt(inhalt)
                tippeStufe(zeile: l.name, symbol: try XCTUnwrap(stufe["icon"] as? String))
                eingetragen[l.art] = ["date": tag, "fulfilled": true, "level": name]
                XCTAssertNotNil(measure(timeout: 5) { status(l.name, "levels").contains(name) }, "Stufe '\(name)' steht nicht in der Zeile")
            case "bewusstsein":
                tippe(l.name, "trackerQuickLog_awareness")
                eingetragen[l.art] = ["date": heute, "fulfilled": true, "value": 1]
                XCTAssertNotNil(measure(timeout: 5) { zahlen(status(l.name, "awareness")).first == 1 }, "Vermerk fehlt in der Zeile")
            case "vermeiden":
                // Der Eintrag aendert die Zeile nicht; in der App steht er im Tagesblatt (`pruefeTagesblatt`).
                tippe(l.name, "trackerQuickLog_avoidance")
                eingetragen[l.art] = ["date": heute, "fulfilled": false, "value": 1]
            case "skala", "notiz", "woche":
                try beantworteKarte(l)
            case "stufenplan":
                try schliesseTagAb(l)
            default:
                XCTFail("Art ohne Eintrag: \(l.art)")
            }
        }
    }

    private func beantworteKarte(_ l: Lieferung) throws {
        let antwort = try XCTUnwrap(try karteninhalt(l.art)["answer"] as? KetteJson, "Karte ohne answer")
        let wert = antwort["type"] as? String == "scale" ? try erfuellenderWert(l.art) : nil
        let text = wert == nil || antwort["note"] as? Bool == true ? notiz(l.art) : nil
        if l.art == "skala" { XCTAssertNotNil(wert, "Skala-Karte fragt keine Zahl"); XCTAssertNotNil(text, "Skala-Karte ohne Platz fuer eine Notiz") }
        beantworte(l.itemId, wert: wert, notiz: text)
        var tag: KetteJson = ["date": heute, "fulfilled": true]
        tag["value"] = wert
        tag["note"] = text
        eingetragen[l.art] = tag

        if l.art == "woche" { return erwarteWert(l.karte, wochenzeile(l), "1/\(try mal(l.art))") }
        if let wert { erwarteWert(l.karte, "challengeDoneState", "\(wert)") }
        XCTAssertTrue(sichtbar(in_(l.karte, "challengeDoneState")), "Karte ist nach dem Eintrag nicht erledigt")
        if let text { XCTAssertTrue((currentLabel(in_(l.karte, "challengeDoneNote")) ?? "").contains(text), "Notiz steht nicht wie eingegeben da") }
    }

    private func schliesseTagAb(_ l: Lieferung) throws {
        let (tag, tage, impuls) = try impulsVonHeute(l)
        if impuls["kind"] as? String == "question" { beantworteFrage(l.itemId, notiz: notiz(l.art)) } else { schliesseImpulsAb(l.itemId, notiz: notiz(l.art)) }
        eingetragen[l.art] = [:]   // der Rueckblick fuehrt Stufenplaene in eigener Form (`planZeile`)
        erwarteWert(l.karte, "challengeDots", String(repeating: "-", count: tag) + "x" + String(repeating: "-", count: tage - tag - 1))
        XCTAssertTrue(sichtbar(in_(l.karte, "challengeDoneState")), "Impuls von heute ist nicht abgeschlossen")
        XCTAssertTrue((currentLabel(in_(l.karte, "challengeDoneNote")) ?? "").contains(notiz(l.art)), "Notiz steht nicht wie eingegeben da")
    }

    /// Das Tagesblatt nennt jede Gewohnheit unter ihrem gelieferten Namen, auch die Karten, die unter „Heute" nur ihre Frage zeigen.
    private func pruefeTagesblatt() {
        oeffneTagesblatt()
        bild("modell-tagesblatt")
        jeArt("im Tagesblatt unter dem gelieferten Namen") { l in
            // Vor dem Tagesbeginn zaehlt eine Stufe zum Vortag, dann steht heute nur ihr Name.
            let gestern = l.art == "stufen" && eingetragen[l.art]?["date"] as? String != heute
            pruefeEintragImTagesblatt(l.name, nurName: l.art == "selbstfuellend" || gestern)
        }
    }

    /// Eine Einheit von zehn Minuten geht in den Health-Speicher des Simulators; die Karte fuellt sich selbst, niemand tippt sie an. Als Letztes,
    /// weil das Einspielen einen Neustart braucht; der Neustart belegt nebenbei, dass die Eintraege davor gespeichert sind.
    private func fuelleSelbstfuellende() {
        jeArt("fuellt sich selbst", ["selbstfuellend"]) { l in
            defer { bild("modell-\(l.art)") }
            let ziel = try XCTUnwrap((try karteninhalt(l.art)["answer"] as? KetteJson)?["goal"] as? KetteJson, "Karte ohne Ziel")
            XCTAssertEqual(ziel["type"] as? String, "meditation", "Ziel der Karte")
            XCTAssertLessThanOrEqual(try XCTUnwrap(ziel["minutes"] as? Int), 10, "Ziel liegt ueber den zehn Minuten des Satzes")
            einheiten = KetteSeed(kind: "meditation", minutes: "10")
            starte()
            einheiten = nil
            oeffneHeute()
            erwarteWert(l.karte, wochenzeile(l), "1/\(try mal(l.art))", ausHealth: true)
            let punkte = wert(in_(l.karte, "challengeWeekDots_card-\(l.itemId)")) ?? ""
            XCTAssertEqual(punkte.filter { $0 == "x" }.count, 1, "Nicht genau ein erfuellter Tag der Woche: \(punkte)")
            XCTAssertFalse(in_(l.karte, "challengeCompleteButton").exists, "Selbstfuellende Karte bietet Eintragen an")
            eingetragen[l.art] = ["date": heute, "fulfilled": true]
        }
    }

    // MARK: - AC-3

    /// `history` zeigt je Art genau den einen Eintrag. Gegenprobe je Art: Derselbe Vergleich gegen den Stand ohne Eintrag muss abweichen.
    private func pruefeRueckblick() throws {
        jeArt("Rueckblick") { l in
            if l.art == "stufenplan" {
                let ist = try rueckblick(), soll = try planZeile(l)
                if let abweichung = RueckwegVergleich.challengeAbweichung(ist, id: l.itemId, erwartet: soll) {
                    XCTFail("history zeigt den Stufenplan nicht wie eingetragen:\n\(abweichung)\nhistory.challenges: \(String(describing: ist["challenges"]))")
                }
                var falsch = soll
                falsch["notes"] = [KetteJson]()
                XCTAssertNotNil(RueckwegVergleich.challengeAbweichung(ist, id: l.itemId, erwartet: falsch), "Gegenprobe: fehlende Notiz bleibt unbemerkt")
                return
            }
            try warteAufZeile(l.itemId, try rueckblickZeile(l, mit: true), "history zeigt den Eintrag nicht wie eingetragen")
            XCTAssertNotNil(RueckwegVergleich.abweichung(try rueckblick(), id: l.itemId, erwartet: try rueckblickZeile(l, mit: false)),
                            "Gegenprobe: Der Stand ohne Eintrag gilt als gleich")
        }
    }

    private func zahl(_ uebersicht: KetteJson, _ art: String) -> Int? {
        ((uebersicht["counts"] as? KetteJson)?[art] as? KetteJson)?["claude"] as? Int
    }

    private func imAufbau(_ uebersicht: KetteJson) throws -> [String: String] {
        let eintraege = try XCTUnwrap((uebersicht["building"] as? KetteJson)?["items"] as? [KetteJson], "overview ohne building.items: \(uebersicht)")
        return Dictionary(eintraege.map { ($0["id"] as? String ?? "?", $0["name"] as? String ?? "?") }, uniquingKeysWith: { a, _ in a })
    }

    /// `overview` zaehlt alle zehn und nennt neun mit Namen; die beobachtende Gewohnheit laesst der Dienst dort mit Absicht weg, ihren Namen
    /// nennt `catalog`.
    private func pruefeUebersicht() throws {
        let uebersicht = try gelesen("overview"), beobachtet = try lieferung("bewusstsein")
        XCTAssertEqual(zahl(uebersicht, "tracker"), 9, "Gewohnheiten von Claude in overview: \(uebersicht)")
        XCTAssertEqual(zahl(uebersicht, "challenge"), 1, "Stufenplaene von Claude in overview: \(uebersicht)")
        XCTAssertEqual(uebersicht["waiting"] as? Int, 0, "Es wartet noch eine Lieferung: \(uebersicht)")
        let soll = Dictionary(uniqueKeysWithValues: lieferungen.filter { $0.art != beobachtet.art }.map { ($0.itemId, $0.name) })
        XCTAssertEqual(try imAufbau(uebersicht), soll, "overview.building nennt nicht die neun gelieferten Namen")
        let katalog = try gelesen("catalog", ["kind": "tracker", "origin": "claude"])["items"] as? [KetteJson]
        XCTAssertEqual(katalog?.first { $0["id"] as? String == beobachtet.itemId }?["name"] as? String, beobachtet.name,
                       "catalog nennt die beobachtende Gewohnheit nicht: \(String(describing: katalog))")
    }

    /// Ruecknahme des ganzen Pakets bei beendeter App, dann oeffnen. Karten und Stufenplan verschwinden, der Dienst fuehrt nichts mehr von
    /// Claude. Die Gewohnheiten selbst behaelt die App laut Vertrag (DOCS/vertrag/lieferformat.md) mit ihrem Verlauf als eigene.
    private func nimmPaketZurueck() throws {
        let antwort = try gelesen("item_withdraw", ["package": "Probe", "why": "Die Probe ist beendet."])
        let deliveryId = try XCTUnwrap(antwort["deliveryId"] as? String, "item_withdraw ohne deliveryId: \(antwort)")
        try pruefeWartet(deliveryId)
        try holeAb(deliveryId)

        pruefeKarten([], "nach der Ruecknahme")
        jeArt("Verlauf bleibt als eigene Gewohnheit", Self.arten.filter { !Self.mitKarte.contains($0) }) { l in
            XCTAssertTrue(sichtbar(zeile(l.name)), "'\(l.name)' ist samt Verlauf verschwunden")
        }
        bild("modell-nach-der-ruecknahme")

        let uebersicht = try gelesen("overview"), ist = try rueckblick()
        XCTAssertEqual(zahl(uebersicht, "tracker"), 0, "overview zaehlt noch Gewohnheiten von Claude: \(uebersicht)")
        XCTAssertEqual(zahl(uebersicht, "challenge"), 0, "overview zaehlt noch einen Stufenplan von Claude: \(uebersicht)")
        XCTAssertEqual(try imAufbau(uebersicht), [:], "overview.building nennt noch Zurueckgenommenes")
        XCTAssertEqual(uebersicht["waiting"] as? Int, 0, "Die Ruecknahme wartet noch: \(uebersicht)")
        let gewohnheiten = try XCTUnwrap(ist["trackers"] as? [KetteJson], "history.trackers fehlt")
        let plaene = try XCTUnwrap(ist["challenges"] as? [KetteJson], "history.challenges fehlt")
        let nochDa = Set((gewohnheiten + plaene).compactMap { $0["id"] as? String }).intersection(lieferungen.map(\.itemId))
        XCTAssertEqual(nochDa, [], "history fuehrt Zurueckgenommenes weiter")
    }
}
