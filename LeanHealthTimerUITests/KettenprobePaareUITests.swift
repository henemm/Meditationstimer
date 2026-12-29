//
//  KettenprobePaareUITests.swift
//  LeanHealthTimerUITests
//
//  #262 (S13 Schnitt 4, Teil von #230), AC-9. Spec: docs/specs/fast/feat-262-kettenprobe-abschluss.md.
//  Aufruf: Scripts/kettenprobe.sh KettenprobePaareUITests/   (nie direkt, sonst fehlt der Pruefdienst)
//
//  Liest das Verzeichnis `Contracts/deliveries/vertrag/` zur Laufzeit und liefert jedes Paar ueber sein Werkzeug. Ein neues Paar faehrt
//  ohne Aenderung mit; ein unbekanntes Werkzeug ist rot. Je Paar: angenommen am Dienst, und die App zeigt es mit den Angaben des Paars.
//  Der Dienst erlaubt sechs Erinnerungen zugleich, die App holt 15 Lieferungen je Durchlauf: deshalb Gruppen mit je neuem Konto.
//

import XCTest

final class KettenprobePaareUITests: KettenprobeUITestCase {

    private enum Bereich: CaseIterable {
        case meditationen, workouts, gewohnheiten, erinnerungen

        var werkzeuge: Set<String> {
            switch self {
            case .meditationen: return ["breath_create"]
            case .workouts: return ["exercise_define", "program_create"]
            case .gewohnheiten: return ["tracker_create", "challenge_create"]
            case .erinnerungen: return ["reminder_create"]
            }
        }
        /// Paare je Konto. Bei den Erinnerungen kommen die Inhalte dazu, hoechstens einer je Paar.
        var hoechstens: Int { self == .erinnerungen ? 6 : 10 }
    }

    // MARK: - Gruppen aus dem Verzeichnis

    /// Werte der Felder, die auf einen anderen Inhalt von Claude zeigen.
    private static func verweise(_ wert: Any, feld: String = "") -> Set<String> {
        if let objekt = wert as? KetteJson { return objekt.reduce(into: []) { $0.formUnion(verweise($1.value, feld: $1.key)) } }
        if let liste = wert as? [Any] { return liste.reduce(into: []) { $0.formUnion(verweise($1)) } }
        guard let text = wert as? String, ["itemId", "exerciseId", "trackerId"].contains(feld), text.hasPrefix("claude.") else { return [] }
        return [text]
    }

    private static func name(_ paar: KettenprobePaar) throws -> String {
        try XCTUnwrap((paar.input["name"] ?? paar.input["title"]) as? String, "\(paar.datei): weder name noch title")
    }

    /// Teilt die Paare eines Bereichs auf Konten auf: Wovon ein Paar abhaengt, steht davor in derselben Gruppe; gleiche Namen trennen sich,
    /// damit jede Anzeige eindeutig bleibt (Erinnerungen findet der Test ueber ihre Kennung).
    private func gruppen(_ bereich: Bereich) throws -> [[KettenprobePaar]] {
        let paare = try Self.allePaare().filter { bereich.werkzeuge.contains($0.tool) }
        var offen = paare, ergebnis: [[KettenprobePaar]] = []
        while let naechstes = offen.first(where: { !Self.verweise($0.input).isEmpty }) ?? offen.first {
            // Erinnerungen bringen ihren Inhalt selbst mit (`liefereErinnerungen`), sie haengen von keinem anderen Paar ab.
            let ziele = bereich == .erinnerungen ? [] : Self.verweise(naechstes.input)
            let block = offen.filter { ziele.contains($0.festeKennung) } + [naechstes]
            offen.removeAll { p in block.contains { $0.datei == p.datei } }
            let namen = Set(try block.map(Self.name))
            // Faehrt eine Voraussetzung schon in einer Gruppe, kommt das Paar dazu.
            let dabei = ergebnis.firstIndex { gruppe in gruppe.contains { ziele.contains($0.festeKennung) } }
            let platz = try dabei ?? ergebnis.firstIndex { gruppe in
                let eindeutig = try bereich == .erinnerungen || namen.isDisjoint(with: gruppe.map(Self.name))
                return eindeutig && gruppe.count + block.count <= bereich.hoechstens
            }
            if let platz { ergebnis[platz] += block } else { ergebnis.append(block) }
        }
        XCTAssertFalse(ergebnis.isEmpty, "Keine Paare fuer \(bereich)")
        return ergebnis
    }

    /// Ersetzt die festen Kennungen der Paare durch die vergebenen; alles andere bleibt, wie es im Paar steht.
    private func mitVergebenen(_ wert: Any, _ kennungen: [String: String]) -> Any {
        if let objekt = wert as? KetteJson { return objekt.mapValues { mitVergebenen($0, kennungen) } }
        if let liste = wert as? [Any] { return liste.map { mitVergebenen($0, kennungen) } }
        return (wert as? String).flatMap { kennungen[$0] } ?? wert
    }

    private typealias Geliefert = (paar: KettenprobePaar, bestellung: Bestellung)

    /// Je Gruppe ein neues Konto: anmelden, alles liefern, einmal abholen, alles angenommen; danach prueft `pruefe` die offene App.
    private func fahre(_ bereich: Bereich, vorAnmeldung: () -> Void = {}, _ pruefe: ([Geliefert]) throws -> Void) throws {
        let alle = try gruppen(bereich)
        for (i, gruppe) in alle.enumerated() {
            if i > 0 { try neuesKonto() }
            vorAnmeldung()
            try anmelden()
            var kennungen: [String: String] = [:], geliefert: [Geliefert] = []
            for paar in gruppe {
                let eingabe = try XCTUnwrap(mitVergebenen(try eingabeAbHeute(paar.input), kennungen) as? KetteJson)
                let b = try bestelle(paar.tool, eingabe)
                kennungen[paar.festeKennung] = b.itemId
                geliefert.append((paar, b))
            }
            try holeAb(alle: geliefert.map(\.bestellung))
            try pruefe(geliefert)
            bild("\(bereich), Gruppe \(i + 1) von \(alle.count)")
            print("Kettenprobe \(bereich), Gruppe \(i + 1): \(gruppe.map(\.datei))")
        }
    }

    private func text(_ paar: KettenprobePaar, _ feld: String) throws -> String {
        try XCTUnwrap(paar.input[feld] as? String, "\(paar.datei): \(feld) fehlt")
    }

    // MARK: - Meditationen

    /// Verhalten: When Claude jede Meditation des Vertrags liefert, Then steht jede genau einmal in der Liste, mit Symbol, und ihr Info-Blatt
    /// zeigt Beschreibung, Begruendung und die Dauer aus den Abschnitten.
    func testAC09_Meditationen() throws {
        try fahre(.meditationen) { geliefert in
            for (paar, _) in geliefert { try pruefeMeditation(paar) }
        }
    }

    private func pruefeMeditation(_ paar: KettenprobePaar) throws {
        let name = try paar.name()
        nachOben()
        pruefeZeile(name)
        XCTAssertEqual(currentLabel(rowSymbol(name)), try text(paar, "symbol"), "\(paar.datei): Symbol")
        XCTAssertTrue(scrollTo(rowInfo(name)), "\(paar.datei): Info-Knopf fehlt")
        rowInfo(name).tap()
        XCTAssertTrue(rowInfoText(name).waitForExistence(timeout: 10), "\(paar.datei): Info-Blatt oeffnet nicht")
        XCTAssertEqual(currentLabel(rowInfoText(name)), try text(paar, "description"), "\(paar.datei): Beschreibung")
        let grund = try text(paar, "why"), dauer = dauerText(paar.input), gezeigt = texteImBlatt(mit: "atem.row.\(name).infoText")
        XCTAssertTrue(gezeigt.contains(grund), "\(paar.datei): Begruendung '\(grund)' fehlt: \(gezeigt)")
        XCTAssertTrue(gezeigt.contains { $0.hasSuffix("· ≈ \(dauer)") }, "\(paar.datei): Dauer \(dauer) fehlt: \(gezeigt)")
        schliesseBlatt(rowInfoText(name))
    }

    /// Gesamtdauer aller Abschnitte und Runden; „Halten bis Tippen" hat keine Dauer. Die App schreibt „m:ss min", unter einer Minute „n sec".
    private func dauerText(_ inhalt: KetteJson) -> String {
        let runden = max(inhalt["rounds"] as? Int ?? 1, 1), liste = sections(inhalt)
        let einmal = liste.isEmpty ? roundSeconds(inhalt) : liste.indices.reduce(0) { summe, i in
            summe + (liste[i]["seconds"] as? Int ?? roundSeconds(inhalt, section: i) * max(liste[i]["rounds"] as? Int ?? 1, 1))
        }
        let s = einmal * runden
        return s >= 60 ? String(format: "%d:%02d min", s / 60, s % 60) : "\(s) sec"
    }

    /// Alle Texte des Blatts (der Rollansicht, in der `kennung` steht), von oben nach unten; die Liste dahinter zaehlt nicht mit.
    private func texteImBlatt(mit kennung: String) -> [String] {
        func flach(_ knoten: any XCUIElementSnapshot) -> [any XCUIElementSnapshot] { [knoten] + knoten.children.flatMap(flach) }
        guard let baum = try? app.snapshot() else { return [] }
        let blatt = flach(baum).last { $0.elementType == .scrollView && flach($0).contains { $0.identifier == kennung } }
        return blatt.map { flach($0).filter { $0.elementType == .staticText }.map(\.label) } ?? []
    }

    /// Schliesst das oberste Blatt ueber den Knopf in seiner Leiste.
    private func schliesseBlatt(_ inhalt: XCUIElement) {
        let knopf = app.navigationBars.allElementsBoundByIndex.last { $0.buttons.firstMatch.exists && $0.buttons.firstMatch.isHittable }
        knopf?.buttons.firstMatch.tap()
        XCTAssertTrue(waitUntilGone(inhalt, timeout: 10), "Info-Blatt schliesst nicht")
    }

    // MARK: - Workouts

    /// Verhalten: When Claude jedes Programm und jede Uebung des Vertrags liefert, Then steht jedes Programm als Karte da, sein Info-Blatt zeigt
    /// Beschreibung, Begruendung und alle Schritte; eine eigene Uebung steht im Programm, das sie nennt, mit Wirkung und Anleitung.
    func testAC09_Workouts() throws {
        try fahre(.workouts) { geliefert in
            let programme = geliefert.map(\.paar).filter { $0.tool == "program_create" }
            for programm in programme { try pruefeProgramm(programm) }
            for uebung in geliefert.map(\.paar) where uebung.tool == "exercise_define" { try pruefeUebung(uebung, in: programme) }
        }
    }

    private func oeffneProgrammblatt(_ name: String) {
        let vorhanden = oeffneProgramme()
        XCTAssertEqual(vorhanden.filter { $0 == name }.count, 1, "'\(name)' soll genau einmal dastehen: \(vorhanden)")
        nachOben()
        XCTAssertTrue(scrollTo(karte(name, "info")), "Info-Knopf an '\(name)' fehlt")
        karte(name, "info").tap()
        XCTAssertTrue(app.meditationElement("workout.programInfo.recommendedText").waitForExistence(timeout: 10), "Info-Blatt oeffnet nicht")
    }

    private func pruefeProgramm(_ paar: KettenprobePaar) throws {
        let name = try paar.name()
        oeffneProgrammblatt(name)
        let grund = app.meditationElement("workout.programInfo.recommendedText")
        XCTAssertEqual(currentLabel(app.meditationElement("workout.programInfo.description")), try text(paar, "description"), "\(paar.datei): Beschreibung")
        XCTAssertEqual(currentLabel(grund), try text(paar, "why"), "\(paar.datei): Begruendung")
        XCTAssertEqual(currentLabel(karte(name, "symbol")), try text(paar, "symbol"), "\(paar.datei): Symbol")
        let gezeigt = texteImBlatt(mit: "workout.programInfo.recommendedText").filter { $0.range(of: "^[0-9]+(×|s)$", options: .regularExpression) != nil }
        XCTAssertEqual(gezeigt, try umfaenge(paar.input), "\(paar.datei): Umfang der Schritte")
        schliesseBlatt(grund)
    }

    /// Schritte, wie das Blatt sie zeigt: Teile sind je Runde ausgerollt, ohne Teile steht jeder Schritt einmal da.
    private func schritte(_ programm: KetteJson) throws -> [KetteJson] {
        let teile = programm["parts"] as? [KetteJson]
        return try (teile ?? [programm]).flatMap { teil -> [KetteJson] in
            let einmal = try XCTUnwrap(teil["steps"] as? [KetteJson], "Teil ohne steps")
            let runden = teile == nil ? 1 : try XCTUnwrap(teil["rounds"] as? Int, "Teil ohne rounds")
            return Array(repeating: einmal, count: runden).flatMap { $0 }
        }
    }

    /// Umfang jedes Schritts, wie das Blatt ihn zeigt („12×" oder „40s").
    private func umfaenge(_ programm: KetteJson) throws -> [String] {
        try schritte(programm).map { schritt in
            try (schritt["reps"] as? Int).map { "\($0)×" } ?? "\(try XCTUnwrap(schritt["workSeconds"] as? Int, "Schritt ohne Umfang"))s"
        }
    }

    /// Eine Uebung zeigt die App nur in einem Programm, das sie nennt.
    private func pruefeUebung(_ paar: KettenprobePaar, in programme: [KettenprobePaar]) throws {
        let programm = try XCTUnwrap(programme.first { Self.verweise($0.input).contains(paar.festeKennung) },
                                     "\(paar.datei): kein Programm-Paar nennt diese Uebung, die App zeigt sie nirgends")
        let stelle = try XCTUnwrap(try schritte(programm.input).firstIndex { $0["exerciseId"] as? String == paar.festeKennung })
        oeffneProgrammblatt(try programm.name())
        XCTAssertEqual(currentLabel(app.meditationElement("workout.programInfo.exerciseName.\(stelle)")), try paar.name(), "\(paar.datei): Name")
        let knopf = app.meditationElement("workout.programInfo.exerciseInfo.\(stelle)"), wirkung = app.meditationElement("exerciseDetail.effect")
        XCTAssertTrue(scrollTo(knopf), "\(paar.datei): Info-Knopf der Uebung fehlt")
        knopf.tap()
        XCTAssertTrue(wirkung.waitForExistence(timeout: 10), "\(paar.datei): Uebungs-Blatt oeffnet nicht")
        for feld in ["effect", "instructions"] {
            XCTAssertEqual(currentLabel(app.meditationElement("exerciseDetail.\(feld)")), try text(paar, feld), "\(paar.datei): \(feld)")
        }
        schliesseBlatt(wirkung)
        schliesseBlatt(app.meditationElement("workout.programInfo.recommendedText"))
    }

    // MARK: - Gewohnheiten

    /// Verhalten: When Claude jede Gewohnheit und jeden Stufenplan des Vertrags liefert, Then steht jede Karte unter „Heute" mit Symbol, Frage,
    /// Impuls oder Ziel und Wochensoll, und jede andere Gewohnheit als Zeile mit Symbol, Tagesziel bzw. Stufen.
    func testAC09_Gewohnheiten() throws {
        try fahre(.gewohnheiten, vorAnmeldung: { uhr = mittags(0) }) { geliefert in
            oeffneHeute()
            for (paar, b) in geliefert {
                if paar.tool == "challenge_create" {
                    try pruefeChallenge(paar, b, geliefert.map(\.paar))
                } else if paar.input["answer"] != nil {
                    try pruefeFragekarte(paar, b)
                } else {
                    try pruefeGewohnheit(paar)
                }
            }
        }
    }

    private func pruefeFragekarte(_ paar: KettenprobePaar, _ b: Bestellung) throws {
        let id = kartenId(b, gewohnheit: true)
        // Ohne Frage (fuellt sich selbst) steht der Name in der Karte.
        let frage = try paar.input["text"] as? String ?? paar.name()
        pruefeText(id, "challengeQuestionText", frage)
        pruefeText(id, "challengeSymbol", try text(paar, "symbol"))
        if let mal = (paar.input["rhythm"] as? KetteJson)?["times"] as? Int { erwarteWert(id, "challengeWeekLine_card-\(b.itemId)", "0/\(mal)") }
    }

    private func pruefeChallenge(_ paar: KettenprobePaar, _ b: Bestellung, _ gruppe: [KettenprobePaar]) throws {
        let id = kartenId(b, gewohnheit: false), liste = try stufen(paar.input)
        let tage = try XCTUnwrap(liste[0]["days"] as? Int), inhalt = try XCTUnwrap(liste[0]["content"] as? KetteJson)
        pruefeText(id, "challengeTitle", try text(paar, "title"))
        pruefeText(id, "challengeSymbol", try text(paar, "symbol"))
        erwarteWert(id, "challengeDayLabel", liste.count == 1 ? "1/\(tage)" : "1/\(liste.count) 1/\(tage)")
        if let ziel = inhalt["goal"] as? KetteJson {
            let art = try XCTUnwrap(ziel["type"] as? String), gezeigt = "challengeGoalLine_\(b.itemId)"
            guard let kennung = ziel["trackerId"] as? String else {
                return erwarteWert(id, gezeigt, "\(art):\(try XCTUnwrap(ziel["minutes"] as? Int))")
            }
            if let gewohnheit = gruppe.first(where: { $0.festeKennung == kennung }) {
                return erwarteWert(id, gezeigt, "\(art):\(try gewohnheit.name())")
            }
            // Mitgelieferte Gewohnheit: ihr Name steht nicht im Paar, er muss aber da sein.
            XCTAssertTrue((wert(in_(id, gezeigt)) ?? "").count > "\(art):".count, "\(paar.datei): Ziel \(kennung) ohne Namen")
            return
        }
        let erster = try XCTUnwrap((inhalt["impulses"] as? [KetteJson])?.first, "\(paar.datei): weder Ziel noch Impuls")
        let frage = erster["kind"] as? String == "question"
        pruefeText(id, frage ? "challengeQuestionText" : "challengeImpulseText", try XCTUnwrap(erster["text"] as? String))
    }

    private func pruefeGewohnheit(_ paar: KettenprobePaar) throws {
        let name = try paar.name(), art = try text(paar, "mode"), symbol = try text(paar, "symbol")
        XCTAssertTrue(sichtbar(zeile(name)), "\(paar.datei): '\(name)' fehlt in der Liste")
        XCTAssertTrue(zeile(name).staticTexts[symbol].firstMatch.exists, "\(paar.datei): Symbol \(symbol) fehlt")
        XCTAssertTrue(inZeile(name, "trackerStatus_\(art)").exists, "\(paar.datei): Zeile ist nicht von der Art \(art)")
        if let ziel = paar.input["dailyGoal"] as? Int {
            XCTAssertEqual(zahlen(currentLabel(inZeile(name, "trackerStatus_\(art)")) ?? ""), [0, ziel], "\(paar.datei): Tagesziel")
        }
        for stufe in paar.input["levels"] as? [KetteJson] ?? [] {
            let knopf = inZeile(name, "generic_" + (try XCTUnwrap(stufe["icon"] as? String)))
            XCTAssertEqual(currentLabel(knopf), try XCTUnwrap(stufe["name"] as? String), "\(paar.datei): Stufe")
        }
    }

    // MARK: - Erinnerungen

    /// Verhalten: When Claude jede Erinnerung des Vertrags samt ihrem Inhalt liefert, Then ist jede mit Uhrzeit, Wochentagen, Text und Ziel
    /// aus dem Paar beim System angemeldet und steht mit Titel und Uhrzeit in der Liste.
    func testAC09_Erinnerungen() throws {
        zusatzArgumente = Self.erinnerungsArgumente
        erlaubeMitteilungen()
        let alle = try gruppen(.erinnerungen)
        for (i, gruppe) in alle.enumerated() {
            if i > 0 { try neuesKonto() }
            // Erinnerung ohne Ziel und Erinnerung auf einen Stufenplan gibt es nur in Fassung 3 (#342).
            try anmelden(fassungen: "1,2,3")
            let erinnerungen = try liefereErinnerungen(gruppe)
            try holeAb(alle: erinnerungen.flatMap { [$0.inhalt, $0.bestellung].compactMap { $0 } }, fassungen: "1,2,3")
            oeffneAnmeldungen()
            for e in erinnerungen { try pruefeAnmeldung(e, "nach dem Abholen") }
            for e in erinnerungen {
                nachOben()
                try pruefeErinnerungszeile(e.bestellung, e.eingabe)
            }
            bild("Erinnerungen, Gruppe \(i + 1) von \(alle.count)")
            print("Kettenprobe erinnerungen, Gruppe \(i + 1): \(gruppe.map(\.datei))")
        }
    }

    // MARK: - Vollstaendigkeit

    /// Verhalten: Given das Verzeichnis der Paare, Then gehoert jedes Werkzeug zu genau einem Bereich, jedes Paar faehrt in genau einer
    /// Gruppe, und keine Gruppe reisst die Grenzen des Dienstes.
    func testAC09_KeinPaarOhneGruppe() throws {
        XCTAssertFalse(Self.paarDateien().isEmpty, "Verzeichnis der Paare ist leer oder fehlt: \(ChainDelivery.directory().path)")
        // #396: Der Satz der Meditation hat eine eigene Probe (KettenprobeSatzUITests), keine Zeile in einer Liste.
        let eigeneProbe: Set<String> = ["meditation_text_set"]
        let dateien = try Self.allePaare().filter { !eigeneProbe.contains($0.tool) }.map(\.datei).sorted()
        for paar in try Self.allePaare() where !eigeneProbe.contains(paar.tool) {
            XCTAssertEqual(Bereich.allCases.filter { $0.werkzeuge.contains(paar.tool) }.count, 1, "\(paar.datei): unbekanntes Werkzeug \(paar.tool)")
        }
        var gefahren: [String] = []
        for bereich in Bereich.allCases {
            for gruppe in try gruppen(bereich) {
                XCTAssertLessThanOrEqual(gruppe.count, bereich.hoechstens, "Gruppe zu gross: \(gruppe.map(\.datei))")
                gefahren += gruppe.map(\.datei)
            }
        }
        XCTAssertEqual(gefahren.sorted(), dateien, "Nicht jedes Paar faehrt genau einmal")
        print("Kettenprobe: \(dateien.count) Paare in \(Bereich.allCases.count) Bereichen")
    }
}
