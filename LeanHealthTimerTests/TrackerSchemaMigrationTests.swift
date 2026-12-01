//
//  TrackerSchemaMigrationTests.swift
//  LeanHealthTimerTests
//
//  #63 Runde 63-1: Tracker-Datenbank versionieren.
//  Spec: DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md
//
//  Die eingecheckte Fixture (Fixtures/tracker-v1) wurde aus dem unveränderten,
//  unversionierten Modell erzeugt. Tests arbeiten nur auf Kopien davon.
//  Der Generator schreibt über `TrackerSchemaV1` allein und läuft nur mit
//  TRACKER_FIXTURE_GENERATE=<Zielordner>, sonst übersprungen.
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

    /// Schreibt den Altbestand über TrackerSchemaV1 allein.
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
            let schema = Schema(versionedSchema: TrackerSchemaV1.self)
            let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(url: storeURL)])
            let context = ModelContext(container)
            var byID: [UUID: TrackerSchemaV1.Tracker] = [:]
            for s in TrackerFixtureV1.trackers {
                let t = TrackerSchemaV1.Tracker(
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
                let log = TrackerSchemaV1.TrackerLog(id: l.id, timestamp: l.timestamp, value: l.value, note: l.note,
                                     trigger: l.trigger, location: l.location,
                                     syncedToHealthKit: l.syncedToHealthKit, tracker: byID[l.trackerID])
                context.insert(log)
            }
            try context.save()
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: storeURL.path))
    }

    // MARK: - Hilfen

    private var tempDirs: [URL] = []

    override func tearDown() {
        for d in tempDirs { try? FileManager.default.removeItem(at: d) }
        tempDirs = []
        super.tearDown()
    }

    private func makeTempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tracker-schema-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        tempDirs.append(dir)
        return dir
    }

    /// Kopiert die eingecheckte Fixture (samt -wal/-shm, falls vorhanden) in einen frischen Temp-Ordner.
    private func copyFixture(as fileName: String = TrackerFixtureV1.storeFileName) throws -> URL {
        let bundle = Bundle(for: TrackerSchemaMigrationTests.self)
        let src = try XCTUnwrap(bundle.url(forResource: "tracker-v1", withExtension: "store"),
                                "Fixture tracker-v1.store fehlt im Test-Bundle")
        let dest = try makeTempDir().appendingPathComponent(fileName)
        try FileManager.default.copyItem(at: src, to: dest)
        for suffix in ["-wal", "-shm"] {
            let extra = URL(fileURLWithPath: src.path + suffix)
            if FileManager.default.fileExists(atPath: extra.path) {
                try FileManager.default.copyItem(at: extra, to: URL(fileURLWithPath: dest.path + suffix))
            }
        }
        return dest
    }

    struct TrackerSnap: Equatable {
        var id: UUID, name: String, icon: String, type: String, trackingMode: String
        var createdAt: Date, isActive: Bool, healthKitType: String?, saveToHealthKit: Bool
        var showInWidget: Bool, widgetOrder: Int, displayOrder: Int, dailyGoal: Int?
        var showInCalendar: Bool, levelsData: Data?, successConditionData: Data?
        var rewardConfigData: Data?, dayAssignmentRaw: String?, storageStrategyRaw: String?
        var supportsReminders: Bool, smartReminderID: UUID?, defaultLookbackHours: Int
        var logIDs: Set<UUID>

        init(spec s: TrackerFixtureV1.TrackerSpec) {
            id = s.id; name = s.name; icon = s.icon; type = s.type; trackingMode = s.trackingMode
            createdAt = s.createdAt; isActive = s.isActive; healthKitType = s.healthKitType
            saveToHealthKit = s.saveToHealthKit; showInWidget = s.showInWidget
            widgetOrder = s.widgetOrder; displayOrder = s.displayOrder; dailyGoal = s.dailyGoal
            showInCalendar = s.showInCalendar; levelsData = s.levelsData
            successConditionData = s.successConditionData; rewardConfigData = s.rewardConfigData
            dayAssignmentRaw = s.dayAssignmentRaw; storageStrategyRaw = s.storageStrategyRaw
            supportsReminders = s.supportsReminders; smartReminderID = s.smartReminderID
            defaultLookbackHours = s.defaultLookbackHours
            logIDs = Set(TrackerFixtureV1.logs.filter { $0.trackerID == s.id }.map(\.id))
        }

        init(_ t: Tracker) {
            id = t.id; name = t.name; icon = t.icon; type = t.type.rawValue
            trackingMode = t.trackingMode.rawValue; createdAt = t.createdAt; isActive = t.isActive
            healthKitType = t.healthKitType; saveToHealthKit = t.saveToHealthKit
            showInWidget = t.showInWidget; widgetOrder = t.widgetOrder; displayOrder = t.displayOrder
            dailyGoal = t.dailyGoal; showInCalendar = t.showInCalendar; levelsData = t.levelsData
            successConditionData = t.successConditionData; rewardConfigData = t.rewardConfigData
            dayAssignmentRaw = t.dayAssignmentRaw; storageStrategyRaw = t.storageStrategyRaw
            supportsReminders = t.supportsReminders; smartReminderID = t.smartReminderID
            defaultLookbackHours = t.defaultLookbackHours
            logIDs = Set(t.logs.map(\.id))
        }

        init(_ t: TrackerSchemaV1.Tracker) {
            id = t.id; name = t.name; icon = t.icon; type = t.type.rawValue
            trackingMode = t.trackingMode.rawValue; createdAt = t.createdAt; isActive = t.isActive
            healthKitType = t.healthKitType; saveToHealthKit = t.saveToHealthKit
            showInWidget = t.showInWidget; widgetOrder = t.widgetOrder; displayOrder = t.displayOrder
            dailyGoal = t.dailyGoal; showInCalendar = t.showInCalendar; levelsData = t.levelsData
            successConditionData = t.successConditionData; rewardConfigData = t.rewardConfigData
            dayAssignmentRaw = t.dayAssignmentRaw; storageStrategyRaw = t.storageStrategyRaw
            supportsReminders = t.supportsReminders; smartReminderID = t.smartReminderID
            defaultLookbackHours = t.defaultLookbackHours
            logIDs = Set(t.logs.map(\.id))
        }
    }

    struct LogSnap: Equatable {
        var id: UUID, trackerID: UUID?, timestamp: Date, value: Int?
        var note: String?, trigger: String?, location: String?, syncedToHealthKit: Bool

        init(spec l: TrackerFixtureV1.LogSpec) {
            id = l.id; trackerID = l.trackerID; timestamp = l.timestamp; value = l.value
            note = l.note; trigger = l.trigger; location = l.location
            syncedToHealthKit = l.syncedToHealthKit
        }

        init(_ l: TrackerLog) {
            id = l.id; trackerID = l.tracker?.id; timestamp = l.timestamp; value = l.value
            note = l.note; trigger = l.trigger; location = l.location
            syncedToHealthKit = l.syncedToHealthKit
        }

        init(_ l: TrackerSchemaV1.TrackerLog) {
            id = l.id; trackerID = l.tracker?.id; timestamp = l.timestamp; value = l.value
            note = l.note; trigger = l.trigger; location = l.location
            syncedToHealthKit = l.syncedToHealthKit
        }
    }

    /// Vergleicht gelesene Tracker und Logs je ID mit der Fixture.
    private func assertMatchesFixture(trackers: [TrackerSnap], logs: [LogSnap],
                                      file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(trackers.count, TrackerFixtureV1.trackers.count, "Anzahl Tracker", file: file, line: line)
        XCTAssertEqual(logs.count, TrackerFixtureV1.logs.count, "Anzahl Einträge", file: file, line: line)
        for spec in TrackerFixtureV1.trackers {
            let got = trackers.first { $0.id == spec.id }
            XCTAssertEqual(got, TrackerSnap(spec: spec), "Tracker \(spec.name)", file: file, line: line)
        }
        for spec in TrackerFixtureV1.logs {
            let got = logs.first { $0.id == spec.id }
            XCTAssertEqual(got, LogSnap(spec: spec), "Eintrag \(spec.id)", file: file, line: line)
        }
    }

    @MainActor
    private func readV2(_ container: ModelContainer) throws -> (trackers: [Tracker], logs: [TrackerLog]) {
        let context = ModelContext(container)
        return (try context.fetch(FetchDescriptor<Tracker>()), try context.fetch(FetchDescriptor<TrackerLog>()))
    }

    // MARK: - Tests

    /// Verhalten: Hennings Altbestand öffnet mit V2 + Plan und bleibt in jedem Feld unverändert.
    @MainActor
    func testAltbestandOeffnetMitV2UndBleibtVollstaendig() throws {
        let url = try copyFixture()
        let container = try TrackerStore.makeContainer(configuration: ModelConfiguration(url: url))
        let (trackers, logs) = try readV2(container)
        assertMatchesFixture(trackers: trackers.map(TrackerSnap.init), logs: logs.map(LogSnap.init))
        XCTAssertTrue(trackers.allSatisfy { $0.challengeItemId == nil }, "challengeItemId muss bei Altbestand nil sein")
    }

    /// Verhalten: Ein gesetztes challengeItemId bleibt nach Schließen und Neuöffnen erhalten.
    @MainActor
    func testChallengeItemIdUeberlebtNeuoeffnung() throws {
        let url = try copyFixture()
        try autoreleasepool {
            let container = try TrackerStore.makeContainer(configuration: ModelConfiguration(url: url))
            let context = ModelContext(container)
            let all = try context.fetch(FetchDescriptor<Tracker>())
            let noAlc = try XCTUnwrap(all.first { $0.id == TrackerFixtureV1.noAlcID })
            noAlc.challengeItemId = "claude.test-challenge"
            try context.save()
        }
        let reopened = try TrackerStore.makeContainer(configuration: ModelConfiguration(url: url))
        let (trackers, logs) = try readV2(reopened)
        XCTAssertEqual(trackers.count, 4)
        XCTAssertEqual(logs.count, 6)
        for t in trackers {
            if t.id == TrackerFixtureV1.noAlcID {
                XCTAssertEqual(t.challengeItemId, "claude.test-challenge")
            } else {
                XCTAssertNil(t.challengeItemId, "\(t.name) darf kein challengeItemId haben")
            }
        }
    }

    /// Verhalten: V1 allein trifft den echten Altbestand (Beweis, dass V1 dem ausgelieferten Modell entspricht).
    @MainActor
    func testFixtureOeffnetMitV1Allein() throws {
        let url = try copyFixture()
        let container = try ModelContainer(for: Schema(versionedSchema: TrackerSchemaV1.self),
                                           configurations: [ModelConfiguration(url: url)])
        let context = ModelContext(container)
        let trackers = try context.fetch(FetchDescriptor<TrackerSchemaV1.Tracker>())
        let logs = try context.fetch(FetchDescriptor<TrackerSchemaV1.TrackerLog>())
        assertMatchesFixture(trackers: trackers.map(TrackerSnap.init), logs: logs.map(LogSnap.init))
    }

    /// Verhalten: Alle drei Wege der App bauen ihren Container über dieselbe Funktion.
    @MainActor
    func testContainerFunktionAlleWege() throws {
        // (a) uitest-disk-store: Datei-Kopie
        let fileURL = try copyFixture()
        let a = try TrackerStore.makeContainer(configuration: ModelConfiguration(url: fileURL))
        let (aTrackers, aLogs) = try readV2(a)
        assertMatchesFixture(trackers: aTrackers.map(TrackerSnap.init), logs: aLogs.map(LogSnap.init))

        // (b) Standard-Weg: benannte Konfiguration auf eigener Temp-URL
        let namedURL = try copyFixture(as: "Standard.store")
        let b = try TrackerStore.makeContainer(configuration: ModelConfiguration("Standard", url: namedURL))
        XCTAssertEqual(try readV2(b).trackers.count, 4)

        // (c) Speicher
        let c = try TrackerStore.makeContainer(configuration: ModelConfiguration(isStoredInMemoryOnly: true))
        XCTAssertEqual(try readV2(c).trackers.count, 0)
    }

    /// Verhalten: Neuinstallation (kein Store) funktioniert; Tracker mit Eintrag überlebt Neuöffnung.
    @MainActor
    func testFrischesStoreMitV2() throws {
        let url = try makeTempDir().appendingPathComponent("fresh.store")
        let trackerID = UUID()
        let logID = UUID()
        try autoreleasepool {
            let container = try TrackerStore.makeContainer(configuration: ModelConfiguration(url: url))
            let context = ModelContext(container)
            let t = Tracker(id: trackerID, name: "Frisch", icon: "🌱", type: .good, trackingMode: .counter)
            context.insert(t)
            context.insert(TrackerLog(id: logID, timestamp: Date(timeIntervalSince1970: 1_767_225_600),
                                      value: 2, tracker: t))
            try context.save()
        }
        let reopened = try TrackerStore.makeContainer(configuration: ModelConfiguration(url: url))
        let (trackers, logs) = try readV2(reopened)
        XCTAssertEqual(trackers.map(\.id), [trackerID])
        XCTAssertEqual(trackers.first?.name, "Frisch")
        XCTAssertEqual(logs.map(\.id), [logID])
        XCTAssertEqual(logs.first?.tracker?.id, trackerID)
        XCTAssertEqual(logs.first?.value, 2)
        XCTAssertNil(trackers.first?.challengeItemId)
    }

    /// Verhalten: V1 = 1.0.0, V2 = 2.0.0, gleiche Entitäten, V2 nur um challengeItemId (#63) und claudeOriginData (#65) reicher.
    func testSchemaVersionenUndFelder() throws {
        XCTAssertEqual(TrackerSchemaV1.versionIdentifier, Schema.Version(1, 0, 0))
        XCTAssertEqual(TrackerSchemaV2.versionIdentifier, Schema.Version(2, 0, 0))
        let v1 = Schema(versionedSchema: TrackerSchemaV1.self)
        let v2 = Schema(versionedSchema: TrackerSchemaV2.self)
        XCTAssertEqual(Set(v1.entities.map(\.name)), ["Tracker", "TrackerLog"])
        XCTAssertEqual(Set(v2.entities.map(\.name)), ["Tracker", "TrackerLog"])
        let p1 = Set(try XCTUnwrap(v1.entities.first { $0.name == "Tracker" }).properties.map(\.name))
        let p2 = Set(try XCTUnwrap(v2.entities.first { $0.name == "Tracker" }).properties.map(\.name))
        XCTAssertEqual(p2, p1.union(["challengeItemId", "claudeOriginData"]))
        XCTAssertFalse(p1.contains("challengeItemId"))
        XCTAssertFalse(p1.contains("claudeOriginData"))
    }
}
