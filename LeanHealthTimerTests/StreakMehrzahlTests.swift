//
//  StreakMehrzahlTests.swift
//  LeanHealthTimerTests
//
//  #350: Die Streak-Zeilen im Erfolge-Reiter folgen der Mehrzahl ("1 Tag", "0 Tage", "3 Tage"; "1 Day", "3 Days").
//  Die Texte kommen aus den Schluesseln mit `%lld` (CalendarView); sie brauchen `variations.plural` in DE und EN.
//

import XCTest

final class StreakMehrzahlTests: XCTestCase {

    private func strings(file: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Localizable.xcstrings").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        return try XCTUnwrap(root["strings"] as? [String: Any])
    }

    /// Wortlaut einer Mehrzahlform (`one` oder `other`), mit `n` gefuellt.
    private func form(_ key: String, _ lang: String, _ plural: String, _ n: Int) throws -> String {
        let entry = try XCTUnwrap(try strings()[key] as? [String: Any], "Schluessel fehlt: \(key)")
        let locs = try XCTUnwrap(entry["localizations"] as? [String: Any], key)
        let loc = try XCTUnwrap(locs[lang] as? [String: Any], "\(key) \(lang)")
        let variations = try XCTUnwrap(loc["variations"] as? [String: Any], "\(key) \(lang): keine Mehrzahlformen")
        let pluralMap = try XCTUnwrap(variations["plural"] as? [String: Any], "\(key) \(lang): plural fehlt")
        let one = try XCTUnwrap(pluralMap[plural] as? [String: Any], "\(key) \(lang): \(plural) fehlt")
        let unit = try XCTUnwrap(one["stringUnit"] as? [String: Any], "\(key) \(lang) \(plural)")
        XCTAssertEqual(unit["state"] as? String, "translated", "\(key) \(lang) \(plural)")
        return String(format: try XCTUnwrap(unit["value"] as? String), n)
    }

    func testStreakZeilenFolgenDerMehrzahl() throws {
        let keys: [(key: String, de: String, en: String)] = [
            ("Meditation: Streak %lld Day", "Meditation: Streak", "Meditation: Streak"),
            ("Workouts: Streak %lld Day", "Workouts: Streak", "Workouts: Streak"),
            ("NoAlc: Streak %lld Day", "NoAlc: Streak", "NoAlc: Streak"),
        ]
        for k in keys {
            XCTAssertEqual(try form(k.key, "de", "one", 1), "\(k.de) 1 Tag")
            XCTAssertEqual(try form(k.key, "de", "other", 0), "\(k.de) 0 Tage")
            XCTAssertEqual(try form(k.key, "de", "other", 3), "\(k.de) 3 Tage")
            XCTAssertEqual(try form(k.key, "en", "one", 1), "\(k.en) 1 Day")
            XCTAssertEqual(try form(k.key, "en", "other", 0), "\(k.en) 0 Days")
            XCTAssertEqual(try form(k.key, "en", "other", 3), "\(k.en) 3 Days")
        }
    }
}
