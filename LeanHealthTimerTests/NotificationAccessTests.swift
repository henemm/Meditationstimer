//
//  NotificationAccessTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #285: Erinnerungs-Schalter nach Neuinstallation (AC-5, AC-8, AC-9).
//  Spec: DOCS/specs/bugfix/erinnerung-schalter-neuinstallation.md
//  Aufruf: ./Scripts/mit-sperren.sh xcodebuild test -project Meditationstimer.xcodeproj -scheme "Lean Health Timer" \
//    -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=27.2' -only-testing:LeanHealthTimerTests/NotificationAccessTests
//
//  VERTRAG fuer den Developer (der Typ `NotificationAccess` existiert noch nicht):
//    enum NotificationAccess {
//        enum Status: Equatable { case askable, denied, granted }
//        static func evaluate(_ status: UNAuthorizationStatus) -> Status
//        static func requestAll(
//            notifications: () async throws -> Bool,   // Systemfrage Mitteilungen; wirft oder liefert false = abgelehnt
//            health: () async throws -> Void,          // Health-Anfrage
//            recheck: () async -> Void,                // checkAllPermissions()
//            reschedule: () async -> Void              // SmartReminderEngine.shared.scheduleNotifications()
//        ) async
//    }
//    Reihenfolge immer: notifications, health, recheck, reschedule; jeder Schritt genau einmal, auch bei Wurf
//    oder Ablehnung (die Schritte sind entkoppelt, je `try?`). requestAll wirft selbst nie.
//    evaluate: notDetermined -> askable, denied -> denied, authorized/provisional/ephemeral -> granted.
//

import XCTest
import UserNotifications
@testable import Lean_Health_Timer

final class NotificationAccessTests: XCTestCase {

    /// Verhalten (AC-9): Der Mitteilungsstatus wird in fragen / verweigert / erteilt uebersetzt.
    func test_evaluate_tabelle() {
        XCTAssertEqual(NotificationAccess.evaluate(.notDetermined), .askable)
        XCTAssertEqual(NotificationAccess.evaluate(.denied), .denied)
        XCTAssertEqual(NotificationAccess.evaluate(.authorized), .granted)
        XCTAssertEqual(NotificationAccess.evaluate(.provisional), .granted)
        XCTAssertEqual(NotificationAccess.evaluate(.ephemeral), .granted)
    }

    /// Verhalten (AC-5): Nur `.denied` fuehrt zum Ausschalten; erteilte Stufen und `notDetermined` nie.
    func test_nurDeniedErzwingtAusschalten() {
        let all: [UNAuthorizationStatus] = [.notDetermined, .denied, .authorized, .provisional, .ephemeral]
        for status in all {
            let forcesOff = NotificationAccess.evaluate(status) == .denied
            XCTAssertEqual(forcesOff, status == .denied, "Status \(status.rawValue)")
        }
    }

    /// Verhalten (AC-5): Nur `.notDetermined` loest die Systemfrage aus.
    func test_nurNotDeterminedFragt() {
        let all: [UNAuthorizationStatus] = [.notDetermined, .denied, .authorized, .provisional, .ephemeral]
        for status in all {
            XCTAssertEqual(NotificationAccess.evaluate(status) == .askable, status == .notDetermined, "Status \(status.rawValue)")
        }
    }
}

final class NotificationAccessRequestAllTests: XCTestCase {

    private struct Boom: Error {}

    private final class Steps: @unchecked Sendable {
        var calls: [String] = []
    }

    private func run(notifications: @escaping () async throws -> Bool, health: @escaping () async throws -> Void) async -> [String] {
        let steps = Steps()
        await NotificationAccess.requestAll(
            notifications: { steps.calls.append("notifications"); return try await notifications() },
            health: { steps.calls.append("health"); try await health() },
            recheck: { steps.calls.append("recheck") },
            reschedule: { steps.calls.append("reschedule") }
        )
        return steps.calls
    }

    private let order = ["notifications", "health", "recheck", "reschedule"]

    /// Verhalten (AC-8): Zusage -> alle vier Schritte in fester Reihenfolge.
    func test_zusage_alleVierInReihenfolge() async {
        let calls = await run(notifications: { true }, health: {})
        XCTAssertEqual(calls, order)
    }

    /// Verhalten (AC-8): Mitteilungen liefern false (abgelehnt) -> Health, Neupruefung, Neuplanung laufen trotzdem je einmal.
    func test_ablehnung_health_recheck_reschedule_laufenTrotzdem() async {
        let calls = await run(notifications: { false }, health: {})
        XCTAssertEqual(calls, order)
    }

    /// Verhalten (AC-8): Mitteilungen werfen -> Health, Neupruefung, Neuplanung laufen trotzdem je einmal.
    func test_mitteilungenWerfen_restLaeuftTrotzdem() async {
        let calls = await run(notifications: { throw Boom() }, health: {})
        XCTAssertEqual(calls, order)
    }

    /// Verhalten (AC-8): Health wirft -> Neupruefung und Neuplanung laufen trotzdem je einmal.
    func test_healthWirft_recheckUndRescheduleLaufenTrotzdem() async {
        let calls = await run(notifications: { true }, health: { throw Boom() })
        XCTAssertEqual(calls, order)
    }

    /// Verhalten (AC-8): Beide Anfragen scheitern -> Neupruefung und Neuplanung laufen trotzdem je einmal.
    func test_beideScheitern_recheckUndRescheduleLaufenTrotzdem() async {
        let calls = await run(notifications: { throw Boom() }, health: { throw Boom() })
        XCTAssertEqual(calls, order)
    }
}
