//
//  MeditationStilleFlowTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #211 (S4 Meditation: benannte Meditation mit Stille und Glocken, Liste "Meditationen").
//  Spec: DOCS/specs/features/feature-211-meditation-stille-glocken.md, Test Plan Punkt 6 (AC-2, AC-7).
//
//  Die Vorlage entsteht wie in der App: Lieferung aus Contracts/deliveries/valid/ (oder als JSON hier) -> ClaudeDelivery.read
//  -> apply -> AtemView.Preset -> FlowSpec(preset). So uebersetzt die Datei gegen den heutigen Code (keine neuen Symbole) und
//  ist rot ueber das Verhalten: heute verwirft der Leser jede Lieferung mit Stille-Abschnitt.
//
//  Ablauf-Vergleich: Die Schritte aller Abschnitte werden ausgerollt (Schritte x Runden) und nur als "cue seconds" verglichen.
//  Stille = `.rest`-Schritte, Glocke = `.bell`-Schritt mit Dauer 0 (Muster der offenen Meditation, G7).
//  Schlussgong: steht als `endGong` an der gespeicherten Vorlage (fehlt = Schlussgong, nur `false` = ohne). Traegt der
//  Ablauf (FlowSpec) selbst ein Feld `endGong`, muss es dazu passen. Golden-Werte stehen als Literale hier.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class MeditationStilleFlowTests: XCTestCase {

    private typealias Json = [String: Any]
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: - Hilfen

    private func fixture(_ name: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(name)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json, "\(name) fehlt oder ist kein JSON")
        return try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
    }

    private func envelope(_ item: Json) -> Json {
        ["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
         "createdAt": "2026-12-06T10:15:00Z", "why": "Probe fuer #211.", "items": [item]]
    }

    /// Liest und uebernimmt eine Lieferung wie die App; liefert die entstandene Vorlage.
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

    /// Ausgerollter Ablauf als "cue seconds" (Stille-Stuecke mit Dauer 0 fallen weg, sie sind kein Ablaufinhalt).
    private func flat(_ spec: FlowSpec) -> [String] {
        // In Einzelschritten mit festen Typen: als Kette braucht der Typpruefer von Xcode 26 zu lange (CI, #211).
        var result: [String] = []
        for section in spec.sections {
            for _ in 0..<max(section.rounds, 0) {
                for step in section.steps where !(step.cue == .rest && step.seconds == 0) {
                    let cue: String = step.cue.rawValue
                    let seconds: String = String(describing: step.seconds)
                    result.append(cue + " " + seconds)
                }
            }
        }
        return result
    }

    private func json<T: Encodable>(_ value: T) throws -> Json {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: try JSONEncoder().encode(value)) as? Json)
    }

    /// Schlussgong laut gespeicherter Vorlage (`endGong` fehlt = ja); passt ein `endGong` im Ablauf nicht dazu, Fehler.
    private func endsWithGong(_ preset: AtemView.Preset, file: StaticString = #filePath, line: UInt = #line) throws -> Bool {
        let stored = try json(preset)["endGong"]
        let value: Bool
        if let stored {
            value = try XCTUnwrap(stored as? Bool, "endGong ist kein Wahrheitswert: \(stored)", file: file, line: line)
        } else {
            value = true
        }
        if let inFlow = try json(FlowSpec(preset))["endGong"] as? Bool {
            XCTAssertEqual(inFlow, value, "Ablauf und Vorlage widersprechen sich beim Schlussgong", file: file, line: line)
        }
        return value
    }

    private let bell = "bell 0"
    private func rest(_ s: Int) -> String { "rest \(s)" }

    // MARK: - AC-2: Zazen 25

    /// Verhalten: Zazen 25 laeuft als Glocke, fuenf Stille-Stuecke zu 5 min mit Glocken dazwischen (keine bei 25:00),
    /// dann Glocke und 2 min Ausklang, am Ende der Schlussgong; Gesamtdauer 27:00.
    func testZazenAblaufGlockenUndSchlussgong() throws {
        let p = try preset("breath-zazen-25.json")
        XCTAssertEqual(p.name, "Zazen 25")
        let spec = FlowSpec(p)
        XCTAssertEqual(flat(spec), [
            bell, rest(300), bell, rest(300), bell, rest(300), bell, rest(300), bell, rest(300),
            bell, rest(120),
        ], "Ablauf Zazen 25: Glocke bei 0, 5, 10, 15, 20 min, keine bei 25 min; Ausklang mit Glocke am Anfang")
        XCTAssertEqual(spec.totalSeconds, 1620, "Gesamtdauer 27:00")
        XCTAssertEqual(p.totalSeconds, 1620, "Gesamtdauer der Vorlage zaehlt Stille")
        XCTAssertTrue(try endsWithGong(p), "Zazen 25 endet mit Schlussgong")
    }

    // MARK: - AC-2: Glocke am Abschnittsende entfaellt

    /// Verhalten: Eine Intervallglocke genau am Abschnittsende entfaellt, auch wenn der naechste Abschnitt keine eigene
    /// Glocke hat; bei 70 s mit Glocke jede Minute klingt sie nur bei 0 und 60 s.
    func testGlockeAmAbschnittsendeEntfaellt() throws {
        let item: Json = ["kind": "breath", "itemId": "claude.unit-glocke-ende-211", "revision": 1, "name": "Glocke am Ende",
                          "symbol": "🔔",
                          "sections": [
                            ["type": "silence", "title": "Sitzen", "seconds": 600, "bell": ["everyMinutes": 5]],
                            ["type": "silence", "title": "Nachklang", "seconds": 60],
                          ]]
        let p = try preset(from: envelope(item))
        XCTAssertEqual(flat(FlowSpec(p)), [rest(300), bell, rest(300), rest(60)],
                       "Glocke bei 5 min ja, bei 10 min (Abschnittsende) nein, ohne atStart keine Glocke am Anfang")
        XCTAssertEqual(FlowSpec(p).totalSeconds, 660)

        let kurz = try preset("breath-stille-kurz.json")
        XCTAssertEqual(flat(FlowSpec(kurz)), [bell, rest(60), bell, rest(10), rest(10)],
                       "Kurze Stille: Glocke bei 0 und 60 s, nicht bei 70 s; Ausklang 10 s ohne Glocke")
        XCTAssertEqual(FlowSpec(kurz).totalSeconds, 80)
    }

    // MARK: - AC-2: Einschlafen ohne Schlussgong

    /// Verhalten: "Einschlafen" ist eine Glocke und 15 min Stille und endet still, ohne Schlussgong.
    func testEinschlafenOhneSchlussgong() throws {
        let p = try preset("breath-einschlafen-still.json")
        let spec = FlowSpec(p)
        XCTAssertEqual(flat(spec), [bell, rest(900)], "Einschlafen: Glocke am Anfang, 15 min Stille")
        XCTAssertEqual(spec.totalSeconds, 900)
        XCTAssertFalse(try endsWithGong(p), "Einschlafen endet ohne Schlussgong")

        let zazen = try preset("breath-zazen-25.json")
        XCTAssertTrue(try endsWithGong(zazen), "Gegenprobe: Zazen 25 endet mit Schlussgong")
    }

    // MARK: - AC-2: Mischung Atem und Stille

    /// Verhalten: "20 Minuten sitzen mit Ausklang": erst 10 Runden Atem 4-0-6, dann Glocke und Stille mit Glocke nach
    /// 10 min, dann Glocke und 2 min Ausklang; Schlussgong; Gesamtdauer 23:40.
    func testMischungAtemUndStilleReihenfolge() throws {
        let p = try preset("breath-sitzen-ausklang.json")
        let spec = FlowSpec(p)
        let atem = Array(repeating: ["inhale 4", "exhale 6"], count: 10).flatMap { $0 }
        XCTAssertEqual(flat(spec), atem + [bell, rest(600), bell, rest(600), bell, rest(120)],
                       "Reihenfolge: Atem (Ankommen), Stille (Sitzen), Stille (Ausklang)")
        XCTAssertEqual(spec.totalSeconds, 1420)
        XCTAssertEqual(p.totalSeconds, 1420)
        XCTAssertTrue(try endsWithGong(p), "Schlussgong")
        XCTAssertEqual(p.sections?.count, 3, "drei Abschnitte gespeichert")
    }

    // MARK: - AC-7: alte Vorlage

    /// Verhalten: Eine gespeicherte Vorlage im alten Format (ohne neue Felder) wird unveraendert gelesen: gleicher Ablauf
    /// wie vorher, mit Schlussgong. Sie bleibt das auch, wenn sie in derselben gespeicherten Liste neben einer gelieferten
    /// Meditation mit Stille liegt (Liste kodiert und wieder gelesen wie in UserDefaults `atemPresets`).
    func testAlteVorlageOhneNeueFelderUnveraendert() throws {
        let oldJSON = #"""
        {"id":"11111111-2222-3333-4444-555555555555","name":"Alt mit Abschnitten","emoji":"🌬️","inhale":4,"holdIn":0,
         "exhale":6,"holdOut":0,"repetitions":2,
         "sections":[{"inhale":4,"holdIn":0,"exhale":6,"holdOut":0,"rounds":2},{"inhale":4,"holdIn":7,"exhale":8,"holdOut":0,"rounds":1}]}
        """#
        let old = try JSONDecoder().decode(AtemView.Preset.self, from: Data(oldJSON.utf8))
        let oldFlow = ["inhale 4", "exhale 6", "inhale 4", "exhale 6", "inhale 4", "holdIn 7", "exhale 8"]
        XCTAssertEqual(flat(FlowSpec(old)), oldFlow, "alter Ablauf unveraendert")
        XCTAssertEqual(FlowSpec(old).totalSeconds, 39)
        XCTAssertTrue(try endsWithGong(old), "alte Vorlage behaelt den Schlussgong")
        XCTAssertNil(try json(old)["endGong"], "alte Vorlage bekommt beim Speichern kein endGong hinzu")

        let zazen = try preset("breath-zazen-25.json")
        let stored = try JSONEncoder().encode([old, zazen])
        let back = try JSONDecoder().decode([AtemView.Preset].self, from: stored)
        XCTAssertEqual(back.count, 2)
        XCTAssertEqual(back[0], old, "alte Vorlage nach Speichern und Lesen gleich")
        XCTAssertEqual(flat(FlowSpec(back[0])), oldFlow)
        XCTAssertEqual(FlowSpec(back[1]).totalSeconds, 1620, "Meditation mit Stille uebersteht Speichern und Lesen")
        XCTAssertEqual(flat(FlowSpec(back[1])), flat(FlowSpec(zazen)))
    }
}
