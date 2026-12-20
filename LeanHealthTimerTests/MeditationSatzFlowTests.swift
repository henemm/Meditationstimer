//
//  MeditationSatzFlowTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #212 (S5 Meditation: Satz je Abschnitt und leise Glocke).
//  Spec: DOCS/specs/features/feature-212-meditation-satz.md, Test Plan Punkt 4 (AC-3, AC-4, AC-5).
//
//  Ablauf und gespeicherte Form werden ueber JSON geprueft (Feldnamen laut Spec): Vorlage wie in UserDefaults
//  `atemPresets` mit `sections[i].text` und `sections[i].bellSoft`; Ablauf (`FlowSpec`) mit Merkmal `soft: true` am
//  Glocken-Schritt (`cue: bell`), fehlt bei normaler Glocke. Die leise Glocke rechnet die reine Funktion
//  `AtemView.GongPlayer.volume(named:soft:arguments:)` (0,5 x seit #340, vorher 0,35 x `AudioTestMode.volumeFactor(arguments:)`, normale Glocke = Faktor).
//  Heute rot: der Leser verwirft Lieferungen mit `text`/`bell.soft`; `volume(soft:arguments:)` gibt es noch nicht.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class MeditationSatzFlowTests: XCTestCase {

    private typealias Json = [String: Any]
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: - Hilfen

    private func fixture(_ name: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(name)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json, "\(name) fehlt oder ist kein JSON")
        return try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
    }

    private func fileSections(_ name: String) throws -> [Json] {
        let items = try XCTUnwrap(try fixture(name)["items"] as? [Json])
        return try XCTUnwrap(items.first?["sections"] as? [Json], "\(name): sections fehlen")
    }

    private func preset(_ name: String, file: StaticString = #filePath, line: UInt = #line) throws -> AtemView.Preset {
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: try fixture(name)))
        let start = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (next, result) = apply(delivery, to: start, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied, "\(name) nicht uebernommen", file: file, line: line)
        return try XCTUnwrap(next.presets.last, "\(name): keine Vorlage entstanden", file: file, line: line)
    }

    private func json<T: Encodable>(_ value: T) throws -> Json {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: try JSONEncoder().encode(value)) as? Json)
    }

    /// Alle Schritte des Ablaufs in gespeicherter Form (je Abschnitt die Schritte).
    private func flowSteps(_ preset: AtemView.Preset) throws -> [[Json]] {
        let sections = try XCTUnwrap(try json(FlowSpec(preset))["sections"] as? [Json])
        return try sections.map { try XCTUnwrap($0["steps"] as? [Json]) }
    }

    // MARK: - AC-3: Ablauf Koerperreise

    /// Verhalten (AC-3): "Körperreise am Abend" laeuft als 8 Stille-Stuecke zu je 90 s (720 s), vor jedem genau eine leise
    /// Glocke; die Saetze stehen in der Reihenfolge der Datei in der gespeicherten Vorlage.
    func testKoerperreiseAchtStueckeUndAchtLeiseGlocken() throws {
        let p = try preset("breath-koerperreise-am-abend.json")
        let spec = FlowSpec(p)
        XCTAssertEqual(spec.sections.count, 8, "8 Abschnitte")
        XCTAssertEqual(spec.totalSeconds, 720, "8 x 90 s")
        for (i, section) in spec.sections.enumerated() {
            XCTAssertEqual(section.steps.map(\.cue), [.bell, .rest], "Abschnitt \(i + 1): Glocke, dann Stille")
            XCTAssertEqual(section.steps.map(\.seconds), [0, 90], "Abschnitt \(i + 1): 90 s Stille")
        }

        let bells = try flowSteps(p).flatMap { $0 }.filter { $0["cue"] as? String == "bell" }
        XCTAssertEqual(bells.count, 8, "8 Glocken")
        XCTAssertTrue(bells.allSatisfy { $0["soft"] as? Bool == true }, "alle 8 Glocken leise (soft): \(bells)")

        let stored = try XCTUnwrap(try json(p)["sections"] as? [Json], "Vorlage speichert keine sections")
        let expected = try fileSections("breath-koerperreise-am-abend.json").map { $0["text"] as? String }
        XCTAssertEqual(stored.map { $0["text"] as? String }, expected, "Saetze in der Reihenfolge der Datei")
        XCTAssertTrue(stored.allSatisfy { $0["bellSoft"] as? Bool == true }, "bellSoft an allen 8 Abschnitten gespeichert")
    }

    /// Verhalten (AC-3): `endGong: false` der Koerperreise wird gespeichert; nach dem letzten Stille-Stueck folgt keine Glocke.
    func testKeinSchlussgongBeiEndGongFalse() throws {
        let p = try preset("breath-koerperreise-am-abend.json")
        XCTAssertEqual(try json(p)["endGong"] as? Bool, false, "endGong false muss gespeichert werden")
        let last = try XCTUnwrap(FlowSpec(p).sections.last?.steps.last)
        XCTAssertEqual(last.cue, .rest, "Ablauf endet mit Stille, nicht mit einer Glocke")
    }

    // MARK: - AC-5: leise Glocke

    /// Verhalten (AC-5): Die leise Glocke ist leiser als die normale und nicht stumm (0,5 x Faktor, #340);
    /// im Testmodus (`enable-testing`) bleiben beide stumm.
    func testLeiseGlockeHatKleinerenLautstaerkefaktor() {
        let normal = AtemView.GongPlayer.volume(soft: false, arguments: [])
        let soft = AtemView.GongPlayer.volume(soft: true, arguments: [])
        XCTAssertEqual(normal, AudioTestMode.volumeFactor(arguments: []), "normale Glocke = bisheriger Faktor")
        XCTAssertGreaterThan(soft, 0, "leise Glocke ist nicht stumm")
        XCTAssertLessThan(soft, normal, "leise Glocke ist leiser als die normale")
        XCTAssertEqual(soft, 0.5 * normal, accuracy: 0.001, "Sollwert #340: 0,5 x Faktor")

        XCTAssertEqual(AtemView.GongPlayer.volume(soft: false, arguments: ["App", "enable-testing"]), 0)
        XCTAssertEqual(AtemView.GongPlayer.volume(soft: true, arguments: ["App", "enable-testing"]), 0)
    }

    // MARK: - AC-4: Altbestand

    /// Verhalten (AC-4): Eine gespeicherte Vorlage ohne `text`/`bellSoft` (Zazen 25, S4) wird unveraendert gelesen;
    /// ihr Ablauf hat keine leise Glocke und die gespeicherte Form keine neuen Felder.
    func testAlteVorlageOhneTextUnveraendert() throws {
        let p = try preset("breath-zazen-25.json")
        let data = try JSONEncoder().encode(p)
        let again = try JSONDecoder().decode(AtemView.Preset.self, from: data)
        XCTAssertEqual(FlowSpec(again), FlowSpec(p), "Ablauf nach Speichern und Lesen unveraendert")

        let stored = try XCTUnwrap(try json(p)["sections"] as? [Json])
        XCTAssertTrue(stored.allSatisfy { $0["text"] == nil && $0["bellSoft"] == nil }, "keine neuen Felder im Altbestand: \(stored)")
        let bells = try flowSteps(p).flatMap { $0 }.filter { $0["cue"] as? String == "bell" }
        XCTAssertFalse(bells.isEmpty, "Zazen 25 hat Glocken")
        XCTAssertTrue(bells.allSatisfy { $0["soft"] == nil }, "normale Glocken tragen kein Merkmal soft")
        XCTAssertEqual(FlowSpec(p).totalSeconds, 27 * 60)
    }
}
