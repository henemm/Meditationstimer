//
//  ClaudeMeditationSilenceTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #211 (S4 Meditation: benannte Meditation mit Stille und Glocken, Liste "Meditationen").
//  Spec: DOCS/specs/features/feature-211-meditation-stille-glocken.md, Test Plan Punkt 7 (AC-1, AC-10).
//
//  Geprueft wird nur ueber bestehende Schnittstellen (ClaudeDelivery.read, apply, AtemView.Preset, FlowSpec(preset)) und
//  ueber die gespeicherte Form der Vorlage (JSON wie in UserDefaults `atemPresets`, Feldnamen laut Spec: `title`,
//  `endGong`). So uebersetzt die Datei gegen den heutigen Code; rot ist sie, weil der Leser heute jede Lieferung mit
//  Stille-Abschnitt verwirft. Die Ablehnungsfaelle (text, bell.soft, leere Folge, nur Halten) stehen jeweils neben einer
//  gueltigen Gegenprobe, damit sie nicht schon deshalb gruen sind, weil heute alles mit Stille abgelehnt wird.
//  #212 (S5): testLeserLehntTextUndSoftAb bewusst umgestellt zu testLeserLiestTextUndSoft (text und bell.soft gueltig).
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class ClaudeMeditationSilenceTests: XCTestCase {

    private typealias Json = [String: Any]
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private static let examples = ["breath-zazen-25.json", "breath-gehmeditation.json", "breath-sitzen-ausklang.json",
                                   "breath-einschlafen-still.json", "breath-stille-kurz.json"]

    // MARK: - Hilfen

    private func fixture(_ name: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(name)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json, "\(name) fehlt oder ist kein JSON")
        return try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
    }

    private func read(_ delivery: Json) throws -> ClaudeDelivery {
        try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: delivery))
    }

    private func envelope(_ item: Json) -> Json {
        ["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
         "createdAt": "2026-12-06T10:15:00Z", "why": "Probe fuer #211.", "items": [item]]
    }

    private func item(_ sections: [Json], extra: Json = [:]) -> Json {
        var i: Json = ["kind": "breath", "itemId": "claude.unit-stille-211", "revision": 1, "name": "Stille-Probe",
                       "symbol": "🧘", "sections": sections]
        for (k, v) in extra { i[k] = v }
        return i
    }

    private func silence(_ seconds: Int, title: String? = nil, bell: Json? = nil) -> Json {
        var s: Json = ["type": "silence", "seconds": seconds]
        if let title { s["title"] = title }
        if let bell { s["bell"] = bell }
        return s
    }

    private func applied(_ delivery: ClaudeDelivery, file: StaticString = #filePath, line: UInt = #line) throws -> AtemView.Preset {
        let start = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (next, result) = apply(delivery, to: start, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied, "Lieferung nicht uebernommen", file: file, line: line)
        return try XCTUnwrap(next.presets.last, "keine Vorlage entstanden", file: file, line: line)
    }

    /// Gespeicherte Form der Vorlage (wie in UserDefaults).
    private func stored(_ preset: AtemView.Preset) throws -> Json {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: try JSONEncoder().encode(preset)) as? Json)
    }

    private func storedTitles(_ preset: AtemView.Preset) throws -> [String?] {
        let sections = try XCTUnwrap(try stored(preset)["sections"] as? [Json], "Vorlage speichert keine sections")
        return sections.map { $0["title"] as? String }
    }

    // MARK: - Leser nimmt alle Beispiele an

    /// Verhalten: Alle fuenf gueltigen Beispiele (Zazen 25, Gehmeditation, Sitzen mit Ausklang, Einschlafen, Kurze Stille)
    /// werden ohne Fehler gelesen und als Vorlage uebernommen.
    func testLiestAlleFuenfBeispiele() throws {
        for name in Self.examples {
            let delivery: ClaudeDelivery
            do {
                delivery = try read(try fixture(name))
            } catch {
                XCTFail("\(name) wird nicht gelesen: \(error)")
                continue
            }
            let preset = try applied(delivery)
            XCTAssertFalse(preset.name.isEmpty, "\(name): Vorlage ohne Namen")
            XCTAssertGreaterThan(FlowSpec(preset).totalSeconds, 0, "\(name): Ablauf ohne Dauer")
        }
    }

    // MARK: - Stille immer als sections

    /// Verhalten: Ein einzelner Stille-Abschnitt (Einschlafen) wird als Folge mit einem Abschnitt gespeichert, nie flach;
    /// die flachen Atemfelder tragen keine Atemzeit, der Ablauf hat keinen Atem-Schritt.
    func testStilleAlsSectionsAuchBeiEinemAbschnitt() throws {
        let preset = try applied(try read(try fixture("breath-einschlafen-still.json")))
        XCTAssertEqual(preset.sections?.count, 1, "ein Stille-Abschnitt wird als sections gespeichert")
        let cues = FlowSpec(preset).sections.flatMap(\.steps).map(\.cue)
        XCTAssertFalse(cues.contains { [.inhale, .holdIn, .exhale, .holdOut].contains($0) }, "Stille hat keinen Atem-Schritt: \(cues)")
        XCTAssertTrue(cues.contains(.rest), "Stille fehlt im Ablauf")
        XCTAssertEqual(FlowSpec(preset).totalSeconds, 900)
    }

    // MARK: - Titel

    /// Verhalten: Die Titel der Abschnitte werden uebernommen und gespeichert (Zazen 25: "Sitzen", "Ausklang");
    /// ein Abschnitt ohne Titel bleibt ohne Titel (Einschlafen).
    func testTitelUebernommen() throws {
        let zazen = try applied(try read(try fixture("breath-zazen-25.json")))
        XCTAssertEqual(try storedTitles(zazen), ["Sitzen", "Ausklang"])

        let mix = try applied(try read(try fixture("breath-sitzen-ausklang.json")))
        XCTAssertEqual(try storedTitles(mix), ["Ankommen", "Sitzen", "Ausklang"], "auch der Atem-Abschnitt traegt seinen Titel")

        let sleep = try applied(try read(try fixture("breath-einschlafen-still.json")))
        XCTAssertEqual(try storedTitles(sleep), [nil], "Einschlafen hat keinen Titel")
    }

    // MARK: - Schlussgong

    /// Verhalten: Fehlt `endGong`, gibt es einen Schlussgong; `endGong: false` wird gespeichert (ohne Schlussgong).
    func testEndGongFehltGleichSchlussgong() throws {
        let without = try applied(try read(envelope(item([silence(120, title: "Sitzen", bell: ["atStart": true])]))))
        let value = try stored(without)["endGong"]
        XCTAssertTrue(value == nil || (value as? Bool) == true, "fehlendes endGong = Schlussgong, gespeichert: \(String(describing: value))")
        XCTAssertEqual(FlowSpec(without).totalSeconds, 120)

        let off = try applied(try read(envelope(item([silence(120)], extra: ["endGong": false]))))
        XCTAssertEqual(try stored(off)["endGong"] as? Bool, false, "endGong false muss gespeichert werden")
    }

    // MARK: - text und bell.soft (S5 #212, bewusst umgestellt)

    /// Verhalten (umgestellt durch #212, Spec "Bewusst umgestellte Tests"): Ein Stille-Abschnitt mit `text` und mit
    /// `bell.soft` wird gelesen; abgelehnt werden `text` ueber 300 Zeichen, leerer `text` und 31 Abschnitte.
    func testLeserLiestTextUndSoft() throws {
        let ok = silence(300, title: "Sitzen", bell: ["atStart": true, "everyMinutes": 1])
        XCTAssertNoThrow(try read(envelope(item([ok]))), "Gegenprobe: Stille mit Glocke und Titel muss gelesen werden")

        var withText = ok
        withText["text"] = "Spuere den Atem."
        XCTAssertNoThrow(try read(envelope(item([withText]))), "text im Stille-Abschnitt muss gelesen werden (S5)")

        var withSoft = ok
        withSoft["bell"] = ["atStart": true, "soft": true]
        XCTAssertNoThrow(try read(envelope(item([withSoft]))), "bell.soft muss gelesen werden (S5)")

        var tooLong = ok
        tooLong["text"] = String(repeating: "a", count: 301)
        XCTAssertThrowsError(try read(envelope(item([tooLong]))), "text ueber 300 Zeichen muss abgelehnt werden")

        var empty = ok
        empty["text"] = ""
        XCTAssertThrowsError(try read(envelope(item([empty]))), "leerer text muss abgelehnt werden")

        XCTAssertThrowsError(try read(envelope(item(Array(repeating: silence(60), count: 31)))),
                             "31 Abschnitte muessen abgelehnt werden")
    }

    // MARK: - Ablehnung: leere Folge, nur Halten

    /// Verhalten: Stille plus "Halten bis Tippen" wird angenommen (mindestens ein Abschnitt mit Atem oder Stille);
    /// eine leere Folge und eine Folge nur aus "Halten bis Tippen" werden abgelehnt.
    func testLeserLehntLeereFolgeUndNurHaltenAb() throws {
        let hold: Json = ["untilTap": true]
        XCTAssertNoThrow(try read(envelope(item([silence(60), hold]))),
                         "Gegenprobe: Stille und Halten bis Tippen ist eine gueltige Folge")
        XCTAssertThrowsError(try read(envelope(item([]))), "leere Folge muss abgelehnt werden")
        XCTAssertThrowsError(try read(envelope(item([hold]))), "Folge nur aus Halten bis Tippen muss abgelehnt werden")
    }

    // MARK: - #229 S0-9: Stille bis Tippen gibt es nicht

    /// Verhalten (#229 S0-9, AC-12): "Stille bis Tippen" (untilTap im Stille-Abschnitt) wird auch vom Leser der App
    /// abgelehnt. Die Datei `Contracts/deliveries/invalid/breath-untiltap-in-silence.json` (Beleg am Dienst) wird
    /// gelesen; fehlt sie, ist der Test rot.
    func testReaderRejectsStilleBisTippen() throws {
        let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/invalid/breath-untiltap-in-silence.json").standardized
        let data = try XCTUnwrap(try? Data(contentsOf: url), "Datei invalid/breath-untiltap-in-silence.json fehlt")
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json, "kein JSON-Objekt")
        let delivery = try XCTUnwrap(root["delivery"] as? Json, "delivery fehlt")
        XCTAssertThrowsError(try read(delivery), "Stille bis Tippen muss vom Leser abgelehnt werden")
    }
}
