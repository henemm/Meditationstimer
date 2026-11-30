//
//  TrackerSchemaMigrationTests.swift
//  LeanHealthTimerTests
//
//  #63 Runde 63-1: Tracker-Datenbank versionieren.
//  Spec: DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md
//
//  Stufe 1 (dieser Stand): nur der Fixture-Generator, gebaut aus dem HEUTIGEN,
//  unversionierten Modell (`Schema([Tracker.self, TrackerLog.self])`, kein Plan).
//  Er läuft nur mit TRACKER_FIXTURE_GENERATE=<Zielordner>, sonst übersprungen.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

/// Feste Inhalte des Altbestands. Generator und Tests nutzen dieselben Werte.
enum TrackerFixtureV1 {
    static let storeFileName = "tracker-v1.store"

    struct TrackerSpec {
        let id: UUID
        let name: String
        let icon: String
        let type: String
        let trackingMode: String
        let createdAt: Date
        let isActive: Bool
        let healthKitType: String?
        let saveToHealthKit: Bool
        let showInWidget: Bool
        let widgetOrder: Int
        let displayOrder: Int
        let dailyGoal: Int?
        let showInCalendar: Bool
        let levelsData: Data?
        let successConditionData: Data?
        let rewardConfigData: Data?
        let dayAssignmentRaw: String?
        let storageStrategyRaw: String?
        let supportsReminders: Bool
        let smartReminderID: UUID?
        let defaultLookbackHours: Int
    }

    struct LogSpec {
        let id: UUID
        let trackerID: UUID
        let timestamp: Date
        let value: Int?
        let note: String?
        let trigger: String?
        let location: String?
        let syncedToHealthKit: Bool
    }

    static func uuid(_ s: String) -> UUID { UUID(uuidString: s)! }
    static func date(_ t: TimeInterval) -> Date { Date(timeIntervalSince1970: t) }

    static let noAlcID = uuid("11111111-1111-1111-1111-000000000001")
    static let waterID = uuid("11111111-1111-1111-1111-000000000002")
    static let yesNoID = uuid("11111111-1111-1111-1111-000000000003")
    static let inactiveID = uuid("11111111-1111-1111-1111-000000000004")

    static let trackers: [TrackerSpec] = [
        TrackerSpec(
            id: noAlcID, name: "NoAlc", icon: "🍷", type: "saboteur", trackingMode: "levels",
            createdAt: date(1_767_225_600), isActive: true,
            healthKitType: "HKQuantityTypeIdentifierNumberOfAlcoholicBeverages", saveToHealthKit: true,
            showInWidget: true, widgetOrder: 0, displayOrder: 0, dailyGoal: nil, showInCalendar: true,
            levelsData: Data(#"[{"id":0,"key":"steady","icon":"💧","label":"Steady","streakEffect":"success"},{"id":1,"key":"easy","icon":"✨","label":"Easy","streakEffect":"needsGrace"},{"id":2,"key":"wild","icon":"💥","label":"Wild","streakEffect":"needsGrace"}]"#.utf8),
            successConditionData: Data(#"{"levelMatches":{"_0":["steady"]}}"#.utf8),
            rewardConfigData: Data(#"{"earnEveryDays":7,"maxOnHand":3,"canHealGrace":true}"#.utf8),
            dayAssignmentRaw: "cutoff:18", storageStrategyRaw: "both",
            supportsReminders: true, smartReminderID: uuid("22222222-2222-2222-2222-000000000001"),
            defaultLookbackHours: 12),
        TrackerSpec(
            id: waterID, name: "Wasser", icon: "💧", type: "good", trackingMode: "counter",
            createdAt: date(1_767_312_000), isActive: true,
            healthKitType: "HKQuantityTypeIdentifierDietaryWater", saveToHealthKit: false,
            showInWidget: true, widgetOrder: 1, displayOrder: 1, dailyGoal: 8, showInCalendar: false,
            levelsData: nil, successConditionData: Data(#"{"meetsGoal":{}}"#.utf8), rewardConfigData: nil,
            dayAssignmentRaw: "timestamp", storageStrategyRaw: "local",
            supportsReminders: false, smartReminderID: nil, defaultLookbackHours: 24),
        TrackerSpec(
            id: yesNoID, name: "Dankbarkeit", icon: "🙏", type: "good", trackingMode: "yesNo",
            createdAt: date(1_767_398_400), isActive: true,
            healthKitType: nil, saveToHealthKit: false,
            showInWidget: false, widgetOrder: 999, displayOrder: 2, dailyGoal: nil, showInCalendar: true,
            levelsData: nil, successConditionData: nil, rewardConfigData: nil,
            dayAssignmentRaw: nil, storageStrategyRaw: nil,
            supportsReminders: false, smartReminderID: nil, defaultLookbackHours: 24),
        TrackerSpec(
            id: inactiveID, name: "Doomscrolling", icon: "📱", type: "saboteur", trackingMode: "awareness",
            createdAt: date(1_767_484_800), isActive: false,
            healthKitType: nil, saveToHealthKit: false,
            showInWidget: false, widgetOrder: 999, displayOrder: 3, dailyGoal: nil, showInCalendar: false,
            levelsData: nil, successConditionData: Data(#"{"logExists":{}}"#.utf8), rewardConfigData: nil,
            dayAssignmentRaw: "timestamp", storageStrategyRaw: "local",
            supportsReminders: false, smartReminderID: nil, defaultLookbackHours: 24),
    ]

    static let logs: [LogSpec] = [
        // NoAlc: Stufen-Werte, einer kurz vor Mitternacht (UTC 22:58)
        LogSpec(id: uuid("33333333-3333-3333-3333-000000000001"), trackerID: noAlcID,
                timestamp: date(1_767_571_200), value: 0, note: nil, trigger: nil, location: nil,
                syncedToHealthKit: true),
        LogSpec(id: uuid("33333333-3333-3333-3333-000000000002"), trackerID: noAlcID,
                timestamp: date(1_767_740_280), value: 4, note: "Geburtstag", trigger: "Feier",
                location: "Unterwegs", syncedToHealthKit: false),
        // Wasser: Zähler
        LogSpec(id: uuid("33333333-3333-3333-3333-000000000003"), trackerID: waterID,
                timestamp: date(1_767_603_600), value: 3, note: nil, trigger: nil, location: "Zuhause",
                syncedToHealthKit: false),
        LogSpec(id: uuid("33333333-3333-3333-3333-000000000004"), trackerID: waterID,
                timestamp: date(1_767_696_000), value: 8, note: nil, trigger: nil, location: "Arbeit",
                syncedToHealthKit: true),
        // Ja/Nein mit Notiz, value nil
        LogSpec(id: uuid("33333333-3333-3333-3333-000000000005"), trackerID: yesNoID,
                timestamp: date(1_767_826_740), value: nil, note: "Sonne am Morgen", trigger: nil,
                location: nil, syncedToHealthKit: false),
        // Inaktiver Tracker behält seinen Eintrag
        LogSpec(id: uuid("33333333-3333-3333-3333-000000000006"), trackerID: inactiveID,
                timestamp: date(1_767_430_000), value: nil, note: nil, trigger: "Langeweile",
                location: "Zuhause", syncedToHealthKit: false),
    ]
}

final class TrackerSchemaMigrationTests: XCTestCase {

    /// Schreibt den Altbestand aus dem heutigen, unversionierten Modell.
    /// Nur mit TRACKER_FIXTURE_GENERATE=<Zielordner>, sonst übersprungen.
    @MainActor
    func testGeneratorSchreibtFixture() throws {
        guard let target = ProcessInfo.processInfo.environment["TRACKER_FIXTURE_GENERATE"], !target.isEmpty else {
            throw XCTSkip("TRACKER_FIXTURE_GENERATE nicht gesetzt")
        }
        let dir = URL(fileURLWithPath: target, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let storeURL = dir.appendingPathComponent(TrackerFixtureV1.storeFileName)
        for suffix in ["", "-wal", "-shm"] {
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + suffix))
        }
        try autoreleasepool {
            let schema = Schema([Tracker.self, TrackerLog.self])
            let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(url: storeURL)])
            let context = ModelContext(container)
            var byID: [UUID: Tracker] = [:]
            for s in TrackerFixtureV1.trackers {
                let t = Tracker(
                    id: s.id, name: s.name, icon: s.icon,
                    type: TrackerType(rawValue: s.type)!, trackingMode: TrackingMode(rawValue: s.trackingMode)!,
                    createdAt: s.createdAt, isActive: s.isActive, healthKitType: s.healthKitType,
                    saveToHealthKit: s.saveToHealthKit, showInWidget: s.showInWidget, widgetOrder: s.widgetOrder,
                    displayOrder: s.displayOrder, dailyGoal: s.dailyGoal, showInCalendar: s.showInCalendar,
                    supportsReminders: s.supportsReminders, smartReminderID: s.smartReminderID,
                    defaultLookbackHours: s.defaultLookbackHours)
                t.levelsData = s.levelsData
                t.successConditionData = s.successConditionData
                t.rewardConfigData = s.rewardConfigData
                t.dayAssignmentRaw = s.dayAssignmentRaw
                t.storageStrategyRaw = s.storageStrategyRaw
                context.insert(t)
                byID[s.id] = t
            }
            for l in TrackerFixtureV1.logs {
                let log = TrackerLog(id: l.id, timestamp: l.timestamp, value: l.value, note: l.note,
                                     trigger: l.trigger, location: l.location,
                                     syncedToHealthKit: l.syncedToHealthKit, tracker: byID[l.trackerID])
                context.insert(log)
            }
            try context.save()
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: storeURL.path))
    }
}
