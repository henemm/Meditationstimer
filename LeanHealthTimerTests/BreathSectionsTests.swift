//
//  BreathSectionsTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #162 (G2): Atem-Abschnitte (Muster wechselt je Abschnitt).
//  Spec: DOCS/specs/features/feature-162-atem-abschnitte.md
//  AC-1, AC-2, AC-3, AC-6, AC-7, AC-8, AC-12a (AC-4 steht in FlowSpecBridgeTests).
//
//  NAMENSVERTRAG (der Developer richtet sich danach; Spec laesst diese Namen offen):
//   - `AtemView.BreathSection`: verschachtelt in `AtemView` (wie `AtemView.Preset`), Codable, Hashable,
//     memberwise `BreathSection(inhale:holdIn:exhale:holdOut:rounds:)` (alle Int).
//   - `BreathSection.patternString: String`: "inhale-holdIn-exhale-holdOut", ein abschliessendes
//     holdOut == 0 entfaellt ("4-7-8" statt "4-7-8-0").
//   - `AtemView.Preset.init(..., modifiedAt:, sections: [BreathSection]? = nil)`: `sections` ist das
//     LETZTE Init-Argument (nach `modifiedAt`), mit Standardwert nil.
//   - `Preset.sections: [BreathSection]?`, `Preset.resolved: [BreathSection]`.
//   - `Preset.withSections(_ sections: [BreathSection]) -> Preset`: Editor-Ergebnis sichern.
//        genau 1 Abschnitt  -> sections == nil, flache Felder = dieser Abschnitt (rounds -> repetitions)
//        2 oder mehr        -> sections == Eingabe, flache Felder spiegeln den ERSTEN Abschnitt
//     Alle anderen Felder (id, name, emoji, description, claude, modifiedAt) bleiben unveraendert.
//   - `FlowCursor` (top-level, `Equatable`): `FlowCursor(section:round:step:)`, alle 0-basiert.
//     `FlowCursor.next(in spec: FlowSpec) -> FlowCursor?`: naechster Schritt, sonst naechste Runde
//     (`rounds` auf mindestens 1 geklemmt), sonst naechster Abschnitt (Runde 0, Schritt 0), sonst nil (fertig).
//     Das Ueberspringen eines Haltens von 0 s besorgt die Bruecke `FlowSpec(preset)` (Schritt fehlt dort).
//   - `AtemView.liveActivityEndDate(start: Date, preset: Preset) -> Date` == start + preset.totalSeconds.
//

import XCTest
@testable import Lean_Health_Timer

final class BreathSectionsTests: XCTestCase {

    // MARK: - Hilfen

    private typealias Section = AtemView.BreathSection

    private func sec(_ i: Int, _ hi: Int, _ e: Int, _ ho: Int, _ r: Int) -> Section {
        Section(inhale: i, holdIn: hi, exhale: e, holdOut: ho, rounds: r)
    }

    private func preset(sections: [Section]?, flat: Section = Section(inhale: 4, holdIn: 4, exhale: 4, holdOut: 4, rounds: 10)) -> AtemView.Preset {
        AtemView.Preset(id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!,
                        name: "Test", emoji: "🌬️",
                        inhale: flat.inhale, holdIn: flat.holdIn, exhale: flat.exhale, holdOut: flat.holdOut,
                        repetitions: flat.rounds, sections: sections)
    }

    /// Laeuft den Cursor komplett ab (mit Notbremse gegen Endlosschleifen).
    private func walk(_ spec: FlowSpec) -> [FlowCursor] {
        var out: [FlowCursor] = []
        var c: FlowCursor? = FlowCursor(section: 0, round: 0, step: 0)
        while let cur = c, out.count < 2000 {
            out.append(cur)
            c = cur.next(in: spec)
        }
        return out
    }

    private func cues(_ walked: [FlowCursor], _ spec: FlowSpec) -> [StepCue] {
        walked.map { spec.sections[$0.section].steps[$0.step].cue }
    }

    // MARK: - AC-1: Alt-JSON

    /// Verhalten: Ein altes Atem-Preset ohne `sections` wird gelesen, ohne dass etwas verloren geht.
    func testAC1_AltJsonOhneSectionsIstNil() throws {
        let json = #"{"id":"11111111-2222-3333-4444-555555555555","name":"Alt","emoji":"🌬️","inhale":4,"holdIn":0,"exhale":6,"holdOut":2,"repetitions":5}"#
        let p = try JSONDecoder().decode(AtemView.Preset.self, from: Data(json.utf8))
        XCTAssertNil(p.sections)
        XCTAssertEqual(p.name, "Alt")
        XCTAssertEqual([p.inhale, p.holdIn, p.exhale, p.holdOut, p.repetitions], [4, 0, 6, 2, 5])
        XCTAssertEqual(p.totalSeconds, 12 * 5)
    }

    /// Verhalten: Eine gespeicherte Liste mit Alt- und Neu-Presets bleibt lesbar (kein Rueckfall auf die Standardliste).
    func testAC1_ListeMitAltUndNeuBleibtLesbar() throws {
        let old = #"{"id":"11111111-2222-3333-4444-555555555555","name":"Alt","emoji":"🌬️","inhale":4,"holdIn":0,"exhale":6,"holdOut":2,"repetitions":5}"#
        let new = preset(sections: [sec(4, 0, 4, 0, 2), sec(4, 7, 8, 0, 3)], flat: sec(4, 0, 4, 0, 2))
        let newJson = String(decoding: try JSONEncoder().encode(new), as: UTF8.self)
        let list = try JSONDecoder().decode([AtemView.Preset].self, from: Data("[\(old),\(newJson)]".utf8))
        XCTAssertEqual(list.count, 2)
        XCTAssertNil(list[0].sections)
        XCTAssertEqual(list[1].sections?.count, 2)
    }

    /// Verhalten: `resolved` eines Presets ohne Abschnitte ist ein Abschnitt aus den flachen Feldern.
    func testAC1_ResolvedOhneSectionsAusFlachenFeldern() {
        let p = preset(sections: nil, flat: sec(4, 7, 8, 0, 6))
        XCTAssertEqual(p.resolved, [sec(4, 7, 8, 0, 6)])
    }

    /// Verhalten: `resolved` mit Abschnitten liefert genau diese Abschnitte, auch bei leerer Liste der Rueckfall auf flach.
    func testAC1_ResolvedMitSectionsUndLeereListe() {
        let three = [sec(4, 0, 4, 0, 2), sec(4, 7, 8, 0, 3), sec(1, 1, 1, 1, 1)]
        XCTAssertEqual(preset(sections: three).resolved, three)
        XCTAssertEqual(preset(sections: [], flat: sec(5, 0, 5, 0, 3)).resolved, [sec(5, 0, 5, 0, 3)])
    }

    // MARK: - AC-2: Rundreise

    /// Verhalten: Ein Preset mit drei Abschnitten ueberlebt Speichern und Laden unveraendert.
    func testAC2_RundreiseMitDreiAbschnitten() throws {
        let p = preset(sections: [sec(4, 0, 4, 0, 2), sec(4, 7, 8, 0, 3), sec(1, 1, 1, 1, 1)])
        let back = try JSONDecoder().decode(AtemView.Preset.self, from: try JSONEncoder().encode(p))
        XCTAssertEqual(back, p)
        XCTAssertEqual(back.sections?.count, 3)
    }

    // MARK: - AC-3: Gesamtdauer

    /// Verhalten: Die Gesamtdauer summiert (Zyklus x Runden) ueber alle Abschnitte; Runden 0 zaehlt als 1.
    func testAC3_GesamtdauerSummeUeberAbschnitte() {
        // (4+0+4+0)*3 = 24, (4+7+8+0)*max(1,0) = 19, (1+1+1+1)*2 = 8
        let p = preset(sections: [sec(4, 0, 4, 0, 3), sec(4, 7, 8, 0, 0), sec(1, 1, 1, 1, 2)])
        XCTAssertEqual(p.totalSeconds, 51)
    }

    /// Verhalten: Ohne Abschnitte bleibt die Gesamtdauer wie heute (Box Breathing 16 s x 10 = 160 s).
    func testAC3_GesamtdauerEinAbschnittWieHeute() {
        XCTAssertEqual(preset(sections: nil, flat: sec(4, 4, 4, 4, 10)).totalSeconds, 160)
        XCTAssertEqual(preset(sections: nil, flat: sec(4, 0, 6, 0, 0)).totalSeconds, 10)
    }

    // MARK: - AC-6: Abspielreihenfolge (Cursor)

    /// Verhalten: Ein Mehr-Abschnitt-Ablauf spielt Schritt -> Runde -> Abschnitt -> fertig, mit richtigen Zaehlern.
    func testAC6_CursorReihenfolgeMehrAbschnitt() {
        // Abschnitt 1: Einatmen, Halten, Ausatmen x 2 Runden; Abschnitt 2: Einatmen, Ausatmen, Halten(aus) x 1 Runde
        let p = preset(sections: [sec(2, 1, 2, 0, 2), sec(3, 0, 3, 2, 1)])
        let spec = FlowSpec(p)
        let expected: [FlowCursor] = [
            FlowCursor(section: 0, round: 0, step: 0), FlowCursor(section: 0, round: 0, step: 1), FlowCursor(section: 0, round: 0, step: 2),
            FlowCursor(section: 0, round: 1, step: 0), FlowCursor(section: 0, round: 1, step: 1), FlowCursor(section: 0, round: 1, step: 2),
            FlowCursor(section: 1, round: 0, step: 0), FlowCursor(section: 1, round: 0, step: 1), FlowCursor(section: 1, round: 0, step: 2),
        ]
        XCTAssertEqual(walk(spec), expected)
    }

    /// Verhalten: Ein Halten von 0 Sekunden kommt in der Abfolge nicht vor, das letzte Halten (aus) der letzten Runde schon.
    func testAC6_NullSekundenHaltenUeberspringenLetztesHoldOutGespielt() {
        let p = preset(sections: [sec(2, 0, 2, 0, 1), sec(3, 0, 3, 2, 2)])
        let spec = FlowSpec(p)
        XCTAssertEqual(cues(walk(spec), spec),
                       [.inhale, .exhale,
                        .inhale, .exhale, .holdOut,
                        .inhale, .exhale, .holdOut])
        XCTAssertEqual(walk(spec).last, FlowCursor(section: 1, round: 1, step: 2))
    }

    /// Verhalten: `rounds` 0 wird als eine Runde gespielt.
    func testAC6_RundenNullWirdAlsEinsGespielt() {
        let p = preset(sections: [sec(2, 0, 2, 0, 0), sec(2, 0, 2, 0, 0)])
        let spec = FlowSpec(p)
        XCTAssertEqual(walk(spec), [
            FlowCursor(section: 0, round: 0, step: 0), FlowCursor(section: 0, round: 0, step: 1),
            FlowCursor(section: 1, round: 0, step: 0), FlowCursor(section: 1, round: 0, step: 1),
        ])
    }

    /// Verhalten: Nach dem letzten Schritt ist die Uebung fertig (`next` liefert nil).
    func testAC6_NachLetztemSchrittFertig() {
        let p = preset(sections: [sec(2, 0, 2, 0, 1), sec(2, 0, 2, 0, 1)])
        let spec = FlowSpec(p)
        XCTAssertNil(FlowCursor(section: 1, round: 0, step: 1).next(in: spec))
    }

    /// Verhalten: Eine Ein-Abschnitt-Vorgabe (Box Breathing) spielt genau die heutige Folge: 10 Runden x 4 Phasen.
    func testAC6_EinAbschnittGleichHeute() {
        let spec = FlowSpec(preset(sections: nil, flat: sec(4, 4, 4, 4, 10)))
        let walked = walk(spec)
        XCTAssertEqual(walked.count, 40)
        XCTAssertEqual(cues(Array(walked.prefix(8)), spec),
                       [.inhale, .holdIn, .exhale, .holdOut, .inhale, .holdIn, .exhale, .holdOut])
        XCTAssertEqual(walked.last, FlowCursor(section: 0, round: 9, step: 3))
    }

    // MARK: - AC-7: Spiegelung beim Sichern

    /// Verhalten: Ab zwei Abschnitten spiegeln die flachen Felder den ersten Abschnitt (Liste, Info, Claude sehen Abschnitt 1).
    func testAC7_ZweiAbschnitteSpiegelnErsten() {
        let first = sec(4, 7, 8, 0, 3)
        let second = sec(1, 1, 1, 1, 5)
        let saved = preset(sections: nil, flat: sec(9, 9, 9, 9, 9)).withSections([first, second])
        XCTAssertEqual(saved.sections, [first, second])
        XCTAssertEqual([saved.inhale, saved.holdIn, saved.exhale, saved.holdOut, saved.repetitions], [4, 7, 8, 0, 3])
        XCTAssertEqual(saved.id.uuidString, "11111111-2222-3333-4444-555555555555")
        XCTAssertEqual(saved.name, "Test")
    }

    /// Verhalten: Genau ein Abschnitt wird flach gespeichert (`sections == nil`), die flachen Felder tragen ihn.
    func testAC7_EinAbschnittWirdFlachGespeichert() {
        let only = sec(5, 0, 5, 0, 12)
        let saved = preset(sections: [sec(1, 1, 1, 1, 1), sec(2, 2, 2, 2, 2)]).withSections([only])
        XCTAssertNil(saved.sections)
        XCTAssertEqual([saved.inhale, saved.holdIn, saved.exhale, saved.holdOut, saved.repetitions], [5, 0, 5, 0, 12])
    }

    // MARK: - AC-8: Musterformat

    /// Verhalten: Das abschliessende Halten (aus) von 0 entfaellt in der Anzeige.
    func testAC8_MusterOhneEndNull() {
        XCTAssertEqual(sec(4, 7, 8, 0, 1).patternString, "4-7-8")
    }

    /// Verhalten: Ohne Nullen wird das volle Muster gezeigt.
    func testAC8_MusterVollstaendig() {
        XCTAssertEqual(sec(4, 4, 4, 4, 1).patternString, "4-4-4-4")
    }

    /// Verhalten: Nur die End-Null entfaellt, eine Null in der Mitte bleibt.
    func testAC8_MusterMitMittlererNull() {
        XCTAssertEqual(sec(4, 0, 6, 0, 1).patternString, "4-0-6")
    }

    // MARK: - AC-12a: Live-Activity-Ende

    /// Verhalten: Das Ende der Live Activity liegt eine Gesamtdauer (Summe aller Abschnitte) nach dem Start.
    func testAC12a_EndeLiveActivityIstSummeAllerAbschnitte() {
        let p = preset(sections: [sec(4, 0, 4, 0, 3), sec(4, 7, 8, 0, 0), sec(1, 1, 1, 1, 2)])
        XCTAssertEqual(p.totalSeconds, 51)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertEqual(AtemView.liveActivityEndDate(start: start, preset: p), start.addingTimeInterval(51))
        // Nicht nur die Dauer von Abschnitt 1 (24 s):
        XCTAssertNotEqual(AtemView.liveActivityEndDate(start: start, preset: p), start.addingTimeInterval(24))
    }

    // MARK: - #163 (G3): Halten bis Tippen
    //
    //  NAMENSVERTRAG #163 (vom QA-Writer festgelegt, Spec laesst diese Namen offen):
    //   - `BreathSection(inhale:holdIn:exhale:holdOut:rounds:untilTap:)`, `untilTap: Bool? = nil` als LETZTES Feld.
    //   - `AtemView.holdElapsedSeconds(phaseStart: Date, now: Date) -> Int`: ganze Sekunden seit phaseStart, mindestens 0.
    //   - `AtemView.holdTapAccepted(phaseStart: Date, now: Date) -> Bool`: false in der ersten Sekunde (< 1,0 s), danach true.
    //   - `AtemView.stepIsFinished(_ step: FlowStep, phaseStart: Date, now: Date) -> Bool`:
    //        Tipp-Schritt (`untilTap == true`) nie, sonst `now - phaseStart >= step.seconds`.
    //   - `AtemView.liveActivityEndDate(start:preset:held:)`, `held: Int = 0`.

    private func hold() -> Section {
        Section(inhale: 0, holdIn: 0, exhale: 0, holdOut: 0, rounds: 1, untilTap: true)
    }

    /// Verhalten (AC-1): Ein altes Preset und ein alter Abschnitt ohne `untilTap` werden gelesen; `untilTap` ist nil.
    func testAC1_163_AltJsonOhneUntilTapIstNil() throws {
        let sectionJson = #"{"inhale":4,"holdIn":0,"exhale":6,"holdOut":0,"rounds":3}"#
        let s = try JSONDecoder().decode(Section.self, from: Data(sectionJson.utf8))
        XCTAssertNil(s.untilTap)
        XCTAssertEqual(s, sec(4, 0, 6, 0, 3))
        let presetJson = #"{"id":"11111111-2222-3333-4444-555555555555","name":"Alt","emoji":"🌬️","inhale":4,"holdIn":0,"exhale":6,"holdOut":2,"repetitions":5,"sections":[\#(sectionJson),\#(sectionJson)]}"#
        let p = try JSONDecoder().decode(AtemView.Preset.self, from: Data(presetJson.utf8))
        XCTAssertEqual(p.sections?.count, 2)
        XCTAssertTrue((p.sections ?? []).allSatisfy { $0.untilTap == nil })
    }

    /// Verhalten (AC-2): Ein Preset mit normalen Abschnitten und einem Halte-Abschnitt ueberlebt Speichern und Laden.
    func testAC2_163_RundreiseMitHalteAbschnitt() throws {
        let p = preset(sections: [sec(4, 0, 4, 0, 2), hold(), sec(4, 7, 8, 0, 3)])
        let back = try JSONDecoder().decode(AtemView.Preset.self, from: try JSONEncoder().encode(p))
        XCTAssertEqual(back, p)
        XCTAssertEqual(back.sections?[1].untilTap, true)
        XCTAssertNil(back.sections?[0].untilTap)
    }

    /// Verhalten (AC-3): Der Halte-Abschnitt zaehlt 0 Sekunden zur Dauer; ohne Halten bleibt alles wie heute.
    func testAC3_163_GesamtdauerOhneHalteAbschnitt() {
        XCTAssertEqual(hold().totalSeconds, 0)
        let p = preset(sections: [sec(4, 0, 4, 0, 3), hold(), sec(1, 1, 1, 1, 2)])
        XCTAssertEqual(p.totalSeconds, 24 + 0 + 8)
        XCTAssertEqual(preset(sections: nil, flat: sec(4, 4, 4, 4, 10)).totalSeconds, 160)
    }

    /// Verhalten (AC-3): Ein Halte-Abschnitt allein hat die Dauer 0.
    func testAC3_163_NurHalteAbschnittHatDauerNull() {
        XCTAssertEqual(preset(sections: [hold(), hold()]).totalSeconds, 0)
    }

    /// Verhalten: Die Anzeige nennt den Halte-Abschnitt "Halten bis Tippen" (EN "Hold until tap").
    func testAC3_163_MusterTextHalteAbschnitt() {
        XCTAssertTrue(["Halten bis Tippen", "Hold until tap"].contains(hold().patternString), hold().patternString)
        XCTAssertEqual(sec(4, 7, 8, 0, 1).patternString, "4-7-8")
    }

    /// Verhalten: Ein einzelner Halte-Abschnitt bleibt beim Sichern ein Abschnitt (wird nicht zu flachen Feldern).
    func testAC12_163_EinzelnerHalteAbschnittBleibtSections() {
        let saved = preset(sections: nil).withSections([hold()])
        XCTAssertEqual(saved.sections, [hold()])
    }

    /// Verhalten (AC-5): Halte-Abschnitt in der Mitte: Tipp-Schritt genau einmal, danach der naechste Abschnitt.
    func testAC5_163_CursorHalteAbschnittInDerMitte() {
        let spec = FlowSpec(preset(sections: [sec(2, 0, 2, 0, 1), hold(), sec(3, 0, 3, 0, 1)]))
        let walked = walk(spec)
        XCTAssertEqual(walked, [
            FlowCursor(section: 0, round: 0, step: 0), FlowCursor(section: 0, round: 0, step: 1),
            FlowCursor(section: 1, round: 0, step: 0),
            FlowCursor(section: 2, round: 0, step: 0), FlowCursor(section: 2, round: 0, step: 1),
        ])
        XCTAssertEqual(cues(walked, spec), [.inhale, .exhale, .holdOut, .inhale, .exhale])
        let tapSteps = walked.filter { spec.sections[$0.section].steps[$0.step].untilTap == true }
        XCTAssertEqual(tapSteps, [FlowCursor(section: 1, round: 0, step: 0)])
    }

    /// Verhalten (AC-5/AC-9): Halte-Abschnitt am Ende: nach dem Tipp-Schritt ist die Uebung fertig.
    func testAC5_163_CursorHalteAbschnittAmEnde() {
        let spec = FlowSpec(preset(sections: [sec(2, 0, 2, 0, 2), hold()]))
        let walked = walk(spec)
        XCTAssertEqual(walked.last, FlowCursor(section: 1, round: 0, step: 0))
        XCTAssertNil(FlowCursor(section: 1, round: 0, step: 0).next(in: spec))
        XCTAssertEqual(walked.count, 5)
    }

    /// Verhalten (AC-6): Die gehaltene Zeit kommt aus dem Startdatum der Phase, nicht aus einem Zaehler.
    func testAC6_163_HalteZeitAusPhaseStart() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertEqual(AtemView.holdElapsedSeconds(phaseStart: t0, now: t0), 0)
        XCTAssertEqual(AtemView.holdElapsedSeconds(phaseStart: t0, now: t0.addingTimeInterval(0.9)), 0)
        XCTAssertEqual(AtemView.holdElapsedSeconds(phaseStart: t0, now: t0.addingTimeInterval(65.4)), 65)
        XCTAssertEqual(AtemView.holdElapsedSeconds(phaseStart: t0, now: t0.addingTimeInterval(3600)), 3600)
        XCTAssertEqual(AtemView.holdElapsedSeconds(phaseStart: t0, now: t0.addingTimeInterval(-5)), 0)
    }

    /// Verhalten (AC-6): Ein Tipp-Schritt endet nie von selbst, egal wie viel Zeit vergeht; ein Zeit-Schritt endet nach seiner Dauer.
    func testAC6_163_TippSchrittEndetNieVonSelbst() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        let tap = FlowStep(cue: .holdOut, seconds: 0, text: nil, say: nil, untilTap: true)
        let timed = FlowStep(cue: .inhale, seconds: 4, text: nil, say: nil)
        for dt in [0.0, 1, 4, 60, 3600, 86_400] {
            XCTAssertFalse(AtemView.stepIsFinished(tap, phaseStart: t0, now: t0.addingTimeInterval(dt)), "Tipp-Schritt endete nach \(dt) s")
        }
        XCTAssertFalse(AtemView.stepIsFinished(timed, phaseStart: t0, now: t0.addingTimeInterval(3.9)))
        XCTAssertTrue(AtemView.stepIsFinished(timed, phaseStart: t0, now: t0.addingTimeInterval(4)))
    }

    /// Verhalten (AC-7): Ein Tipp in der ersten Sekunde wird ignoriert, danach beendet er das Halten.
    func testAC7_163_FehltippSperreEineSekunde() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertFalse(AtemView.holdTapAccepted(phaseStart: t0, now: t0))
        XCTAssertFalse(AtemView.holdTapAccepted(phaseStart: t0, now: t0.addingTimeInterval(0.5)))
        XCTAssertFalse(AtemView.holdTapAccepted(phaseStart: t0, now: t0.addingTimeInterval(0.99)))
        XCTAssertTrue(AtemView.holdTapAccepted(phaseStart: t0, now: t0.addingTimeInterval(1.0)))
        XCTAssertTrue(AtemView.holdTapAccepted(phaseStart: t0, now: t0.addingTimeInterval(30)))
    }

    /// Verhalten (AC-13): Ohne `held` (Standard 0) gleicher Zeitpunkt wie heute; mit `held` um die gehaltene Zeit verschoben.
    func testAC13_163_LiveActivityEndeMitGehaltenerZeit() {
        let p = preset(sections: [sec(4, 0, 4, 0, 3), hold(), sec(1, 1, 1, 1, 2)])
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertEqual(p.totalSeconds, 32)
        XCTAssertEqual(AtemView.liveActivityEndDate(start: start, preset: p), start.addingTimeInterval(32))
        XCTAssertEqual(AtemView.liveActivityEndDate(start: start, preset: p, held: 0), start.addingTimeInterval(32))
        XCTAssertEqual(AtemView.liveActivityEndDate(start: start, preset: p, held: 45), start.addingTimeInterval(77))
    }

    // MARK: - AC-16 / AC-17 (Nachtrag Adversary-Runde 1, #163)
    //  API-Festlegung: `AtemView.Preset.cardSummary: String` (Zeile der Vorgaben-Karte).

    /// Verhalten (AC-17): Beginnt ein Preset mit Halten, zeigt die Karte Muster und Runden des ersten normalen Abschnitts.
    func testAC17_163_KarteBeiHalteAnfangZeigtNormalesMuster() {
        let p = preset(sections: [hold(), sec(4, 4, 4, 4, 5)], flat: sec(0, 0, 0, 0, 1))
        XCTAssertTrue(p.cardSummary.hasPrefix("4-4-4-4 · 5x · ≈ "), p.cardSummary)
        XCTAssertTrue(p.cardSummary.contains("1:20"), p.cardSummary)
        XCTAssertFalse(p.cardSummary.contains("0-0-0-0"), p.cardSummary)
        XCTAssertFalse(p.cardSummary.contains("0 sec"), p.cardSummary)
    }

    /// Verhalten (AC-17): Ohne Halten bleibt die Kartenzeile unveraendert wie heute.
    func testAC17_163_KarteOhneHaltenUnveraendert() {
        let p = preset(sections: nil, flat: sec(4, 4, 4, 4, 5))
        XCTAssertEqual(p.cardSummary, "\(p.rhythmString) · \(p.repetitions)x · ≈ \(p.totalDurationString)")
    }

    /// Verhalten (AC-17): Ein einzelner Halte-Abschnitt zeigt "1x" und nie "0-0-0-0".
    func testAC17_163_KarteNurHalteAbschnitt() {
        let p = preset(sections: nil).withSections([hold()])
        XCTAssertTrue(p.cardSummary.contains("1x"), p.cardSummary)
        XCTAssertFalse(p.cardSummary.contains("0-0-0-0"), p.cardSummary)
    }

    /// Verhalten (AC-16): Eine leere Abschnittsliste macht das Preset nie abschnittslos leer.
    func testAC16_163_LeereListeLaesstPresetUnveraendertGueltig() {
        let base = preset(sections: [sec(4, 0, 4, 0, 3), hold()])
        let saved = base.withSections([])
        XCTAssertFalse(saved.resolved.isEmpty, "Preset darf nie ohne Abschnitt enden")
    }
}
