//
//  ReminderEditorTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #238 (S10b, Epic #160): Artwechsel im Erinnerungs-Editor setzt das Ziel zurueck (AC-5).
//  Spec: DOCS/specs/features/feature-238-s10b-erinnerung.md, Entscheidung 7, Test Plan AC-5.
//
//  Vorgegebene Schnittstelle (der Developer baut genau diese, in SmartRemindersView.swift, und ruft sie aus
//  `ReminderEditorView.saveReminder` fuer `r.target` auf):
//
//    extension SmartReminder {
//        /// Ziel nach dem Speichern im Editor. Quelle der Ausgangs-Erinnerung = `.tracker(trackerID, trackerName)`, wenn
//        /// beide gesetzt sind, sonst `.activity(activityType)`. Gleiche Quelle wie `selectedSource` -> Ziel bleibt
//        /// (`original.target`); andere Quelle (Art gewechselt) -> nil; keine Ausgangs-Erinnerung (neu) -> nil.
//        static func targetAfterEdit(original: SmartReminder?, selectedSource: ReminderSource) -> ReminderTarget?
//    }
//
//  Keine neue Oberflaeche, kein neuer Text.
//

import XCTest
@testable import Lean_Health_Timer

final class ReminderEditorTests: XCTestCase {

    /// Quelle, die der Editor fuer eine bestehende Erinnerung vorauswaehlt (wie `ReminderEditorView.init`).
    private func ownSource(_ r: SmartReminder) -> ReminderSource {
        if let id = r.trackerID, let name = r.trackerName { return .tracker(id, name) }
        return .activity(r.activityType)
    }

    /// Verhalten: Erinnerung an Meditation mit Ziel "Zazen 25"; im Editor auf Workout gewechselt und gespeichert ->
    /// kein Ziel mehr (Antippen oeffnet nicht still die alte Meditation).
    func testChangingActivityKindResetsTarget() throws {
        let (_, r) = try S10.appliedReminder("vertrag/reminder-wirkung-ziel-meditation.json", now: S10.monday)
        XCTAssertEqual(r.target, .breath(breathId: "claude.zazen-25"), "Aufbau: Ziel Zazen 25")
        XCTAssertEqual(ownSource(r), .activity(.mindfulness), "Aufbau: Art Meditation")
        XCTAssertNil(SmartReminder.targetAfterEdit(original: r, selectedSource: .activity(.workout)),
                     "Artwechsel Meditation -> Workout: Ziel muss entfallen")
        XCTAssertNil(SmartReminder.targetAfterEdit(original: r, selectedSource: .activity(.noalc)),
                     "Artwechsel Meditation -> NoAlc: Ziel muss entfallen")
        XCTAssertNil(SmartReminder.targetAfterEdit(original: r, selectedSource: .tracker(UUID(), "Wasser")),
                     "Wechsel auf einen Tracker: Ziel muss entfallen")
    }

    /// Verhalten: Bleibt die Art gleich, bleibt das Ziel (eigene Erinnerung mit Programm-Ziel).
    func testSameKindKeepsTarget() {
        let trigger = S10.date(2026, 12, 7, 18)
        var r = SmartReminder(id: UUID(), title: "Kraft", message: "Los", hoursInactive: 12, triggerTime: trigger,
                              isEnabled: true, selectedDays: [.monday], activityType: .workout)
        r.target = .workout(programId: "own.kraft")
        XCTAssertEqual(SmartReminder.targetAfterEdit(original: r, selectedSource: .activity(.workout)),
                       .workout(programId: "own.kraft"))
        // Gegenprobe: Wechsel entfernt es
        XCTAssertNil(SmartReminder.targetAfterEdit(original: r, selectedSource: .activity(.mindfulness)))
    }

    /// Verhalten: Eine gelieferte Erinnerung, im Editor ohne Artwechsel gespeichert (z. B. nur Uhrzeit), behaelt ihr Ziel
    /// aus der Lieferung, fuer jede Zielart.
    func testSaveWithoutKindChangeKeepsTargetFromDelivery() throws {
        for name in ["ziel-meditation", "ziel-atem", "ziel-workout", "ziel-karte"] {
            let (_, r) = try S10.appliedReminder("vertrag/reminder-wirkung-\(name).json", now: S10.monday)
            let delivered = try XCTUnwrap(r.target, "\(name): Lieferung ohne Ziel")
            XCTAssertEqual(SmartReminder.targetAfterEdit(original: r, selectedSource: ownSource(r)), delivered,
                           "\(name): Ziel ohne Artwechsel verloren")
        }
    }
}
