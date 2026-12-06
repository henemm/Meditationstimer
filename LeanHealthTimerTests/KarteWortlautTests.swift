//
//  KarteWortlautTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #173 (S6, AC-5): Wortlaut der Karte im String-Katalog, DE und EN, manuell uebersetzt (Memory Bug 38).
//  Soll: Spec "Neue sichtbare Texte" (PO-Freigabe 2026-12-06, Issue-Kommentar 7452632592).
//

import XCTest

final class KarteWortlautTests: XCTestCase {

    private func catalog(file: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Localizable.xcstrings").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        return try XCTUnwrap(root["strings"] as? [String: Any])
    }

    /// Verhalten: Die neuen Karten-Texte stehen in DE und EN im Katalog, manuell angelegt und uebersetzt.
    func testKatalogEnthaeltTexteDeutschUndEnglisch() throws {
        let strings = try catalog()
        let expected: [(key: String, de: String, en: String)] = [
            ("✓ %lld von 5", "✓ %lld von 5", "✓ %lld of 5"),
            ("%lld von 5", "%lld von 5", "%lld of 5"),
            ("täglich", "täglich", "daily"),
        ]
        for e in expected {
            let entry = try XCTUnwrap(strings[e.key] as? [String: Any], "Schlüssel fehlt: \(e.key)")
            XCTAssertEqual(entry["extractionState"] as? String, "manual", e.key)
            let locs = try XCTUnwrap(entry["localizations"] as? [String: Any], e.key)
            for (lang, value) in [("de", e.de), ("en", e.en)] {
                let loc = try XCTUnwrap(locs[lang] as? [String: Any], "\(e.key) \(lang)")
                let unit = try XCTUnwrap(loc["stringUnit"] as? [String: Any], "\(e.key) \(lang)")
                XCTAssertEqual(unit["state"] as? String, "translated", "\(e.key) \(lang)")
                XCTAssertEqual(unit["value"] as? String, value, "\(e.key) \(lang)")
            }
        }
    }
}
