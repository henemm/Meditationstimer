//
//  KetteGeruestUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #229 Schnitt 0 (Epic #160), S0-3.
//  Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md (Entscheidung 2).
//  Aufruf: ./Scripts/run-uitests.sh KetteGeruestUITests/testAllFilesLiestDenOrdnerUndNurPaareMitDelivery
//
//  Ohne App-Start: prueft nur `ChainDelivery.allFiles` gegen den Ordner Contracts/deliveries/vertrag/.
//

import XCTest

final class KetteGeruestUITests: XCTestCase {

    private func jsonFiles(in directory: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: directory.path).filter { $0.hasSuffix(".json") }
    }

    private func hasDelivery(_ url: URL) -> Bool {
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
        return object["delivery"] is [String: Any]
    }

    /// Verhalten (S0-3): `ChainDelivery.allFiles` liest den Ordner und liefert genau die Paare mit `delivery`, sortiert.
    /// Dateien ohne `delivery` (s1 bis s8, s10, s11, zusatz-s1/s6) fehlen im Satz. Eine neue Paar-Datei (mit `delivery`)
    /// taucht ohne Codeaenderung im Satz auf, eine neue Datei ohne `delivery` nicht. Der Beweis, dass der Satz nicht fest
    /// verdrahtet ist: der Test legt zwei Wegwerf-Dateien in den Ordner und entfernt sie danach wieder.
    /// (`allFiles` muss dafuer bei jedem Zugriff neu lesen, also eine berechnete Eigenschaft sein, kein einmal
    /// gebildeter Wert.)
    func testAllFilesLiestDenOrdnerUndNurPaareMitDelivery() throws {
        let directory = ChainDelivery.directory()
        let fm = FileManager.default

        // 1. Der Satz entspricht dem Ordner (unabhaengig vom Code neu berechnet).
        let expected = try jsonFiles(in: directory)
            .filter { hasDelivery(directory.appendingPathComponent($0)) }.sorted()
        XCTAssertEqual(ChainDelivery.allFiles, expected, "allFiles muss genau die Paare mit delivery im Ordner sein, sortiert")
        for name in [ChainDelivery.kraft, ChainDelivery.rueckblick, ChainDelivery.dehnen] {
            XCTAssertTrue(ChainDelivery.allFiles.contains(name), "\(name) fehlt im Satz")
        }
        XCTAssertFalse(ChainDelivery.allFiles.contains { $0.hasPrefix("s10-") || $0.hasPrefix("s1-") },
                       "Dateien ohne delivery (s1-, s10-) duerfen nicht im Satz stehen")

        // 2. Der Satz waechst und schrumpft mit dem Ordner (nicht fest verdrahtet).
        let unique = UUID().uuidString.lowercased().prefix(8)
        let withDelivery = "zz-test-geruest-\(unique)-mit.json"
        let withoutDelivery = "zz-test-geruest-\(unique)-ohne.json"
        let withURL = directory.appendingPathComponent(withDelivery)
        let withoutURL = directory.appendingPathComponent(withoutDelivery)
        try Data(#"{"input": {}, "delivery": {"items": []}}"#.utf8).write(to: withURL)
        try Data(#"{"input": {}}"#.utf8).write(to: withoutURL)
        defer {
            try? fm.removeItem(at: withURL)
            try? fm.removeItem(at: withoutURL)
        }
        XCTAssertTrue(ChainDelivery.allFiles.contains(withDelivery), "Neue Paar-Datei \(withDelivery) muss ohne Codeaenderung im Satz stehen")
        XCTAssertFalse(ChainDelivery.allFiles.contains(withoutDelivery), "Datei ohne delivery darf nicht im Satz stehen")
        XCTAssertEqual(ChainDelivery.allFiles, ChainDelivery.allFiles.sorted(), "Satz ist sortiert")
    }
}
