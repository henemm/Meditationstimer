//
//  MeditationActivityAttributes.swift (Widget copy)
//  MeditationstimerWidget
//
//  This file mirrors the ActivityAttributes used by the app target so the widget
//  can compile independently and render Live Activities/Dynamic Island.
//  Keep this in sync with the app target's MeditationActivityAttributes.swift
//

import ActivityKit
import Foundation

#if canImport(ActivityKit)
struct MeditationAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
    var endDate: Date
    var phase: Int // 1 = Meditation, 2 = Besinnung
    var ownerId: String?
    var isPaused: Bool
    /// Optional: Ende des aktuellen Workout-Intervalls (Work/Rest).
    var phaseEndDate: Date?
    /// #169: Schritt-Felder fuer Workout-Programme (alle optional; nil = heutige Darstellung).
    var stepLabel: String?
    var stepKind: String?
    var stepReps: Int?
    var stepStartDate: Date?
    var stepElapsed: Int?
    var totalOpen: Bool?
    }
    var title: String
}
#endif
