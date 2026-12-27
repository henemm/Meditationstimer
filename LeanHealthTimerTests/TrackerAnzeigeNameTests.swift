//
//  TrackerAnzeigeNameTests.swift
//  LeanHealthTimerTests
//
//  #97: Namen von Vorlagen-Trackern und Stufen sind ueberall uebersetzt.
//  Spec: DOCS/specs/fast/fix-97-namen-uebersetzt.md
//

import XCTest
@testable import Lean_Health_Timer

final class TrackerAnzeigeNameTests: XCTestCase {

    private static let root = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
        .deletingLastPathComponent()

    private static let catalog: [String: Any] = {
        let url = root.appendingPathComponent("Meditationstimer iOS/Localizable.xcstrings")
        guard let data = try? Data(contentsOf: url),
              let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return [:] }
        return (json["strings"] as? [String: Any]) ?? [:]
    }()

    private func wert(_ key: String, _ lang: String) -> String? {
        let entry = Self.catalog[key] as? [String: Any]
        let loc = (entry?["localizations"] as? [String: Any])?[lang] as? [String: Any]
        return (loc?["stringUnit"] as? [String: Any])?["value"] as? String
    }

    // AC-1
    func testJedeVorlageHatDeutschUndEnglischImKatalog() {
        XCTAssertFalse(Self.catalog.isEmpty, "Katalog nicht lesbar")
        for preset in TrackerPreset.all {
            XCTAssertEqual(wert(preset.name, "de"), preset.localizedName, "de fehlt: \(preset.name)")
            XCTAssertEqual(wert(preset.name, "en"), preset.name, "en fehlt: \(preset.name)")
        }
    }

    // AC-2
    func testJedeStimmungs_undEnergiestufeHatDeutschUndEnglisch() {
        for level in TrackerLevel.moodLevels + TrackerLevel.energyLevels {
            XCTAssertNotNil(wert(level.labelKey, "de"), "de fehlt: \(level.labelKey)")
            XCTAssertEqual(wert(level.labelKey, "en"), level.labelKey, "en fehlt: \(level.labelKey)")
        }
    }

    // AC-3 (Simulatorsprache Englisch: Katalogwortlaut = Schluessel; Eigenname bleibt)
    func testDisplayNameVorlageUndEigenerName() {
        let vorlage = Tracker(name: "Drink Water", icon: "💧", type: .good, trackingMode: .counter)
        let eigen = Tracker(name: "Mein Eigenes XYZ", icon: "⭐", type: .good, trackingMode: .counter)
        XCTAssertEqual(vorlage.displayName, String(localized: String.LocalizationValue("Drink Water")))
        XCTAssertEqual(eigen.displayName, "Mein Eigenes XYZ")
    }

    // AC-4
    func testAnsichtenNutzenDisplayName() throws {
        for pfad in ["Meditationstimer iOS/Tracker/LevelSelectionView.swift", "Meditationstimer iOS/SmartRemindersView.swift", "Meditationstimer iOS/Views/DayDetailSheet.swift", "Meditationstimer iOS/Views/HabitStripView.swift"] {
            let text = try String(contentsOf: Self.root.appendingPathComponent(pfad), encoding: .utf8)
            XCTAssertTrue(text.contains("displayName"), "\(pfad): displayName fehlt")
            for roh in ["Text(tracker.name)", "Text(\"\\(tracker.icon) \\(tracker.name)\")", ".navigationTitle(tracker.name)", "Text(row.name)", "Text(tracker.name)", ".accessibilityLabel(tracker.name)"] {
                XCTAssertFalse(text.contains(roh), "\(pfad): roher Name \(roh)")
            }
        }
    }
}
