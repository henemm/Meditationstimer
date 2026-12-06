//
//  KarteStufenWortlautTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #175 (S7, AC-9): Wortlaut der Stufen-Kopfzeile im String-Katalog, DE und EN, manuell uebersetzt (Memory Bug 38).
//  Soll: Spec "Neue sichtbare Texte".
//

import XCTest

final class KarteStufenWortlautTests: XCTestCase {

    private func catalog(file: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Localizable.xcstrings").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        return try XCTUnwrap(root["strings"] as? [String: Any])
    }

    /// Verhalten: Die beiden Stufen-Kopfzeilen stehen in DE und EN im Katalog, manuell angelegt und uebersetzt.
    func testKatalogEnthaeltStufenTexteDeutschUndEnglisch() throws {
        let strings = try catalog()
        let expected: [(key: String, de: String, en: String)] = [
            ("Stufe %lld von %lld · Tag %lld von %lld", "Stufe %lld von %lld · Tag %lld von %lld",
             "Stage %lld of %lld · Day %lld of %lld"),
            ("Frage · Stufe %lld von %lld · Tag %lld von %lld", "Frage · Stufe %lld von %lld · Tag %lld von %lld",
             "Question · Stage %lld of %lld · Day %lld of %lld"),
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
