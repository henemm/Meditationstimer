//
//  ReminderOhneZielTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #342 Runde 342-1 (AC-13, AC-14): Erinnerung von Claude ohne Ziel (Fassung 3)
//  in der Abschrift und in der Planung. Spec: DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md.
//  Die Erinnerung entsteht ueber `apply` einer Lieferung ohne `target`, nie von Hand gebaut.
//

import XCTest
@testable import Lean_Health_Timer

@MainActor
final class ReminderOhneZielTests: XCTestCase {

    private typealias Json = [String: Any]

    private let keineSerien = TranscriptStreaks(meditation: .init(current: 0, longest: 0), workout: .init(current: 0, longest: 0))

    // MARK: - Hilfen

    private func lieferung(_ item: Json) throws -> ClaudeDelivery {
        try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: [
            "format": "hhhaven.delivery/3", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
            "createdAt": "2026-12-06T10:00:00Z", "why": "Test", "items": [item]] as Json))
    }

    private func ohneZielItem() -> Json {
        ["kind": "reminder", "itemId": "claude.erinnerung-ohne-ziel", "revision": 1, "title": "Kurz innehalten",
         "message": "Einmal tief durchatmen.", "time": "09:30",
         "weekdays": ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]]
    }

    private func mitZielItem() -> Json {
        ["kind": "reminder", "itemId": "claude.erinnerung-mit-ziel", "revision": 1, "title": "Mit Ziel",
         "message": "Meditieren.", "time": "09:30", "weekdays": ["monday"], "lookbackHours": 12,
         "target": ["type": "meditation"] as Json]
    }

    private func angewendet(_ item: Json) throws -> SmartReminder {
        let (state, result) = apply(try lieferung(item), to: S10.empty(), lastSnapshotAt: nil, now: S10.monday)
        XCTAssertEqual(result, .applied, "Lieferung wird angenommen")
        return try XCTUnwrap(state.reminders.first, "Erinnerung fehlt")
    }

    private func abschrift(_ r: SmartReminder) throws -> [Json] {
        let kalender = Calendar.current
        let data = TranscriptBuilder.build(sets: [], presets: [], claudeExercises: [], log: [], diary: [], streaks: keineSerien,
                                           trackers: nil, challenges: nil, withoutHabits: false, reminders: [r],
                                           calendar: kalender, now: S10.monday)
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json)
        return try XCTUnwrap(root["reminders"] as? [Json], "reminders fehlt")
    }

    // MARK: - AC-13 Abschrift

    /// Verhalten (#342 AC-13): Eine ungekoppelte Erinnerung von Claude steht ohne Feld `target` in der Abschrift
    /// (kein Rueckfall auf die Art, kein Verwerfen) und traegt die Pflichtfelder des Schemas.
    func testUngekoppelteClaudeErinnerungMeldetSichOhneTarget() throws {
        let r = try angewendet(ohneZielItem())
        XCTAssertNil(r.target)
        let alle = try abschrift(r)
        XCTAssertEqual(alle.count, 1, "Erinnerung wird nicht verworfen")
        let e = try XCTUnwrap(alle.first)
        XCTAssertNil(e["target"], "kein target-Feld bei ungekoppelter Erinnerung")
        XCTAssertEqual(e["id"] as? String, "claude.erinnerung-ohne-ziel")
        XCTAssertEqual(e["title"] as? String, "Kurz innehalten")
        XCTAssertEqual(e["message"] as? String, "Einmal tief durchatmen.")
        XCTAssertEqual(e["time"] as? String, "09:30")
        XCTAssertEqual((e["weekdays"] as? [String])?.count, 7)
        XCTAssertNotNil(e["origin"])
        XCTAssertNotNil(e["enabled"])
        XCTAssertEqual(e["revision"] as? Int, 1)
    }

    /// Verhalten (#342 AC-13): Eine Erinnerung mit Ziel meldet sich unveraendert mit `target`.
    func testErinnerungMitZielMeldetSichUnveraendert() throws {
        let r = try angewendet(mitZielItem())
        let e = try XCTUnwrap(try abschrift(r).first)
        XCTAssertEqual((e["target"] as? Json)?["type"] as? String, "meditation")
        XCTAssertEqual(e["lookbackHours"] as? Int, 12)
    }

    // MARK: - AC-14 Planung

    /// Verhalten (#342 AC-14): Eine ungekoppelte Erinnerung entfaellt nie von selbst, auch nicht mit Tagebuch-Eintrag vom Tag.
    func testUngekoppelteErinnerungEntfaelltNieTrotzTagebuch() throws {
        let r = try angewendet(ohneZielItem())
        let jetzt = S10.date(2026, 12, 7, 8, 0)
        let eintrag = S10.diaryEntry("claude.irgendwas", at: S10.date(2026, 12, 7, 7, 0))
        let kontext = ReminderPlanContext(diary: [eintrag])
        let geplant = SmartReminderEngine.plannedRequests([r], context: kontext, now: jetzt, calendar: S10.calendar)
        XCTAssertEqual(geplant.count, 7, "je Wochentag eine Anfrage")
        XCTAssertTrue(geplant.allSatisfy { !$0.cancelledToday }, "entfaellt nie von selbst")
        XCTAssertTrue(geplant.allSatisfy { $0.hour == 9 && $0.minute == 30 && $0.title == "Kurz innehalten" })
        XCTAssertTrue(geplant.allSatisfy { $0.target == nil }, "kein Sprungziel")
    }
}
