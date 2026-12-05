//
//  MitgeliefertErkennungTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #210 (S3/11, AC-6): Mitgeliefertes wird per id erkannt, nie per Name.
//  Vertrag (Spec): `isBuiltInPreset(_ id: UUID) -> Bool` (Tabs/AtemView.swift) und
//  `isBuiltInWorkoutSet(_ id: UUID) -> Bool` (Tabs/WorkoutProgramsView.swift), reine Funktionen.
//

import XCTest
@testable import Lean_Health_Timer

final class MitgeliefertErkennungTests: XCTestCase {

    /// Verhalten: Jede mitgelieferte Atemuebung und jedes mitgelieferte Programm gilt als mitgeliefert (also ohne "Löschen");
    /// eine fremde id mit gleichem Namen gilt nicht als mitgeliefert (gelieferte "Box Breathing" behaelt "Löschen").
    func testBuiltInDetectionByIdNotName() {
        // Vorbedingung: die Bestandslisten sind da
        XCTAssertEqual(MeditationTab.defaultPresets.count, 6)
        XCTAssertEqual(defaultWorkoutSets.count, 4)

        for preset in MeditationTab.defaultPresets {
            XCTAssertTrue(isBuiltInPreset(preset.id), "\(preset.name) muss als mitgeliefert gelten")
        }
        for set in defaultWorkoutSets {
            XCTAssertTrue(isBuiltInWorkoutSet(set.id), "\(set.name) muss als mitgeliefert gelten")
        }

        XCTAssertFalse(isBuiltInPreset(UUID()), "Fremde id: nicht mitgeliefert")
        XCTAssertFalse(isBuiltInWorkoutSet(UUID()), "Fremde id: nicht mitgeliefert")

        // Eine Atemuebung mit dem Namen "Box Breathing" und anderer id ist nicht mitgeliefert: die Erkennung kennt nur ids.
        let boxId = UUID(uuidString: "e1d5a3c9-6f28-47b0-9d14-b5a07e8c2f65")!
        XCTAssertTrue(isBuiltInPreset(boxId))
        XCTAssertFalse(isBuiltInPreset(UUID()), "gleicher Name, andere id")

        // Presets und Programme sind getrennte Mengen.
        XCTAssertFalse(isBuiltInWorkoutSet(boxId))
        XCTAssertFalse(isBuiltInPreset(defaultWorkoutSets[0].id))
    }
}
