//
//  TrackerSchema.swift
//  Meditationstimer
//
//  #63 Runde 63-1: Versionierte Tracker-Datenbank.
//  V1 = woertlicher Einfrierstand des bis #63 ausgelieferten, unversionierten Modells.
//  V2 = lebendes Modell (Tracker, TrackerLog) mit `Tracker.challengeItemId`.
//  Spec: DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md
//

import Foundation
import SwiftData

// MARK: - V1 (eingefroren, nie aendern)

enum TrackerSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] { [Tracker.self, TrackerLog.self] }

    @Model
    final class Tracker {
        var id: UUID
        var name: String
        var icon: String
        var type: TrackerType
        var trackingMode: TrackingMode
        var createdAt: Date
        var isActive: Bool
        var healthKitType: String?
        var saveToHealthKit: Bool
        var showInWidget: Bool
        var widgetOrder: Int
        var displayOrder: Int = 0
        var dailyGoal: Int?
        var showInCalendar: Bool
        var levelsData: Data?
        var successConditionData: Data?
        var rewardConfigData: Data?
        var dayAssignmentRaw: String?
        var storageStrategyRaw: String?
        var supportsReminders: Bool = false
        var smartReminderID: UUID?
        var defaultLookbackHours: Int = 24
        @Relationship(deleteRule: .cascade, inverse: \TrackerLog.tracker)
        var logs: [TrackerLog] = []

        init(id: UUID = UUID(), name: String, icon: String, type: TrackerType, trackingMode: TrackingMode,
             createdAt: Date = Date(), isActive: Bool = true, healthKitType: String? = nil,
             saveToHealthKit: Bool = false, showInWidget: Bool = false, widgetOrder: Int = 999,
             displayOrder: Int = 0, dailyGoal: Int? = nil, showInCalendar: Bool = false,
             supportsReminders: Bool = false, smartReminderID: UUID? = nil, defaultLookbackHours: Int = 24) {
            self.id = id
            self.name = name
            self.icon = icon
            self.type = type
            self.trackingMode = trackingMode
            self.createdAt = createdAt
            self.isActive = isActive
            self.healthKitType = healthKitType
            self.saveToHealthKit = saveToHealthKit
            self.showInWidget = showInWidget
            self.widgetOrder = widgetOrder
            self.displayOrder = displayOrder
            self.dailyGoal = dailyGoal
            self.showInCalendar = showInCalendar
            self.supportsReminders = supportsReminders
            self.smartReminderID = smartReminderID
            self.defaultLookbackHours = defaultLookbackHours
        }
    }

    @Model
    final class TrackerLog {
        var id: UUID
        var timestamp: Date
        var value: Int?
        var note: String?
        var trigger: String?
        var location: String?
        var syncedToHealthKit: Bool
        var tracker: Tracker?

        init(id: UUID = UUID(), timestamp: Date = Date(), value: Int? = nil, note: String? = nil,
             trigger: String? = nil, location: String? = nil, syncedToHealthKit: Bool = false,
             tracker: Tracker? = nil) {
            self.id = id
            self.timestamp = timestamp
            self.value = value
            self.note = note
            self.trigger = trigger
            self.location = location
            self.syncedToHealthKit = syncedToHealthKit
            self.tracker = tracker
        }
    }
}

// MARK: - V2 (lebendes Modell)

enum TrackerSchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }
    static var models: [any PersistentModel.Type] { [Tracker.self, TrackerLog.self] }
}

// MARK: - Migrationsplan

enum TrackerMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [TrackerSchemaV1.self, TrackerSchemaV2.self] }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: TrackerSchemaV1.self, toVersion: TrackerSchemaV2.self)]
    }
}

// MARK: - Gemeinsamer Weg zum Container

enum TrackerStore {
    /// Einziger Weg, auf dem die App ihren Tracker-Container baut (Schema V2 + Migrationsplan).
    static func makeContainer(configuration: ModelConfiguration) throws -> ModelContainer {
        try ModelContainer(for: Schema(versionedSchema: TrackerSchemaV2.self),
                           migrationPlan: TrackerMigrationPlan.self,
                           configurations: [configuration])
    }
}
