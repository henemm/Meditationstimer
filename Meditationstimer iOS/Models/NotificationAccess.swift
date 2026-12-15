//
//  NotificationAccess.swift
//  Meditationstimer
//
//  #285: Reine Bewertung des Mitteilungsrechts und Ablauf der Rechte-Anfragen fuer den Erinnerungs-Schalter.
//

import UserNotifications

enum NotificationAccess {
    enum Status: Equatable { case askable, denied, granted }

    /// notDetermined -> fragen, denied -> verweigert, authorized/provisional/ephemeral -> erteilt.
    static func evaluate(_ status: UNAuthorizationStatus) -> Status {
        switch status {
        case .notDetermined: return .askable
        case .denied: return .denied
        default: return .granted
        }
    }

    /// Mitteilungen, Health, Neupruefung, Neuplanung; jeder Schritt genau einmal, eine Ablehnung ueberspringt nichts.
    static func requestAll(
        notifications: () async throws -> Bool,
        health: () async throws -> Void,
        recheck: () async -> Void,
        reschedule: () async -> Void
    ) async {
        _ = try? await notifications()
        try? await health()
        await recheck()
        await reschedule()
    }
}
