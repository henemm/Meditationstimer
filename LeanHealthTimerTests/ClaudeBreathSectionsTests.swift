//
//  ClaudeBreathSectionsTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #180 (S2 Meditation: Atem mit Abschnitten, Halten bis Tippen, Kreis und Runden der Folge von Claude beschreiben).
//  Spec: DOCS/specs/features/feature-180-atem-abschnitte.md, Test Plan Punkt 7 (AC-1, AC-3, AC-4, AC-5, AC-9).
//  Lieferungen kommen aus Contracts/deliveries/valid/ und invalid/. Geprueft wird nur ueber bestehende Schnittstellen
//  (ClaudeDelivery.read, apply, AtemView.Preset, FlowSpec(preset)), damit die Datei gegen den heutigen Code uebersetzt.
//  Bestandsschutz (heute gruen, bleibt gruen): testBestandBoxBleibtUnveraendert.
//  #212 (S5): Ablehnung von sechs Abschnitten bewusst umgestellt (sechs gueltig, 31 abgelehnt; Faelle inline gebaut).
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class ClaudeBreathSectionsTests: XCTestCase {

    private typealias Json = [String: Any]
    private typealias Section = AtemView.BreathSection
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: - Hilfen

    private func fixture(_ folder: String, _ name: String, file: StaticString = #filePath) throws -> Json {
        let dir = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/\(folder)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent(name))) as? Json)
        return try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
    }

    private func fixtureData(_ folder: String, _ name: String) throws -> Data {
        try JSONSerialization.data(withJSONObject: try fixture(folder, name))
    }

    private func read(_ json: Json) throws -> ClaudeDelivery {
        try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
    }

    private func envelope(_ item: Json, format: String = "hhhaven.delivery/2", id: String = UUID().uuidString.lowercased()) -> Json {
        ["format": format, "deliveryId": id, "source": "claude", "createdAt": "2026-12-06T10:15:00Z",
         "why": "Probe fuer #180.", "items": [item]]
    }

    private func applied(_ delivery: ClaudeDelivery, to state: ClaudeApplyState? = nil) throws -> (ClaudeApplyState, AtemView.Preset) {
        let start = state ?? ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (next, result) = apply(delivery, to: start, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        return (next, try XCTUnwrap(next.presets.last, "keine Atemuebung entstanden"))
    }

    private func breath(_ i: Int, _ h: Int, _ e: Int, _ o: Int, _ r: Int) -> Section {
        Section(inhale: i, holdIn: h, exhale: e, holdOut: o, rounds: r)
    }
    private let hold = Section(inhale: 0, holdIn: 0, exhale: 0, holdOut: 0, rounds: 1, untilTap: true)

    // MARK: - AC-1 / AC-4: Wim-Hof-Runden ausrollen

    /// Verhalten: "Wim-Hof-Runden" wird gelesen und zu 9 Abschnitten (3 Folgerunden x 3 Abschnitte) mit Kreis ausgerollt.
    func testAusrollenWimHof() throws {
        let delivery = try ClaudeDelivery.read(try fixtureData("valid", "breath-wim-hof-runden.json"))
        let (_, preset) = try applied(delivery)
        XCTAssertEqual(preset.name, "Wim-Hof-Runden")
        XCTAssertEqual(preset.display, .circle, "Darstellung Kreis muss uebernommen werden")
        let sections = try XCTUnwrap(preset.sections, "Abschnitte fehlen")
        let round = [breath(2, 0, 2, 0, 30), hold, breath(5, 15, 1, 0, 1)]
        XCTAssertEqual(sections, round + round + round, "3 Folgerunden x 3 Abschnitte, Reihenfolge erhalten")
        XCTAssertEqual(sections[1].untilTap, true, "Abschnitt 2 ist Halten bis Tippen")
        XCTAssertEqual(FlowSpec(preset).sections.count, 9)
        XCTAssertEqual(preset.totalSeconds, 3 * (120 + 21), "Halten zaehlt 0")
    }

    // MARK: - AC-3: fuenf Abschnitte in Reihenfolge

    /// Verhalten: Die Anhalte-Tabelle laeuft als fuenf Abschnitte in gelieferter Reihenfolge, je mit Muster und Rundenzahl.
    func testAnhalteTabelleFlowSpecFuenfAbschnitteInReihenfolge() throws {
        let (_, preset) = try applied(try ClaudeDelivery.read(try fixtureData("valid", "breath-anhalte-tabelle.json")))
        let spec = FlowSpec(preset)
        XCTAssertEqual(spec.sections.count, 5)
        XCTAssertEqual(spec.sections.map(\.rounds), [4, 3, 3, 2, 2])
        let holds = [10, 15, 20, 25, 30]
        for (i, section) in spec.sections.enumerated() {
            XCTAssertEqual(section.steps.map(\.cue), [.inhale, .holdIn, .exhale], "Abschnitt \(i + 1): Muster")
            XCTAssertEqual(section.steps.map(\.seconds), [4, holds[i], 6], "Abschnitt \(i + 1): Zeiten")
        }
        XCTAssertNil(preset.display, "ohne display bleibt es bei Ringen")
        XCTAssertEqual(spec.totalSeconds, 395)
    }

    // MARK: - Ein Abschnitt bleibt flach

    /// Verhalten: Ein einzelner Atem-Abschnitt ohne Folgerunden wird in die flachen Felder geschrieben (keine sections).
    func testEinzelnerAbschnittBleibtFlach() throws {
        let item: Json = ["kind": "breath", "itemId": "claude.ein-abschnitt-180", "revision": 1, "name": "Ein Abschnitt", "symbol": "🌬",
                          "sections": [["inhaleSeconds": 4, "holdInSeconds": 2, "exhaleSeconds": 6, "rounds": 5]]]
        let (_, preset) = try applied(try read(envelope(item)))
        XCTAssertNil(preset.sections, "ein Abschnitt mit Folgerunde 1 bleibt flach")
        XCTAssertEqual([preset.inhale, preset.holdIn, preset.exhale, preset.holdOut, preset.repetitions], [4, 2, 6, 0, 5])
    }

    /// Verhalten: Ein einzelner Atem-Abschnitt mit drei Folgerunden wird zu drei gleichen Abschnitten ausgerollt.
    func testEinzelnerAbschnittMitFolgerundenWirdAusgerollt() throws {
        let item: Json = ["kind": "breath", "itemId": "claude.ein-abschnitt-runden-180", "revision": 1, "name": "Drei Runden", "symbol": "🌬",
                          "rounds": 3, "sections": [["inhaleSeconds": 4, "exhaleSeconds": 6, "rounds": 2]]]
        let (_, preset) = try applied(try read(envelope(item)))
        XCTAssertEqual(preset.sections, Array(repeating: breath(4, 0, 6, 0, 2), count: 3))
    }

    // MARK: - AC-9: Aktualisierung ohne display

    /// Verhalten: Eine Aktualisierung (hoehere revision) ohne display behaelt die lokale Darstellung Kreis.
    func testAktualisierungOhneDisplayBehaeltDarstellung() throws {
        let first = try ClaudeDelivery.read(try fixtureData("valid", "breath-kreis-flach.json"))
        let (state, preset1) = try applied(first)
        XCTAssertEqual(preset1.display, .circle, "Revision 1 traegt display circle")

        var item = try XCTUnwrap((try fixture("valid", "breath-kreis-flach.json")["items"] as? [Json])?.first)
        item["revision"] = 2
        item.removeValue(forKey: "display")
        item["inhaleSeconds"] = 5
        let (next, preset2) = try applied(try read(envelope(item, format: "hhhaven.delivery/1")), to: state)
        XCTAssertEqual(next.presets.count, 1, "Aktualisierung derselben itemId, keine zweite Atemuebung")
        XCTAssertEqual(preset2.inhale, 5, "Aktualisierung greift")
        XCTAssertEqual(preset2.display, .circle, "lokale Darstellung bleibt ohne display")
    }

    // MARK: - AC-9: Leser lehnt ab (Grenze 30 seit S5 #212, bewusst umgestellt)

    /// Verhalten (umgestellt durch #212): Der Leser nimmt Wim-Hof und sechs Abschnitte an, lehnt 31 Abschnitte sowie
    /// sections zusammen mit flachen Zeiten ab.
    func testLeserLiestSechsAbschnitteLehntEinunddreissigUndBeidesZugleichAb() throws {
        XCTAssertNoThrow(try ClaudeDelivery.read(try fixtureData("valid", "breath-wim-hof-runden.json")), "Wim-Hof muss lesbar sein")
        let section: Json = ["inhaleSeconds": 4, "exhaleSeconds": 6, "rounds": 1]
        func sections(_ n: Int) -> Json {
            ["kind": "breath", "itemId": "claude.abschnitte-212", "revision": 1, "name": "Viele Abschnitte", "symbol": "🌬",
             "sections": Array(repeating: section, count: n)]
        }
        let (_, six) = try applied(try read(envelope(sections(6))))
        XCTAssertEqual(six.sections?.count, 6, "sechs Abschnitte muessen gelesen werden (Grenze 30)")
        XCTAssertThrowsError(try read(envelope(sections(31))), "31 Abschnitte muessen abgelehnt werden")
        XCTAssertThrowsError(try ClaudeDelivery.read(try fixtureData("invalid", "breath-sections-and-flat.json")),
                             "sections zusammen mit flachen Atemzeiten muessen abgelehnt werden")
    }

    // MARK: - AC-5: Bestand

    /// Verhalten (Bestandsschutz): Box 4-4-4-4 im bisherigen Format bleibt flach, mit Ringen und denselben Zeiten.
    func testBestandBoxBleibtUnveraendert() throws {
        let item: Json = ["kind": "breath", "itemId": "claude.box-180", "revision": 1, "name": "Box 4-4-4-4", "symbol": "⬜️",
                          "inhaleSeconds": 4, "holdInSeconds": 4, "exhaleSeconds": 4, "holdOutSeconds": 4, "rounds": 4]
        let (_, preset) = try applied(try read(envelope(item, format: "hhhaven.delivery/1")))
        XCTAssertEqual(preset.name, "Box 4-4-4-4")
        XCTAssertNil(preset.sections)
        XCTAssertNil(preset.display)
        XCTAssertEqual([preset.inhale, preset.holdIn, preset.exhale, preset.holdOut, preset.repetitions], [4, 4, 4, 4, 4])
        XCTAssertEqual(preset.claude?.itemId, "claude.box-180")
        let spec = FlowSpec(preset)
        XCTAssertEqual(spec.sections.count, 1)
        XCTAssertEqual(spec.sections[0].steps.map(\.cue), [.inhale, .holdIn, .exhale, .holdOut])
        XCTAssertEqual(spec.totalSeconds, 64)
    }
}
