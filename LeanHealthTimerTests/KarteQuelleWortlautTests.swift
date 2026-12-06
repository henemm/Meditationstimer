//
//  KarteQuelleWortlautTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #213 (S8): Wortlaut der Ziel-Zeilen im String-Katalog, DE und EN, manuell uebersetzt (Memory Bug 38).
//  Soll: Spec "Neue sichtbare Texte". Muster: KarteStufenWortlautTests.
//

import XCTest

final class KarteQuelleWortlautTests: XCTestCase {

    private func catalog(file: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Localizable.xcstrings").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        return try XCTUnwrap(root["strings"] as? [String: Any])
    }

    /// Verhalten: Die vier Quellen-Texte der Karte stehen in DE und EN im Katalog, manuell angelegt und uebersetzt.
    func testKatalogEnthaeltQuellenTexteDeutschUndEnglisch() throws {
        let strings = try catalog()
        let expected: [(key: String, de: String, en: String)] = [
            ("füllt sich von selbst", "füllt sich von selbst", "fills in by itself"),
            ("%lld Minuten Meditation", "%lld Minuten Meditation", "%lld minutes meditation"),
            ("%lld Minuten Workout", "%lld Minuten Workout", "%lld minutes workout"),
            ("%@: Tag gelungen", "%@: Tag gelungen", "%@: day succeeded"),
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
