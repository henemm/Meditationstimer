//
//  DisplayNameZwischenspeicherTests.swift
//  LeanHealthTimerTests
//
//  #247 (S12 Schnitt 5, AC-5 Punkt 6, Prueferbefund F003 aus #234): `ExerciseDatabase.displayName` liest heute bei jedem
//  Aufruf fuer eine gelieferte Uebung (`claude.*`) den ganzen Claude-Zustand aus UserDefaults (67 Lesevorgaenge je
//  Katalogaufbau). Erwartet: ein Zwischenspeicher, der bei jedem Schreiben ueber `ClaudeStore.apply` ungueltig wird.
//  Spec: DOCS/specs/features/feature-247-nachweis-meditation-workout.md, AC-5 und Test Plan (Unit F003).
//  Lieferungen kommen aus dem Paar `zusatz-s1-uebung-wandengel.json` (nie von Hand gebaut).
//

import XCTest
@testable import Lean_Health_Timer

/// Zaehlt Lesevorgaenge des Claude-Zustands (`claudeState`).
private final class ZaehlendeDefaults: UserDefaults {
    var stateReads = 0
    override func data(forKey defaultName: String) -> Data? {
        if defaultName == ClaudeStore.stateKey { stateReads += 1 }
        return super.data(forKey: defaultName)
    }
    override func object(forKey defaultName: String) -> Any? {
        if defaultName == ClaudeStore.stateKey { stateReads += 1 }
        return super.object(forKey: defaultName)
    }
}

final class DisplayNameZwischenspeicherTests: XCTestCase {

    private typealias Json = [String: Any]
    private let file = "zusatz-s1-uebung-wandengel.json"

    private func defaults() -> ZaehlendeDefaults {
        let name = "DisplayNameZwischenspeicherTests.\(UUID().uuidString)"
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return ZaehlendeDefaults(suiteName: name)!
    }

    private func englisch() throws -> Bundle {
        let path = try XCTUnwrap(Bundle(for: Tracker.self).path(forResource: "en", ofType: "lproj"), "en.lproj fehlt")
        return try XCTUnwrap(Bundle(path: path))
    }

    /// `delivery` bzw. `variants[name].delivery` des Paars als gelesene Lieferung samt erstem Eintrag.
    private func lieferung(_ variant: String?, path: StaticString = #filePath) throws -> (delivery: ClaudeDelivery, item: Json) {
        let dir = URL(fileURLWithPath: "\(path)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/vertrag").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent(file))) as? Json)
        var source = root
        if let variant {
            source = try XCTUnwrap((root["variants"] as? [Json])?.first { $0["name"] as? String == variant }, "Variante \(variant) fehlt")
        }
        var json = try XCTUnwrap(source["delivery"] as? Json)
        json["deliveryId"] = UUID().uuidString.lowercased()
        let item = try XCTUnwrap((json["items"] as? [Json])?.first)
        return (try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json)), item)
    }

    /// Nimmt die Lieferung ueber den echten Schreibweg an (`ClaudeStore.apply`).
    @discardableResult
    private func annehmen(_ variant: String?, in store: UserDefaults) throws -> Json {
        let (delivery, item) = try lieferung(variant)
        XCTAssertEqual(ClaudeStore.apply(delivery, in: store, lastSnapshotAt: nil), .applied, "Lieferung \(variant ?? "Basis") nicht angenommen")
        return item
    }

    /// Verhalten (F003): Zwei Aufrufe ohne Schreiben dazwischen lesen den Claude-Zustand hoechstens einmal; das Ergebnis
    /// bleibt `nameEn` aus der Lieferung.
    func testZweiAufrufeOhneSchreibenLesenHoechstensEinmal() throws {
        let store = defaults(), en = try englisch()
        let item = try annehmen("name-en", in: store)
        let id = try XCTUnwrap(item["itemId"] as? String), name = try XCTUnwrap(item["name"] as? String)
        let nameEn = try XCTUnwrap(item["nameEn"] as? String, "Paar: Variante name-en ohne nameEn")

        store.stateReads = 0
        XCTAssertEqual(ExerciseDatabase.displayName(exerciseId: id, storedName: name, bundle: en, defaults: store), nameEn)
        XCTAssertEqual(ExerciseDatabase.displayName(exerciseId: id, storedName: name, bundle: en, defaults: store), nameEn)
        XCTAssertLessThanOrEqual(store.stateReads, 1, "displayName liest den Claude-Zustand je Aufruf neu (F003)")
    }

    /// Verhalten (F003): Schreibt `ClaudeStore` danach eine neue Lieferung, liefert der naechste Aufruf den neuen Stand
    /// (Zwischenspeicher ungueltig), nicht den alten.
    func testSchreibenMachtZwischenspeicherUngueltig() throws {
        let store = defaults(), en = try englisch()
        let base = try annehmen(nil, in: store)
        let baseId = try XCTUnwrap(base["itemId"] as? String), baseName = try XCTUnwrap(base["name"] as? String)
        XCTAssertNil(base["nameEn"], "Paar: Basis traegt nameEn")
        XCTAssertEqual(ExerciseDatabase.displayName(exerciseId: baseId, storedName: baseName, bundle: en, defaults: store), baseName)

        let item = try annehmen("name-en", in: store)
        let id = try XCTUnwrap(item["itemId"] as? String), name = try XCTUnwrap(item["name"] as? String)
        let nameEn = try XCTUnwrap(item["nameEn"] as? String)
        XCTAssertEqual(ExerciseDatabase.displayName(exerciseId: id, storedName: name, bundle: en, defaults: store), nameEn,
                       "Nach dem Schreiben gilt noch der alte Zwischenspeicher")
    }
}
