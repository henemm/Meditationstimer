//
//  ClaudeMeditationSatzTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #212 (S5 Meditation: Satz je Abschnitt und leise Glocke).
//  Spec: DOCS/specs/features/feature-212-meditation-satz.md, Test Plan Punkt 5 (AC-6, AC-8 App-Leser, Uebernahme).
//
//  Geprueft ueber bestehende Schnittstellen (ClaudeDelivery.read, apply, AtemView.Preset, FlowSpec(preset)) und ueber
//  die gespeicherte Form der Vorlage (JSON wie in UserDefaults `atemPresets`, Feldnamen laut Spec: `text`, `bellSoft`).
//  So uebersetzt die Datei gegen den heutigen Code; rot ist sie, weil der Leser `text` und `bell.soft` heute verwirft
//  und hoechstens 5 Abschnitte annimmt. Jede Ablehnung steht neben einer gueltigen Gegenprobe.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class ClaudeMeditationSatzTests: XCTestCase {

    private typealias Json = [String: Any]
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Die vier gueltigen Beispiele aus S5 mit ihrer Abschnittszahl.
    private static let examples: [(file: String, sections: Int)] = [
        ("breath-koerperreise-am-abend.json", 8), ("breath-metta.json", 4),
        ("breath-muskelentspannung.json", 12), ("breath-leitsatz-tag.json", 3),
    ]

    // MARK: - Hilfen

    private func fixture(_ name: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(name)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json, "\(name) fehlt oder ist kein JSON")
        return try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
    }

    private func fileItem(_ name: String) throws -> Json {
        try XCTUnwrap((try fixture(name)["items"] as? [Json])?.first, "\(name): items leer")
    }

    private func fileSections(_ name: String) throws -> [Json] {
        try XCTUnwrap(try fileItem(name)["sections"] as? [Json], "\(name): sections fehlen")
    }

    /// Dauer laut Datei: Stille = seconds, Atem = (ein + halten + aus + halten) x Runden.
    private func fileSeconds(_ name: String) throws -> Int {
        try fileSections(name).reduce(0) { sum, s in
            if let seconds = s["seconds"] as? Int { return sum + seconds }
            let keys = ["inhaleSeconds", "holdInSeconds", "exhaleSeconds", "holdOutSeconds"]
            return sum + keys.reduce(0) { $0 + ((s[$1] as? Int) ?? 0) } * ((s["rounds"] as? Int) ?? 1)
        }
    }

    private func read(_ delivery: Json) throws -> ClaudeDelivery {
        try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: delivery))
    }

    private func envelope(_ item: Json) -> Json {
        ["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
         "createdAt": "2026-12-06T16:15:00Z", "why": "Probe fuer #212.", "items": [item]]
    }

    private func item(_ sections: [Json]) -> Json {
        ["kind": "breath", "itemId": "claude.unit-satz-212", "revision": 1, "name": "Satz-Probe", "symbol": "🧘", "sections": sections]
    }

    private func silence(_ seconds: Int, text: String? = nil, bell: Json? = nil) -> Json {
        var s: Json = ["type": "silence", "seconds": seconds]
        if let text { s["text"] = text }
        if let bell { s["bell"] = bell }
        return s
    }

    private func applied(_ delivery: ClaudeDelivery, file: StaticString = #filePath, line: UInt = #line) throws -> AtemView.Preset {
        let start = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (next, result) = apply(delivery, to: start, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied, "Lieferung nicht uebernommen", file: file, line: line)
        return try XCTUnwrap(next.presets.last, "keine Vorlage entstanden", file: file, line: line)
    }

    /// Gespeicherte Abschnitte der Vorlage (wie in UserDefaults).
    private func storedSections(_ preset: AtemView.Preset) throws -> [Json] {
        let stored = try XCTUnwrap(try JSONSerialization.jsonObject(with: try JSONEncoder().encode(preset)) as? Json)
        return try XCTUnwrap(stored["sections"] as? [Json], "Vorlage speichert keine sections")
    }

    // MARK: - AC-6: vier Beispiele

    /// Verhalten (AC-6): Koerperreise (8), Metta (4), Muskelentspannung (12) und Leitsatz (3) werden gelesen und
    /// uebernommen; Zahl der Abschnitte und Dauer entsprechen der Datei.
    func testLiestAlleVierBeispiele() throws {
        for example in Self.examples {
            let delivery: ClaudeDelivery
            do {
                delivery = try read(try fixture(example.file))
            } catch {
                XCTFail("\(example.file) wird nicht gelesen: \(error)")
                continue
            }
            let preset = try applied(delivery)
            XCTAssertEqual(preset.name, try fileItem(example.file)["name"] as? String, "\(example.file): Name")
            XCTAssertEqual(preset.sections?.count, example.sections, "\(example.file): Zahl der Abschnitte")
            XCTAssertEqual(FlowSpec(preset).totalSeconds, try fileSeconds(example.file), "\(example.file): Dauer")
        }
    }

    // MARK: - AC-6: text in Stille und Atem

    /// Verhalten (AC-6): Im Leitsatz tragen alle drei Abschnitte ihren Satz, auch der Atem-Abschnitt (Abschnitt 2).
    func testTextImStilleUndAtemAbschnittUebernommen() throws {
        let file = "breath-leitsatz-tag.json"
        let preset = try applied(try read(try fixture(file)))
        let stored = try storedSections(preset)
        XCTAssertEqual(stored.map { $0["text"] as? String }, try fileSections(file).map { $0["text"] as? String },
                       "Saetze aller Abschnitte in Reihenfolge der Datei")
        XCTAssertNil(stored[1]["silenceSeconds"], "Abschnitt 2 ist ein Atem-Abschnitt")
        XCTAssertNotNil(stored[1]["text"] as? String, "Atem-Abschnitt traegt seinen Satz")
    }

    /// Verhalten: Ein einzelner Atem-Abschnitt mit Satz wird als Folge mit einem Abschnitt gespeichert (nicht flach),
    /// damit der Satz erhalten bleibt.
    func testAtemAbschnittMitTextBleibtAlsSections() throws {
        let breath: Json = ["title": "Atmen", "text": "Atme ruhig.", "inhaleSeconds": 4, "exhaleSeconds": 6, "rounds": 3]
        let preset = try applied(try read(envelope(item([breath]))))
        XCTAssertEqual(preset.sections?.count, 1, "Abschnitt mit text immer als sections")
        XCTAssertEqual(try storedSections(preset).first?["text"] as? String, "Atme ruhig.")
    }

    // MARK: - bell.soft

    /// Verhalten: `bell.soft: true` wird als `bellSoft` uebernommen; ohne `soft` bleibt die Glocke normal
    /// (Leitsatz, Abschnitt 3).
    func testBellSoftUebernommen() throws {
        let body = try storedSections(try applied(try read(try fixture("breath-koerperreise-am-abend.json"))))
        XCTAssertEqual(body.count, 8)
        XCTAssertTrue(body.allSatisfy { $0["bellSoft"] as? Bool == true }, "alle Abschnitte mit leiser Glocke: \(body)")

        let leitsatz = try storedSections(try applied(try read(try fixture("breath-leitsatz-tag.json"))))
        XCTAssertEqual(leitsatz[0]["bellSoft"] as? Bool, true, "Leitsatz Abschnitt 1: leise Glocke")
        XCTAssertNotEqual(leitsatz[2]["bellSoft"] as? Bool, true, "Leitsatz Abschnitt 3: normale Glocke")
        XCTAssertEqual(leitsatz[2]["bellAtStart"] as? Bool, true, "Leitsatz Abschnitt 3: Glocke am Anfang bleibt")
    }

    // MARK: - AC-8: Grenzen im App-Leser

    /// Verhalten: 30 Abschnitte werden gelesen (innerhalb 3600 s), 31 abgelehnt.
    func testDreissigAbschnitteGelesenEinunddreissigAbgelehnt() throws {
        let thirty = Array(repeating: silence(60, text: "Ruhig."), count: 30)
        let preset = try applied(try read(envelope(item(thirty))))
        XCTAssertEqual(preset.sections?.count, 30)
        XCTAssertEqual(FlowSpec(preset).totalSeconds, 1800)

        let thirtyOne = Array(repeating: silence(60, text: "Ruhig."), count: 31)
        XCTAssertThrowsError(try read(envelope(item(thirtyOne))), "31 Abschnitte muessen abgelehnt werden")
    }

    /// Verhalten: `text` mit 1 und 300 Zeichen wird gelesen; 301 Zeichen und leerer Text werden abgelehnt.
    func testTextGrenzenEinsBisDreihundert() throws {
        XCTAssertNoThrow(try read(envelope(item([silence(60, text: "A")]))), "text mit 1 Zeichen ist gueltig")
        let three = String(repeating: "a", count: 300)
        let preset = try applied(try read(envelope(item([silence(60, text: three)]))))
        XCTAssertEqual(try storedSections(preset).first?["text"] as? String, three, "300 Zeichen unveraendert uebernommen")

        XCTAssertThrowsError(try read(envelope(item([silence(60, text: String(repeating: "a", count: 301))]))),
                             "text mit 301 Zeichen muss abgelehnt werden")
        XCTAssertThrowsError(try read(envelope(item([silence(60, text: "")]))), "leerer text muss abgelehnt werden")
    }

    /// Verhalten: `text` im Abschnitt "Halten bis Tippen" wird abgelehnt; ohne `text` ist derselbe Abschnitt gueltig.
    func testTextImHaltenAbschnittAbgelehnt() throws {
        XCTAssertNoThrow(try read(envelope(item([silence(60, text: "Ruhig."), ["untilTap": true]]))),
                         "Gegenprobe: Stille mit Satz und Halten bis Tippen ist gueltig")
        XCTAssertThrowsError(try read(envelope(item([silence(60, text: "Ruhig."), ["untilTap": true, "text": "Halte."]]))),
                             "text im Halten-Abschnitt muss abgelehnt werden")
    }

    /// Verhalten: `bell.soft` muss ein Wahrheitswert sein; im Atem-Abschnitt bleibt `bell` (auch mit `soft`) verboten;
    /// ein anderes unbekanntes Feld im Abschnitt (`voice`) bleibt abgelehnt.
    func testSoftTypUndUnbekannteFelderAbgelehnt() throws {
        XCTAssertNoThrow(try read(envelope(item([silence(60, bell: ["atStart": true, "soft": false])]))),
                         "Gegenprobe: soft false ist gueltig")
        XCTAssertThrowsError(try read(envelope(item([silence(60, bell: ["atStart": true, "soft": "ja"])]))),
                             "soft ohne Wahrheitswert muss abgelehnt werden")
        let breathWithBell: Json = ["inhaleSeconds": 4, "exhaleSeconds": 6, "rounds": 2, "bell": ["atStart": true, "soft": true]]
        XCTAssertThrowsError(try read(envelope(item([breathWithBell]))), "bell im Atem-Abschnitt bleibt verboten")
        var voice = silence(60, text: "Ruhig.")
        voice["voice"] = "leise"
        XCTAssertThrowsError(try read(envelope(item([voice]))), "unbekanntes Feld voice bleibt abgelehnt")
    }
}
