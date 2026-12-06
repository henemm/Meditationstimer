//
//  LiveStepFieldsBreathTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #202 (S11 Sperrbildschirm fuer jede Meditation).
//  Spec: DOCS/specs/features/feature-202-sperrbildschirm.md, Test Plan Punkte 4, 5, 6 (AC-2, AC-3, AC-5).
//
//  Die Vorlage entsteht wie in der App: Lieferung aus Contracts/deliveries/valid/ -> ClaudeDelivery.read -> apply
//  -> AtemView.Preset -> FlowSpec(preset). Muster: MeditationStilleFlowTests.
//
//  Festgelegte Schnittstelle (Tech Lead, Phase 6 baut sie so):
//    LiveStepFields.breath(spec:cursor:label:phaseStart:) -> LiveStepFields.BreathStep (fields, sectionEnd, sessionEnd)
//    AtemView.sectionLabel(preset:cursor:) -> String   ("Section %d of %d · %@" mit Titel, "Silence", Muster
//                                                       oder "Hold your breath")
//  Erwartete Dauern werden aus dem Ablauf (FlowSpec) gerechnet und zusaetzlich an den Golden-Werten der Spec
//  (120 s, 80 s, 1500 s, 90 s) festgemacht. Texte kommen aus den bestehenden Schluesseln des App-Bundles, nie als
//  festes Deutsch.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class LiveStepFieldsBreathTests: XCTestCase {

    private typealias Json = [String: Any]
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let t0 = Date(timeIntervalSince1970: 1_800_001_000)

    // MARK: - Hilfen

    private func fixture(_ name: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(name)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json, "\(name) fehlt oder ist kein JSON")
        return try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
    }

    private func envelope(_ item: Json) -> Json {
        ["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
         "createdAt": "2026-12-06T10:15:00Z", "why": "Probe fuer #202.", "items": [item]]
    }

    private func preset(from delivery: Json, file: StaticString = #filePath, line: UInt = #line) throws -> AtemView.Preset {
        let read = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: delivery))
        let start = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (next, result) = apply(read, to: start, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied, "Lieferung nicht uebernommen", file: file, line: line)
        return try XCTUnwrap(next.presets.last, "keine Vorlage entstanden", file: file, line: line)
    }

    private func preset(_ fixtureName: String) throws -> AtemView.Preset {
        try preset(from: try fixture(fixtureName))
    }

    private var appBundle: Bundle { Bundle(for: Tracker.self) }

    private func loc(_ key: String) -> String {
        NSLocalizedString(key, bundle: appBundle, comment: "")
    }

    /// Abspieler-Text aus den bestehenden Schluesseln: "Section %d of %d · %@".
    private func expectedLabel(_ n: Int, _ total: Int, _ name: String) -> String {
        String(format: loc("Section %d of %d · %@"), n, total, name)
    }

    /// Dauer eines Abschnitts ab Cursor (einschliesslich aktuellem Schritt) bis Abschnittsende; Halten zaehlt 0.
    private func restOfSection(_ spec: FlowSpec, _ c: FlowCursor) -> Int {
        let section = spec.sections[c.section]
        let perRound = section.steps.reduce(0) { $0 + ($1.untilTap == true ? 0 : $1.seconds) }
        let restOfRound = section.steps[c.step...].reduce(0) { $0 + ($1.untilTap == true ? 0 : $1.seconds) }
        let laterRounds = max(max(section.rounds, 1) - c.round - 1, 0)
        return restOfRound + laterRounds * perRound
    }

    /// Dauer ab Cursor bis Sitzungsende; Halten zaehlt 0.
    private func restOfSession(_ spec: FlowSpec, _ c: FlowCursor) -> Int {
        var total = restOfSection(spec, c)
        for s in spec.sections[(c.section + 1)...] {
            total += max(s.rounds, 1) * s.steps.reduce(0) { $0 + ($1.untilTap == true ? 0 : $1.seconds) }
        }
        return total
    }

    /// Erster Cursor eines Abschnitts (Runde 0, Schritt 0).
    private func first(_ section: Int) -> FlowCursor { FlowCursor(section: section, round: 0, step: 0) }

    /// Bildet Abspieler-Text und Schrittfelder genau wie die App (Label aus der gehobenen Funktion).
    private func step(_ p: AtemView.Preset, _ c: FlowCursor, at start: Date) -> (label: String, step: LiveStepFields.BreathStep) {
        let label = AtemView.sectionLabel(preset: p, cursor: c)
        return (label, LiveStepFields.breath(spec: FlowSpec(p), cursor: c, label: label, phaseStart: start))
    }

    // MARK: - AC-2: Wim-Hof-Runden

    /// Verhalten (AC-2): Wim-Hof Abschnitt 1 (30x 2/2): orange Zeile = Abspieler-Text "Abschnitt 1 von 9 · <Muster>",
    /// gewoehnlicher Schritt, gross die Restzeit ueber alle 30 Runden (120 s), kleine Zeile entfaellt (Halten folgt);
    /// nach 10 Runden endet der Abschnitt 80 s nach Beginn von Runde 11.
    func testWimHofAbschnitt1EndeNachAllenRunden() throws {
        let p = try preset("breath-wim-hof-runden.json")
        let spec = FlowSpec(p)
        XCTAssertEqual(spec.sections.count, 9, "Wim-Hof wird zu 9 Abschnitten ausgerollt")
        XCTAssertEqual(p.resolved.count, spec.sections.count, "Vorlage und Ablauf haben gleich viele Abschnitte")

        let (label, s) = step(p, first(0), at: t0)
        XCTAssertEqual(label, expectedLabel(1, 9, p.resolved[0].patternString), "Abspieler-Text Abschnitt 1")
        XCTAssertEqual(s.fields.stepLabel, label, "Sperrbildschirm zeigt denselben Text wie der Abspieler")
        XCTAssertEqual(s.fields.stepKind, "timed")
        XCTAssertEqual(s.fields.totalOpen, true, "Es folgt noch ein Halten bis Tippen: Sitzungsende offen")
        XCTAssertNil(s.fields.stepStartDate, "Gewoehnlicher Schritt zaehlt nicht hoch")
        XCTAssertEqual(restOfSection(spec, first(0)), 120, "Golden: 30 Runden zu 4 s")
        XCTAssertEqual(s.sectionEnd, t0.addingTimeInterval(120), "Abschnittsende ueber alle 30 Runden")
        XCTAssertEqual(s.sessionEnd, t0.addingTimeInterval(TimeInterval(restOfSession(spec, first(0)))),
                       "Sitzungsende = Rest aller folgenden Schritte, Halten 0 s")

        let round11 = FlowCursor(section: 0, round: 10, step: 0)
        let t11 = t0.addingTimeInterval(40)
        let (label11, s11) = step(p, round11, at: t11)
        XCTAssertEqual(label11, label, "Zeile bleibt innerhalb des Abschnitts gleich")
        XCTAssertEqual(s11.sectionEnd, t11.addingTimeInterval(80), "Nach 10 Runden: Ende 80 s nach Beginn von Runde 11")
        XCTAssertEqual(s11.sectionEnd, s.sectionEnd, "Abschnittsende bleibt ueber die Runden stabil")

        // Mittlerer Schritt einer Runde: Rest des aktuellen Schritts zaehlt voll.
        let mid = FlowCursor(section: 0, round: 0, step: 1)
        let (_, sm) = step(p, mid, at: t0.addingTimeInterval(2))
        XCTAssertEqual(sm.sectionEnd, t0.addingTimeInterval(120), "Abschnittsende unabhaengig vom Schritt innerhalb der Runde")
    }

    /// Verhalten (AC-2): Abschnitt 2 (Halten bis Tippen): Art "hold", Zeile "Abschnitt 2 von 9 · <Luft anhalten>",
    /// Zaehler startet beim Beginn des Haltens, Sitzungsende offen; staleDate nil (Anzeige wird nicht grau).
    func testWimHofHaltenIstHoldMitOffenemEnde() throws {
        let p = try preset("breath-wim-hof-runden.json")
        let spec = FlowSpec(p)
        let hold = first(1)
        XCTAssertEqual(spec.sections[1].steps[0].untilTap, true, "Abschnitt 2 ist Halten bis Tippen")

        let (label, s) = step(p, hold, at: t0)
        XCTAssertEqual(label, expectedLabel(2, 9, loc("Hold your breath")))
        XCTAssertEqual(s.fields.stepLabel, label)
        XCTAssertEqual(s.fields.stepKind, "hold")
        XCTAssertEqual(s.fields.stepStartDate, t0, "Grosse Zahl zaehlt ab Beginn des Haltens hoch")
        XCTAssertEqual(s.fields.totalOpen, true, "Waehrend des Haltens hat die Sitzung kein bekanntes Ende")
        XCTAssertNil(s.fields.stepReps)
        XCTAssertNil(LiveActivityController.staleDate(step: s.fields, isPaused: false, now: t0),
                     "Halten hat kein Ende: kein Ablaufdatum, sonst graut iOS die Anzeige aus")
        // Sitzungsende: Halten zaehlt 0, also nur die noch folgenden Schritte (Golden 21 + 2 x (120 + 21) = 303 s).
        XCTAssertEqual(restOfSession(spec, hold), 303)
        XCTAssertEqual(s.sessionEnd, t0.addingTimeInterval(303), "Gesamtzeit laeuft waehrend des Haltens nicht weiter")

        // Spaeteres Halten (Abschnitt 8 von 9): weiterhin offen.
        let (label8, s8) = step(p, first(7), at: t0)
        XCTAssertEqual(label8, expectedLabel(8, 9, loc("Hold your breath")))
        XCTAssertEqual(s8.fields.stepKind, "hold")
        XCTAssertEqual(s8.fields.totalOpen, true, "Aktuelles Halten zaehlt mit: Sitzungsende offen")
    }

    /// Verhalten (AC-2): Abschnitt 9 nach dem letzten Halten: Sitzungsende bekannt (kleine Zeile sichtbar),
    /// Sitzungsende = Beginn + Restdauer aller folgenden Schritte, kein weiterlaufendes Halten mehr.
    func testWimHofLetzterAbschnittHatGesamtzeit() throws {
        let p = try preset("breath-wim-hof-runden.json")
        let spec = FlowSpec(p)
        let last = first(8)
        let (label, s) = step(p, last, at: t0)
        XCTAssertEqual(label, expectedLabel(9, 9, p.resolved[8].patternString))
        XCTAssertEqual(s.fields.stepLabel, label)
        XCTAssertEqual(s.fields.stepKind, "timed")
        XCTAssertEqual(s.fields.totalOpen, false, "Kein Halten mehr: Sitzungsende bekannt")
        XCTAssertEqual(restOfSession(spec, last), 21, "Golden: 5 + 15 + 1 s")
        XCTAssertEqual(s.sessionEnd, t0.addingTimeInterval(21))
        XCTAssertEqual(s.sectionEnd, t0.addingTimeInterval(21))

        // Abschnitt 7 (Atem nach dem zweiten Halten, vor dem dritten): Sitzungsende noch offen.
        let (_, s7) = step(p, first(6), at: t0)
        XCTAssertEqual(s7.fields.stepKind, "timed")
        XCTAssertEqual(s7.fields.totalOpen, true, "Halten folgt noch (Abschnitt 8): Sitzungsende offen")

        // Zweiter Schritt im letzten Abschnitt: Rest ab hier.
        let (_, sLast2) = step(p, FlowCursor(section: 8, round: 0, step: 1), at: t0.addingTimeInterval(5))
        XCTAssertEqual(sLast2.sessionEnd, t0.addingTimeInterval(21))
        XCTAssertEqual(sLast2.fields.totalOpen, false)
    }

    // MARK: - AC-3: Raster (Stille, Glocken, Satz)

    /// Verhalten (AC-3): Zazen 25, Cursor nach der ersten Glocke: Zeile "Abschnitt 1 von 2 · Sitzen", Abschnittsende
    /// 1500 s nach Abschnittsbeginn (Glocken mit 0 s verfaelschen die Summe nicht), Sitzungsende bekannt (1620 s).
    func testZazenGlockenZaehlenNull() throws {
        let p = try preset("breath-zazen-25.json")
        let spec = FlowSpec(p)
        XCTAssertEqual(spec.sections.count, 2)
        XCTAssertEqual(spec.sections[0].steps.first?.cue, .bell, "Zazen beginnt mit Glocke")
        let afterBell = FlowCursor(section: 0, round: 0, step: 1)
        let (label, s) = step(p, afterBell, at: t0)
        let title = try XCTUnwrap(p.resolved[0].title)
        XCTAssertEqual(title, "Sitzen", "Titel aus der Beispieldatei")
        XCTAssertEqual(label, expectedLabel(1, 2, title))
        XCTAssertEqual(s.fields.stepLabel, label)
        XCTAssertEqual(s.fields.stepKind, "timed")
        XCTAssertEqual(s.fields.totalOpen, false, "Kein Halten: Sitzungsende bekannt")
        XCTAssertEqual(s.sectionEnd, t0.addingTimeInterval(1500), "Abschnittsende ueber alle Stille-Stuecke, Glocken 0 s")
        XCTAssertEqual(s.sessionEnd, t0.addingTimeInterval(1620), "Sitzungsende = 1500 + 120 s")

        // Nach der zweiten Glocke (5 min spaeter): Abschnittsende bleibt dasselbe.
        let afterSecondBell = FlowCursor(section: 0, round: 0, step: 3)
        XCTAssertEqual(spec.sections[0].steps[2].cue, .bell)
        let (_, s2) = step(p, afterSecondBell, at: t0.addingTimeInterval(300))
        XCTAssertEqual(s2.sectionEnd, t0.addingTimeInterval(1500))
        XCTAssertEqual(s2.sessionEnd, t0.addingTimeInterval(1620))

        // Ausklang: Abschnitt 2 von 2, 120 s.
        let (label2, sOut) = step(p, FlowCursor(section: 1, round: 0, step: 1), at: t0)
        XCTAssertEqual(label2, expectedLabel(2, 2, try XCTUnwrap(p.resolved[1].title)))
        XCTAssertEqual(sOut.sectionEnd, t0.addingTimeInterval(120))
        XCTAssertEqual(sOut.sessionEnd, t0.addingTimeInterval(120))
    }

    /// Verhalten (AC-3): Ein Stille-Abschnitt ohne Titel heisst "Stille" (Schluessel "Silence").
    func testStilleOhneTitelHeisstStille() throws {
        let item: Json = ["kind": "breath", "itemId": "claude.unit-stille-ohne-titel-202", "revision": 1,
                          "name": "Stille ohne Titel", "symbol": "🔕",
                          "sections": [
                            ["type": "silence", "seconds": 300, "bell": ["atStart": true]],
                            ["type": "silence", "title": "Ausklang", "seconds": 60],
                          ]]
        let p = try preset(from: envelope(item))
        XCTAssertNil(p.resolved[0].title, "Probe braucht einen Abschnitt ohne Titel")
        let spec = FlowSpec(p)
        let (label, s) = step(p, FlowCursor(section: 0, round: 0, step: 1), at: t0)
        XCTAssertEqual(label, expectedLabel(1, spec.sections.count, loc("Silence")))
        XCTAssertEqual(s.fields.stepLabel, label)
        XCTAssertEqual(s.fields.stepKind, "timed")
        XCTAssertEqual(s.fields.totalOpen, false)
        XCTAssertEqual(s.sectionEnd, t0.addingTimeInterval(300))
        XCTAssertEqual(s.sessionEnd, t0.addingTimeInterval(360))
    }

    /// Verhalten (AC-3): Koerperreise Abschnitt 3: Zeile "Abschnitt 3 von 8 · <Titel>", ohne den Satz des Abschnitts;
    /// Abschnittsende = Beginn + Rest der 90 s.
    func testKoerperreiseZeigtTitelNichtDenSatz() throws {
        let p = try preset("breath-koerperreise-am-abend.json")
        let spec = FlowSpec(p)
        XCTAssertEqual(spec.sections.count, 8)
        let title = try XCTUnwrap(p.resolved[2].title)
        let sentence = try XCTUnwrap(p.resolved[2].text, "Abschnitt 3 traegt einen Satz")

        // Auf der Glocke (Dauer 0) und auf der Stille danach: Ende jeweils 90 s nach Abschnittsbeginn.
        for c in [FlowCursor(section: 2, round: 0, step: 0), FlowCursor(section: 2, round: 0, step: spec.sections[2].steps.count - 1)] {
            let (label, s) = step(p, c, at: t0)
            XCTAssertEqual(label, expectedLabel(3, 8, title))
            XCTAssertEqual(s.fields.stepLabel, label)
            XCTAssertFalse(label.contains(sentence), "Der Satz je Abschnitt erscheint nicht auf dem Sperrbildschirm")
            XCTAssertEqual(s.fields.stepKind, "timed")
            XCTAssertEqual(s.fields.totalOpen, false)
            XCTAssertEqual(s.sectionEnd, t0.addingTimeInterval(90), "Cursor \(c)")
            XCTAssertEqual(s.sessionEnd, t0.addingTimeInterval(TimeInterval(90 * 6)), "Rest: Abschnitte 3 bis 8, je 90 s")
        }
    }

    // MARK: - AC-5: Wortlaut aus bestehenden Schluesseln

    /// Verhalten (AC-5): Die Bezeichnungen stammen aus den bestehenden Schluesseln "Section %d of %d · %@",
    /// "Hold your breath" und "Silence"; alle drei sind im App-Bundle auf Deutsch und Englisch uebersetzt.
    func testBezeichnungenAusBestehendenSchluesseln() throws {
        for lang in ["de", "en"] {
            let path = try XCTUnwrap(appBundle.path(forResource: lang, ofType: "lproj"), "\(lang).lproj fehlt")
            let bundle = try XCTUnwrap(Bundle(path: path))
            for key in ["Section %d of %d · %@", "Hold your breath", "Silence"] {
                let value = bundle.localizedString(forKey: key, value: "§fehlt§", table: nil)
                XCTAssertNotEqual(value, "§fehlt§", "Schluessel '\(key)' fehlt in \(lang)")
            }
        }

        let wim = try preset("breath-wim-hof-runden.json")
        XCTAssertEqual(AtemView.sectionLabel(preset: wim, cursor: first(0)),
                       expectedLabel(1, 9, wim.resolved[0].patternString))
        XCTAssertEqual(AtemView.sectionLabel(preset: wim, cursor: first(1)),
                       expectedLabel(2, 9, loc("Hold your breath")))
        XCTAssertEqual(AtemView.sectionLabel(preset: wim, cursor: first(2)),
                       expectedLabel(3, 9, wim.resolved[2].patternString))

        let zazen = try preset("breath-zazen-25.json")
        XCTAssertEqual(AtemView.sectionLabel(preset: zazen, cursor: FlowCursor(section: 0, round: 0, step: 0)),
                       expectedLabel(1, 2, try XCTUnwrap(zazen.resolved[0].title)),
                       "Auch auf der Startglocke steht der Titel des Abschnitts")
    }

    // MARK: - AC-10: Paarvergleich der Abschnittsarten

    /// Verhalten (AC-10): Dieselbe Lieferung, nur der Abschnitt an Stelle 2 ist einmal Atem, einmal Halten bis Tippen
    /// und einmal Stille: drei verschiedene benannte Zustaende (timed + Muster, hold + "Luft anhalten", timed + "Stille").
    func testNurAbschnittsartVerschiedenGibtVerschiedeneZustaende() throws {
        let variants: [(String, Json)] = [
            ("atem", ["inhaleSeconds": 3, "exhaleSeconds": 6, "rounds": 4]),
            ("halten", ["untilTap": true]),
            ("stille", ["type": "silence", "seconds": 60]),
        ]
        var states: [String: (kind: String?, label: String?, open: Bool?)] = [:]
        for (name, second) in variants {
            let item: Json = ["kind": "breath", "itemId": "claude.unit-abschnittsart-\(name)-202", "revision": 1,
                              "name": "Abschnittsart \(name)", "symbol": "🫁",
                              "sections": [
                                ["inhaleSeconds": 4, "exhaleSeconds": 4, "rounds": 2],
                                second,
                                ["inhaleSeconds": 5, "exhaleSeconds": 5, "rounds": 1],
                              ]]
            let p = try preset(from: envelope(item))
            let spec = FlowSpec(p)
            XCTAssertEqual(spec.sections.count, 3, "Variante \(name): drei Abschnitte")
            let (label, s) = step(p, first(1), at: t0)
            XCTAssertEqual(s.fields.stepLabel, label, "Variante \(name)")
            states[name] = (s.fields.stepKind, s.fields.stepLabel, s.fields.totalOpen)

            switch name {
            case "atem":
                XCTAssertEqual(s.fields.stepKind, "timed")
                XCTAssertEqual(label, expectedLabel(2, 3, p.resolved[1].patternString))
                XCTAssertEqual(s.fields.totalOpen, false, "Kein Halten: Sitzungsende bekannt")
                XCTAssertEqual(s.sectionEnd, t0.addingTimeInterval(36), "4 Runden zu 9 s")
            case "halten":
                XCTAssertEqual(s.fields.stepKind, "hold")
                XCTAssertEqual(label, expectedLabel(2, 3, loc("Hold your breath")))
                XCTAssertEqual(s.fields.totalOpen, true, "Halten: Sitzungsende offen")
                XCTAssertEqual(s.fields.stepStartDate, t0)
                XCTAssertNil(LiveActivityController.staleDate(step: s.fields, isPaused: false, now: t0))
            default:
                XCTAssertEqual(s.fields.stepKind, "timed")
                XCTAssertEqual(label, expectedLabel(2, 3, loc("Silence")))
                XCTAssertEqual(s.fields.totalOpen, false)
                XCTAssertEqual(s.sectionEnd, t0.addingTimeInterval(60))
            }
        }
        let a = try XCTUnwrap(states["atem"]), h = try XCTUnwrap(states["halten"]), st = try XCTUnwrap(states["stille"])
        XCTAssertNotEqual(a.label, h.label, "Atem und Halten muessen verschieden benannt sein")
        XCTAssertNotEqual(a.label, st.label, "Atem und Stille muessen verschieden benannt sein")
        XCTAssertNotEqual(h.label, st.label, "Halten und Stille muessen verschieden benannt sein")
        XCTAssertNotEqual(a.kind, h.kind, "Atem und Halten muessen verschiedene Art haben")
        XCTAssertNotEqual(st.kind, h.kind, "Stille und Halten muessen verschiedene Art haben")
    }

    // MARK: - AC-12: Anzeigetexte Deutsch und Englisch

    private func lproj(_ lang: String) throws -> Bundle {
        let path = try XCTUnwrap(appBundle.path(forResource: lang, ofType: "lproj"), "\(lang).lproj fehlt im App-Bundle")
        return try XCTUnwrap(Bundle(path: path))
    }

    private func label(_ bundle: Bundle, _ n: Int, _ total: Int, _ name: String) -> String {
        String(format: bundle.localizedString(forKey: "Section %d of %d · %@", value: nil, table: nil), n, total, name)
    }

    /// Verhalten (AC-12): Die Zeile fuer Sperrbildschirm und Dynamic Island steht auf Deutsch "Abschnitt 2 von 9 ·
    /// Luft anhalten" bzw. "Abschnitt 1 von 2 · Sitzen", auf Englisch "Section 2 of 9 · Hold your breath" bzw.
    /// "Section 1 of 2 · Sitzen"; bei einer einzigen Folge immer "1 von 1 · Muster" (AC-13).
    func testAnzeigetexteDeutschUndEnglisch() throws {
        let de = try lproj("de"), en = try lproj("en")
        let wim = try preset("breath-wim-hof-runden.json")
        let zazen = try preset("breath-zazen-25.json")
        let sitzen = try XCTUnwrap(zazen.resolved[0].title)
        let zazenCursor = FlowCursor(section: 0, round: 0, step: 1)

        for bundle in [de, en] {
            let holdWord = bundle.localizedString(forKey: "Hold your breath", value: nil, table: nil)
            XCTAssertEqual(AtemView.sectionLabel(preset: wim, cursor: first(1), bundle: bundle), label(bundle, 2, 9, holdWord))
            XCTAssertEqual(AtemView.sectionLabel(preset: zazen, cursor: zazenCursor, bundle: bundle), label(bundle, 1, 2, sitzen))
            XCTAssertEqual(AtemView.sectionLabel(preset: wim, cursor: first(0), bundle: bundle),
                           label(bundle, 1, 9, wim.resolved[0].patternString))
        }
        // Wortlaut laut Freigabe (Golden), mit festen Sprach-Bundles unabhaengig von der Geraetesprache.
        XCTAssertEqual(AtemView.sectionLabel(preset: wim, cursor: first(1), bundle: de), "Abschnitt 2 von 9 · Luft anhalten")
        XCTAssertEqual(AtemView.sectionLabel(preset: zazen, cursor: zazenCursor, bundle: de), "Abschnitt 1 von 2 · Sitzen")
        XCTAssertEqual(AtemView.sectionLabel(preset: wim, cursor: first(1), bundle: en), "Section 2 of 9 · Hold your breath")
        XCTAssertEqual(AtemView.sectionLabel(preset: zazen, cursor: zazenCursor, bundle: en), "Section 1 of 2 · Sitzen")

        // Stille ohne Titel: "Stille" / "Silence".
        let item: Json = ["kind": "breath", "itemId": "claude.unit-stille-sprache-202", "revision": 1,
                          "name": "Stille Sprache", "symbol": "🔕",
                          "sections": [["type": "silence", "seconds": 120], ["type": "silence", "title": "Ende", "seconds": 60]]]
        let silent = try preset(from: envelope(item))
        for bundle in [de, en] {
            let word = bundle.localizedString(forKey: "Silence", value: nil, table: nil)
            XCTAssertEqual(AtemView.sectionLabel(preset: silent, cursor: first(0), bundle: bundle), label(bundle, 1, 2, word))
        }

        // Eine einzige Folge (wie "Box Breathing"): Sperrbildschirm zeigt immer "Abschnitt 1 von 1 · Muster".
        let single = AtemView.Preset(id: UUID(uuidString: "20220202-0000-4000-8000-000000000202")!, name: "Box", emoji: "🔲",
                                     inhale: 4, holdIn: 4, exhale: 4, holdOut: 4, repetitions: 5)
        XCTAssertEqual(FlowSpec(single).sections.count, 1)
        for bundle in [de, en] {
            XCTAssertEqual(AtemView.sectionLabel(preset: single, cursor: first(0), bundle: bundle),
                           label(bundle, 1, 1, single.resolved[0].patternString))
        }
        // Die Zeitangaben sind Datumswerte (System-Zeitanzeige im Widget), keine Texte.
        let s = LiveStepFields.breath(spec: FlowSpec(single), cursor: first(0),
                                      label: AtemView.sectionLabel(preset: single, cursor: first(0), bundle: de), phaseStart: t0)
        XCTAssertEqual(s.sectionEnd, t0.addingTimeInterval(80), "5 Runden zu 16 s")
        XCTAssertEqual(s.sessionEnd, t0.addingTimeInterval(80))
        XCTAssertEqual(s.fields.totalOpen, false)
    }
}
