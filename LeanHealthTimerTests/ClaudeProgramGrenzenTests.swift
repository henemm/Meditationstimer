//
//  ClaudeProgramGrenzenTests.swift
//  LeanHealthTimerTests
//
//  #222 (F001 aus #193): Der App-Leser lehnt Programme ab, die eine feste Grenze aus
//  DOCS/vertrag/lieferformat.md verletzen. Je Grenze eine ungültige Lieferung aus Contracts/deliveries/invalid/
//  (dieselbe Datei lehnt auch der Dienst ab); gültige Grenzfälle aus valid/ bleiben angenommen.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class ClaudeProgramGrenzenTests: XCTestCase {

    private typealias Json = [String: Any]

    private func fixtureData(_ folder: String, _ name: String, file: StaticString = #filePath) throws -> Data {
        let dir = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/\(folder)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent(name))) as? Json)
        return try JSONSerialization.data(withJSONObject: try XCTUnwrap(root["delivery"] as? Json))
    }

    private func assertAbgelehnt(_ name: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let data = try fixtureData("invalid", name)
        XCTAssertThrowsError(try ClaudeDelivery.read(data), "\(name) muss abgelehnt werden", file: file, line: line)
    }

    /// Eine Lieferung mit einem Programm aus `parts` (Name, Runden, Schritte), sonst wie die gültigen Beispiele.
    private func program(parts: [[String: Any]]) throws -> Data {
        let item: Json = ["kind": "program", "itemId": "claude.grenze", "revision": 1,
                          "name": "Grenze", "symbol": "figure.run", "parts": parts]
        let delivery: Json = ["format": "hhhaven.delivery/2", "deliveryId": "6f1c2a9e-3b7d-4c11-9a0e-5d2f8b4e7a10",
                              "source": "claude", "createdAt": "2026-11-13T10:15:00Z", "why": "Test", "items": [item]]
        return try JSONSerialization.data(withJSONObject: delivery)
    }

    private func steps(_ n: Int, work: Int = 10, rest: Int = 0) -> [[String: Any]] {
        (0..<n).map { _ in ["exerciseId": "builtin.plank", "workSeconds": work, "restSeconds": rest] }
    }

    func testLeereSchrittlisteAbgelehnt() throws { try assertAbgelehnt("program-steps-empty.json") }
    func testEinundvierzigSchritteAbgelehnt() throws { try assertAbgelehnt("program-steps-41.json") }
    func testGesamtzeitUeberVierzehntausendAbgelehnt() throws { try assertAbgelehnt("program-total-too-long.json") }
    func testHinweisZuLangAbgelehnt() throws { try assertAbgelehnt("step-hint-too-long.json") }
    func testArbeitszeit601Abgelehnt() throws { try assertAbgelehnt("step-work-601.json") }
    func testArbeitszeitNullAbgelehnt() throws { try assertAbgelehnt("step-work-zero.json") }
    func testPause601Abgelehnt() throws { try assertAbgelehnt("step-rest-601.json") }
    func testPauseNegativAbgelehnt() throws { try assertAbgelehnt("step-rest-negative.json") }

    /// 3 Teile × 3 Runden × 14 Schritte = 126 > 120 ausgerollt, jede Einzelgrenze eingehalten.
    func testAusgerolltUeber120Abgelehnt() throws {
        let parts = (1...3).map { ["name": "T\($0)", "rounds": 3, "steps": steps(14)] as [String: Any] }
        XCTAssertThrowsError(try ClaudeDelivery.read(try program(parts: parts)))
    }

    /// Bestandsschutz: genau 120 ausgerollt (3 × 2 × 20) und Grenzwerte 600/600/80 bleiben angenommen.
    func testGrenzwerteSelbstBleibenAngenommen() throws {
        let hint = String(repeating: "a", count: 80)
        let edge: [[String: Any]] = [["exerciseId": "builtin.plank", "workSeconds": 600, "restSeconds": 600, "hint": hint]]
        XCTAssertNoThrow(try ClaudeDelivery.read(try program(parts: [["name": "A", "rounds": 1, "steps": edge]])))
        let parts = (1...3).map { ["name": "T\($0)", "rounds": 2, "steps": steps(20)] as [String: Any] }
        XCTAssertNoThrow(try ClaudeDelivery.read(try program(parts: parts)))
    }

    func testGueltigeBeispieleBleibenAngenommen() throws {
        for name in ["program-kraft-zu-hause.json", "program-physio-ruecken.json", "program-huefte-oeffnen.json",
                     "program-bounds-high.json", "program-bounds-low.json", "program-steps-40.json", "program-rounds-99.json"] {
            XCTAssertNoThrow(try ClaudeDelivery.read(try fixtureData("valid", name)), name)
        }
    }
}
