//
//  ExerciseCategoryLocalizationTests.swift
//  LeanHealthTimerTests
//
//  #91: Die Kategorie im Uebungs-Blatt kommt aus Localizable.xcstrings (DE + EN), nicht aus dem deutschen Rohwert.
//

import XCTest
@testable import Lean_Health_Timer

final class ExerciseCategoryLocalizationTests: XCTestCase {
    private func langBundle(_ code: String) throws -> Bundle {
        let app = Bundle(for: Tracker.self)
        let path = try XCTUnwrap(app.path(forResource: code, ofType: "lproj"), "Sprach-Bundle \(code) fehlt")
        return try XCTUnwrap(Bundle(path: path))
    }

    /// Alle neun Kategorien haben auf Englisch den englischen Wortlaut, auf Deutsch den bisherigen.
    func testKategorienSindInBeidenSprachenUebersetzt() throws {
        let en = try langBundle("en"), de = try langBundle("de")
        let expected: [(ExerciseCategory, de: String, en: String)] = [
            (.strength, "Kraft", "Strength"), (.stretching, "Dehnung", "Stretching"), (.core, "Core", "Core"),
            (.cardio, "Cardio", "Cardio"), (.legs, "Beine", "Legs"), (.upperBody, "Oberkörper", "Upper Body"),
            (.fullBody, "Ganzkörper", "Full Body"), (.warmup, "Aufwärmen", "Warm-up"), (.cooldown, "Cool-Down", "Cool-down")]
        XCTAssertEqual(expected.count, ExerciseCategory.allCases.count, "Tabelle muss alle Kategorien abdecken")
        for row in expected {
            XCTAssertEqual(row.0.localizedName(bundle: en), row.en, "EN \(row.0)")
            XCTAssertEqual(row.0.localizedName(bundle: de), row.de, "DE \(row.0)")
        }
    }
}
