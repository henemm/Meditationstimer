//
//  KarteWocheWortlautTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #177 (S9): Wortlaut der Wochenzeile im String-Katalog, DE und EN, manuell uebersetzt (Memory Bug 38).
//  Soll: Spec "Neue sichtbare Texte". Muster: KarteQuelleWortlautTests.
//

import XCTest

final class KarteWocheWortlautTests: XCTestCase {

    private func catalog(file: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Localizable.xcstrings").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        return try XCTUnwrap(root["strings"] as? [String: Any])
    }

    /// Verhalten: Die zwei Wochen-Texte der Karte stehen in DE und EN im Katalog, manuell angelegt und uebersetzt.
    func testKatalogEnthaeltWochenTexteDeutschUndEnglisch() throws {
        let strings = try catalog()
        let expected: [(key: String, de: String, en: String)] = [
            ("%lld von %lld diese Woche", "%lld von %lld diese Woche", "%lld of %lld this week"),
            ("✓ %lld von %lld diese Woche", "✓ %lld von %lld diese Woche", "✓ %lld of %lld this week"),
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
