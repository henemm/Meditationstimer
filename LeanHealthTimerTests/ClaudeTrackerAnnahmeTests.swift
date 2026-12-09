//
//  ClaudeTrackerAnnahmeTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #65 Runde 1 (Schnitt 1a): Lieferart `tracker` annehmen, Revision, Ruecknahme = Herkunft loesen.
//  Spec: docs/specs/features/feature-65-gewohnheiten-von-claude.md (AC-1 bis AC-10).
//
//  VERTRAG FUER DEN DEVELOPER (vom QA-Writer festgelegt, soweit die Spec es offen laesst):
//
//  1. Gateway mit einspritzbarem Speicherfehler (AC-6):
//       ClaudeTrackerGateway(context: ModelContext, save: @escaping (ModelContext) throws -> Void = { try $0.save() })
//     Der Gateway ruft zum Speichern ausschliesslich `save(context)` auf. Wirft der Block, macht der Gateway
//     `context.rollback()`, `ClaudeStore.apply` liefert `.rejected(code: "TRACKER_SAVE_FAILED", ...)` und schreibt
//     nichts in UserDefaults (auch nicht das Log). Der Gateway darf @MainActor sein; die Tests laufen auf dem Hauptakteur.
//  2. `ClaudeStore.apply(_:in:lastSnapshotAt:now:center:trackerGateway:)` mit `trackerGateway: ClaudeTrackerGateway? = nil`
//     als letztem Parameter (Vorgabewert nil, bestehende Aufrufer bleiben gueltig).
//  3. Lesemodell `ClaudeTracker` (Felder wie in der Spec, Festlegung 1) mit `type`/`mode`; die Tests vergleichen diese
//     ueber `String(describing:)` mit dem Rohwert der Lieferung ("good", "saboteur", "counter", "yesNo", ...), egal ob
//     String oder Enum. `levels: [Level]?` mit `name`, `icon`, `effect`; `joker` mit `earnEveryDays`, `maxOnHand`.
//  4. Reine Typen im Kern: `ClaudeTrackerSnapshot(itemId:revision:packageId:)`, `ClaudeTrackerOp.upsert(_, origin:)` /
//     `.release(itemId:)`, `ClaudeApplyState(... , trackers:, trackerOps:)` (beide mit Vorgabewert `[]`, am Ende).
//  5. `Tracker.claudeOrigin: ClaudeOrigin?` (berechnet aus `claudeOriginData: Data?`).
//
//  Offene Abweichung zur Spec (im Bericht genannt): AC-6 sagt "claudeState unveraendert", Festlegung 8.4 sagt
//  "bei rejected nur das Log in claudeState". Dieser Test haelt fuer eine Ablehnung (nicht Speicherfehler) fest:
//  Listen unveraendert, `claudeState` darf nur ein Log-Eintrag `rejected` dazubekommen; beim Speicherfehler
//  bleibt auch `claudeState` unberuehrt.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ClaudeTrackerAnnahmeTests: XCTestCase {

    private typealias Json = [String: Any]

    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let listKeys = ["workoutProgramSets", "atemPresets", "smartReminders"]
    private let stateKey = "claudeState"
    private var suiteNames: [String] = []

    private struct SaveBoom: Error {}

    // MARK: - Umgebung

    private struct Env {
        let container: ModelContainer
        let context: ModelContext
        let defaults: UserDefaults
        let gateway: ClaudeTrackerGateway
    }

    private func makeDefaults() -> UserDefaults {
        let name = "ClaudeTrackerAnnahmeTests.\(UUID().uuidString)"
        suiteNames.append(name)
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return defaults
    }

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(for: Schema([Tracker.self, TrackerLog.self]),
                           configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    }

    private func makeEnv() throws -> Env {
        let container = try makeContainer()
        let context = ModelContext(container)
        return Env(container: container, context: context, defaults: makeDefaults(),
                   gateway: ClaudeTrackerGateway(context: context))
    }

    // MARK: - Hilfen Lieferungen

    private func sampleItem(_ file: String, sourceFile: StaticString = #filePath) throws -> Json {
        let dir = URL(fileURLWithPath: "\(sourceFile)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid").standardized
        let data = try Data(contentsOf: dir.appendingPathComponent(file))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json)
        let delivery = try XCTUnwrap(root["delivery"] as? Json)
        let items = try XCTUnwrap(delivery["items"] as? [Json])
        return try XCTUnwrap(items.first)
    }

    private func sampleItems(_ file: String, sourceFile: StaticString = #filePath) throws -> [Json] {
        let dir = URL(fileURLWithPath: "\(sourceFile)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid").standardized
        let data = try Data(contentsOf: dir.appendingPathComponent(file))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json)
        let delivery = try XCTUnwrap(root["delivery"] as? Json)
        return try XCTUnwrap(delivery["items"] as? [Json])
    }

    private func sampleDelivery(_ file: String, sourceFile: StaticString = #filePath) throws -> (ClaudeDelivery, Json) {
        let dir = URL(fileURLWithPath: "\(sourceFile)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid").standardized
        let data = try Data(contentsOf: dir.appendingPathComponent(file))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json)
        let delivery = try XCTUnwrap(root["delivery"] as? Json)
        let items = try XCTUnwrap(delivery["items"] as? [Json])
        let read = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: delivery))
        return (read, try XCTUnwrap(items.first))
    }

    private func trackerItem(_ id: String = "claude.wasser-aaaaaa", rev: Int = 1, name: String = "Wasser",
                             symbol: String = "💧", type: String = "good", mode: String = "counter",
                             dailyGoal: Int? = 6) -> Json {
        var j: Json = ["kind": "tracker", "itemId": id, "revision": rev, "name": name, "symbol": symbol,
                       "type": type, "mode": mode]
        if let dailyGoal { j["dailyGoal"] = dailyGoal }
        return j
    }

    private func reminderItem(_ id: String) -> Json {
        ["kind": "reminder", "itemId": id, "revision": 1, "title": "Rücken A",
         "message": "Zeit für Rücken A.", "time": "18:00", "weekdays": ["monday", "thursday"],
         "lookbackHours": 12, "target": ["type": "meditation"]]
    }

    private func rawDelivery(_ id: String, items: [Json], package: (String, String)? = nil) -> Data {
        var json: Json = ["format": "hhhaven.delivery/1", "deliveryId": id, "source": "claude",
                          "createdAt": "2026-11-13T10:15:00Z", "why": "Weil es passt.", "items": items]
        if let package { json["package"] = ["packageId": package.0, "name": package.1] }
        return try! JSONSerialization.data(withJSONObject: json)
    }

    private func delivery(_ id: String, items: [Json], package: (String, String)? = nil) throws -> ClaudeDelivery {
        try ClaudeDelivery.read(rawDelivery(id, items: items, package: package))
    }

    private func withdrawal(item: String? = nil, package: String? = nil) -> Json {
        var j: Json = ["kind": "withdrawal"]
        if let item { j["itemId"] = item }
        if let package { j["packageId"] = package }
        return j
    }

    @discardableResult
    private func run(_ d: ClaudeDelivery, _ env: Env, gateway: ClaudeTrackerGateway?? = .none) -> ClaudeApplyResult {
        let used: ClaudeTrackerGateway? = gateway ?? env.gateway
        return ClaudeStore.apply(d, in: env.defaults, lastSnapshotAt: nil, now: now, center: NotificationCenter(),
                                 trackerGateway: used)
    }

    private func trackers(_ env: Env) throws -> [Tracker] {
        try env.context.fetch(FetchDescriptor<Tracker>(sortBy: [SortDescriptor(\.createdAt)]))
    }

    private func onlyTracker(_ env: Env, file: StaticString = #filePath, line: UInt = #line) throws -> Tracker {
        let all = try trackers(env)
        XCTAssertEqual(all.count, 1, "genau ein Tracker erwartet", file: file, line: line)
        return try XCTUnwrap(all.first, file: file, line: line)
    }

    private func snapshotOfDefaults(_ defaults: UserDefaults) -> [String: Data?] {
        var result: [String: Data?] = [:]
        for key in listKeys + [stateKey] { result[key] = defaults.data(forKey: key) }
        return result
    }

    private func rejection(_ result: ClaudeApplyResult) -> String? {
        if case .rejected(let code, _) = result { return code }
        return nil
    }

    private func assertCannotRead(_ data: Data, _ ctx: String, file: StaticString = #filePath, line: UInt = #line) {
        do {
            _ = try ClaudeDelivery.read(data)
            XCTFail("\(ctx): haette APP_CANNOT_READ liefern muessen", file: file, line: line)
        } catch {
            XCTAssertEqual(error.code, "APP_CANNOT_READ", ctx, file: file, line: line)
        }
    }

    // MARK: - AC-1 Leser

    /// Verhalten (AC-1): Jeder der fuenf Modi wird als `.tracker` mit allen Feldern gelesen.
    func testReadTrackerAllModes() throws {
        var levels: Json = trackerItem("claude.stufen-aaaaaa", name: "Abend", symbol: "🌙", type: "saboteur", mode: "levels",
                                       dailyGoal: nil)
        levels["levels"] = [["name": "Ruhig", "icon": "✅", "effect": "success"],
                            ["name": "Unruhig", "icon": "⚠️", "effect": "needsGrace"]]
        levels["joker"] = ["earnEveryDays": 7, "maxOnHand": 3]
        levels["dayStartHour"] = 4
        let cases: [(Json, String, String)] = [
            (trackerItem("claude.a-aaaaaa", mode: "counter", dailyGoal: 6), "good", "counter"),
            (trackerItem("claude.b-aaaaaa", mode: "yesNo", dailyGoal: nil), "good", "yesNo"),
            (trackerItem("claude.c-aaaaaa", type: "saboteur", mode: "awareness", dailyGoal: nil), "saboteur", "awareness"),
            (trackerItem("claude.d-aaaaaa", type: "saboteur", mode: "avoidance", dailyGoal: nil), "saboteur", "avoidance"),
            (levels, "saboteur", "levels"),
        ]
        for (item, type, mode) in cases {
            let id = item["itemId"] as! String
            let d = try delivery("read-\(id)", items: [item])
            guard case .tracker(let t) = try XCTUnwrap(d.items.first, id) else {
                return XCTFail("\(id): erwartet .tracker, war \(d.items[0])")
            }
            XCTAssertEqual(t.itemId, id)
            XCTAssertEqual(t.revision, 1)
            XCTAssertEqual(t.name, item["name"] as? String, id)
            XCTAssertEqual(t.symbol, item["symbol"] as? String, id)
            XCTAssertEqual(String(describing: t.type), type, id)
            XCTAssertEqual(String(describing: t.mode), mode, id)
            XCTAssertEqual(t.dailyGoal, item["dailyGoal"] as? Int, id)
            if mode == "levels" {
                XCTAssertEqual(t.levels?.map(\.name), ["Ruhig", "Unruhig"])
                XCTAssertEqual(t.levels?.map(\.icon), ["✅", "⚠️"])
                XCTAssertEqual(t.levels?.map { String(describing: $0.effect) }, ["success", "needsGrace"])
                XCTAssertEqual(t.joker?.earnEveryDays, 7)
                XCTAssertEqual(t.joker?.maxOnHand, 3)
                XCTAssertEqual(t.dayStartHour, 4)
            } else {
                XCTAssertNil(t.levels, id)
                XCTAssertNil(t.joker, id)
                XCTAssertNil(t.dayStartHour, id)
            }
        }
    }

    /// Verhalten (AC-1): Unbekannter Typ, falsche Typ-/Modus-Paarung, fehlender Name, Stufenmodus ohne Stufen -> APP_CANNOT_READ.
    func testReadTrackerInvalidIsRejected() throws {
        var noName = trackerItem()
        noName.removeValue(forKey: "name")
        var levelsWithoutLevels = trackerItem(type: "saboteur", mode: "levels", dailyGoal: nil)
        levelsWithoutLevels["levels"] = []
        let broken: [(String, Json)] = [
            ("unbekannter Typ", trackerItem(type: "neutral")),
            ("good + awareness", trackerItem(type: "good", mode: "awareness", dailyGoal: nil)),
            ("saboteur + counter", trackerItem(type: "saboteur", mode: "counter")),
            ("fehlender Name", noName),
            ("levels ohne levels-Feld", trackerItem(type: "saboteur", mode: "levels", dailyGoal: nil)),
            ("levels mit leerer Liste", levelsWithoutLevels),
        ]
        for (ctx, item) in broken {
            assertCannotRead(rawDelivery("bad-\(ctx.hashValue)", items: [item]), ctx)
        }
    }

    /// Verhalten (AC-1, #63-2; S8 AC-4): Eine einstufige Impuls-Challenge und der Stufenplan werden beide gelesen
    /// (der Stufenplan lieferte vor S8 KIND_NOT_SUPPORTED).
    func testChallengeSingleStageAndStagePlanAreRead() throws {
        let single = try ClaudeDelivery.read(rawDelivery("challenge-1", items: [try sampleItem("challenge-one-day.json")]))
        guard case .challenge = try XCTUnwrap(single.items.first) else {
            return XCTFail("einstufige challenge haette gelesen werden muessen")
        }
        let plan = try XCTUnwrap(try sampleItems("challenge-stages-plan.json").first { $0["kind"] as? String == "challenge" })
        let read = try ClaudeDelivery.read(rawDelivery("challenge-2", items: [plan]))
        guard case .challenge = try XCTUnwrap(read.items.first) else {
            return XCTFail("Stufenplan haette gelesen werden muessen")
        }
    }

    // MARK: - AC-2 Beispiel-Lieferungen

    /// Verhalten (AC-2): Alle fuenf Vertrags-Beispiele werden angenommen, es entsteht genau ein Tracker mit den Werten der Datei.
    func testAllFiveExampleDeliveriesAreApplied() throws {
        let files = ["tracker-counter.json", "tracker-yesno.json", "tracker-awareness.json",
                     "tracker-levels-full.json", "tracker-goal-bounds.json"]
        for file in files {
            let env = try makeEnv()
            let (d, _) = try sampleDelivery(file)
            let rawItems = try sampleItems(file).filter { $0["kind"] as? String == "tracker" }
            XCTAssertEqual(run(d, env), .applied, file)
            let all = try trackers(env)
            XCTAssertEqual(all.count, rawItems.count, "\(file): je tracker-Element genau eine Gewohnheit")
            for raw in rawItems {
                let id = raw["itemId"] as? String
                let ctx = "\(file) \(id ?? "?")"
                let t = try XCTUnwrap(all.first { $0.claudeOrigin?.itemId == id }, ctx)
                XCTAssertEqual(t.name, raw["name"] as? String, ctx)
                XCTAssertEqual(t.icon, raw["symbol"] as? String, ctx)
                XCTAssertEqual(t.type.rawValue, raw["type"] as? String, ctx)
                XCTAssertEqual(t.trackingMode.rawValue, raw["mode"] as? String, ctx)
                XCTAssertEqual(t.dailyGoal, raw["dailyGoal"] as? Int, ctx)
                XCTAssertEqual(t.levels?.count, (raw["levels"] as? [Json])?.count, ctx)
                XCTAssertEqual(t.claudeOrigin?.revision, 1, ctx)
            }
        }
    }

    // MARK: - AC-3 Abbildung

    /// Verhalten (AC-3): Stufen-Gewohnheit wird abgebildet wie im Sheet "Eigener Tracker".
    func testLevelsTrackerMappedLikeCustomSheet() throws {
        let env = try makeEnv()
        let (d, raw) = try sampleDelivery("tracker-levels-full.json")
        XCTAssertEqual(run(d, env), .applied)
        let t = try onlyTracker(env)
        XCTAssertEqual(t.type, .saboteur)
        XCTAssertEqual(t.trackingMode, .levels)
        let levels = try XCTUnwrap(t.levels)
        let rawLevels = try XCTUnwrap(raw["levels"] as? [Json])
        XCTAssertEqual(levels.count, 5)
        XCTAssertEqual(levels.map(\.id), [0, 1, 2, 3, 4])
        for (i, level) in levels.enumerated() {
            let name = try XCTUnwrap(rawLevels[i]["name"] as? String)
            XCTAssertEqual(level.key, name.lowercased().replacingOccurrences(of: " ", with: "_"))
            XCTAssertEqual(level.labelKey, name)
            XCTAssertEqual(level.icon, rawLevels[i]["icon"] as? String)
            XCTAssertEqual(level.streakEffect.rawValue, rawLevels[i]["effect"] as? String)
        }
        XCTAssertEqual(t.rewardConfig, RewardConfig(earnEveryDays: 30, maxOnHand: 10, canHealGrace: true))
        XCTAssertEqual(t.dayAssignmentRaw, "cutoffHour:23")
        XCTAssertNil(t.healthKitType)
        XCTAssertFalse(t.showInCalendar)
        XCTAssertTrue(t.isActive)
    }

    /// Verhalten (AC-3): Zaehler hat Tagesziel, aber keine Stufen, keinen Joker, keinen Tageswechsel.
    func testCounterTrackerHasDailyGoalOnly() throws {
        let env = try makeEnv()
        let (d, raw) = try sampleDelivery("tracker-counter.json")
        XCTAssertEqual(run(d, env), .applied)
        let t = try onlyTracker(env)
        XCTAssertEqual(t.dailyGoal, raw["dailyGoal"] as? Int)
        XCTAssertNotNil(t.dailyGoal)
        XCTAssertNil(t.levels)
        XCTAssertNil(t.rewardConfig)
        XCTAssertNil(t.dayAssignmentRaw)
        XCTAssertNil(t.healthKitType)
        XCTAssertFalse(t.showInCalendar)
        XCTAssertTrue(t.isActive)
    }

    // MARK: - AC-4 Doppellieferung

    /// Verhalten (AC-4): Dieselbe Lieferung (gleiche deliveryId) zweimal legt nur einen Tracker an.
    func testSameDeliveryTwiceCreatesOneTracker() throws {
        let env = try makeEnv()
        let d = try delivery("dup-1", items: [trackerItem()])
        let first = run(d, env)
        XCTAssertEqual(first, .applied)
        XCTAssertEqual(run(d, env), first, "bekannte deliveryId liefert das alte Ergebnis")
        XCTAssertEqual(try trackers(env).count, 1)
    }

    /// Verhalten (AC-4): Gleiche itemId und gleiche Revision in einer neuen Lieferung: keine Wirkung, kein zweiter Tracker.
    func testSameItemIdSameRevisionNoSecondTracker() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try delivery("dup-a", items: [trackerItem()]), env), .applied)
        XCTAssertEqual(run(try delivery("dup-b", items: [trackerItem()]), env), .noEffect)
        XCTAssertEqual(try trackers(env).count, 1)
    }

    /// Verhalten (AC-4): Zwei Elemente mit gleicher itemId in einer Lieferung ergeben genau einen Tracker.
    func testSameItemIdTwiceInOneDeliveryCreatesOne() throws {
        let env = try makeEnv()
        let d = try delivery("dup-c", items: [trackerItem(), trackerItem()])
        XCTAssertEqual(run(d, env), .applied)
        XCTAssertEqual(try trackers(env).count, 1)
    }

    // MARK: - AC-5 Revision

    /// Verhalten (AC-5): Hoehere Revision aendert Name, Symbol, Tagesziel; Typ, Modus und Eintraege bleiben.
    func testHigherRevisionUpdatesNameSymbolGoalOnly() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try delivery("rev-1", items: [trackerItem(rev: 1)]), env), .applied)
        let t = try onlyTracker(env)
        let log = TrackerLog(timestamp: now, value: 2)
        env.context.insert(log)
        log.tracker = t
        try env.context.save()

        // Zur Probe auch Modus geaendert (counter -> yesNo): bleibt unveraendert.
        let changed = trackerItem(rev: 2, name: "Wasser neu", symbol: "🥤", type: "good", mode: "yesNo", dailyGoal: 8)
        XCTAssertEqual(run(try delivery("rev-2", items: [changed]), env), .applied)

        let after = try onlyTracker(env)
        XCTAssertEqual(after.name, "Wasser neu")
        XCTAssertEqual(after.icon, "🥤")
        XCTAssertEqual(after.dailyGoal, 8)
        XCTAssertEqual(after.type, .good)
        XCTAssertEqual(after.trackingMode, .counter, "Modus bleibt")
        XCTAssertEqual(after.claudeOrigin?.revision, 2)
        XCTAssertEqual(after.logs.count, 1, "Eintrag bleibt")
        XCTAssertEqual(try env.context.fetch(FetchDescriptor<TrackerLog>()).count, 1)
    }

    /// Verhalten (AC-5): Gleiche oder aeltere Revision aendert nichts.
    func testOlderOrEqualRevisionHasNoEffect() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try delivery("rev-a", items: [trackerItem(rev: 2, name: "Zwei")]), env), .applied)
        XCTAssertEqual(run(try delivery("rev-b", items: [trackerItem(rev: 2, name: "Gleich")]), env), .noEffect)
        XCTAssertEqual(run(try delivery("rev-c", items: [trackerItem(rev: 1, name: "Alt")]), env), .noEffect)
        let t = try onlyTracker(env)
        XCTAssertEqual(t.name, "Zwei")
        XCTAssertEqual(t.claudeOrigin?.revision, 2)
    }

    // MARK: - AC-6 Ablehnung schreibt nichts

    /// Verhalten (AC-6): Wird ein anderes Element der Lieferung abgelehnt, entsteht kein Tracker und die Listen bleiben gleich.
    func testRejectedDeliveryWritesNothing() throws {
        let env = try makeEnv()
        // Ausgangszustand mit echten Listen: erst eine gueltige Lieferung (Erinnerung), damit alle Schluessel belegt sind.
        XCTAssertEqual(run(try delivery("seed", items: [reminderItem("claude.seed-aaaaaa")]), env), .applied)
        let before = snapshotOfDefaults(env.defaults)
        let beforeState = try storedState(env.defaults)

        let bad: Json = ["kind": "exercise", "itemId": "claude.ex-aaaaaa", "revision": 1, "name": "Vierfuessler",
                         "category": "unbekannt", "effect": "Rumpf", "instructions": "Langsam"]
        let result = run(try delivery("rejected-1", items: [trackerItem(), bad]), env)
        XCTAssertNotNil(rejection(result), "Lieferung muss abgelehnt werden, war \(result)")

        XCTAssertEqual(try trackers(env).count, 0, "kein neuer Tracker")
        let after = snapshotOfDefaults(env.defaults)
        for key in listKeys { XCTAssertEqual(after[key]!, before[key]!, "\(key) unveraendert") }
        let afterState = try storedState(env.defaults)
        XCTAssertEqual(afterState.exercises, beforeState.exercises)
        XCTAssertFalse(afterState.log.contains { $0.result == .applied && $0.deliveryId == "rejected-1" })
    }

    /// Verhalten (AC-6): Schlaegt `save()` fehl, wird zurueckgerollt, abgelehnt und nichts in UserDefaults geschrieben;
    /// eine spaetere Lieferung derselben deliveryId wird neu versucht und gelingt.
    func testSaveFailureRollsBackAndRejects() throws {
        let env = try makeEnv()
        let failing = ClaudeTrackerGateway(context: env.context, save: { _ in throw SaveBoom() })
        let d = try delivery("save-fail", items: [trackerItem()])

        let result = run(d, env, gateway: .some(failing))
        XCTAssertEqual(rejection(result), "TRACKER_SAVE_FAILED")
        XCTAssertEqual(try trackers(env).count, 0, "kein Tracker nach Rollback")
        XCTAssertFalse(env.context.hasChanges, "kein halber Zustand im Kontext")
        for key in listKeys + [stateKey] {
            XCTAssertNil(env.defaults.object(forKey: key), "\(key) darf nicht geschrieben sein")
        }

        XCTAssertEqual(run(d, env), .applied, "Wiederholung derselben deliveryId wird neu versucht")
        XCTAssertEqual(try trackers(env).count, 1)
    }

    /// Verhalten (AC-6): Ohne Gateway wird eine tracker-Lieferung mit TRACKER_STORE_UNAVAILABLE abgelehnt, ohne Schreiben.
    func testTrackerWithoutGatewayRejected() throws {
        let env = try makeEnv()
        let d = try delivery("no-gateway", items: [trackerItem()])
        let result = run(d, env, gateway: .some(nil))
        XCTAssertEqual(rejection(result), "TRACKER_STORE_UNAVAILABLE")
        XCTAssertEqual(try trackers(env).count, 0)
        for key in listKeys {
            XCTAssertNil(env.defaults.object(forKey: key), "\(key) darf nicht geschrieben sein")
        }
    }

    private func storedState(_ defaults: UserDefaults) throws -> ClaudeStoredState {
        let data = try XCTUnwrap(defaults.data(forKey: stateKey), "claudeState fehlt")
        return try JSONDecoder().decode(ClaudeStoredState.self, from: data)
    }

    // MARK: - AC-7 Paket-Ruecknahme

    private func storedReminders(_ defaults: UserDefaults) throws -> [SmartReminder] {
        guard let data = defaults.data(forKey: "smartReminders") else { return [] }
        return try JSONDecoder().decode([SmartReminder].self, from: data)
    }

    /// Verhalten (AC-7): Eine Paket-Ruecknahme entfernt die Erinnerung und loest die Herkunft des Trackers.
    func testPackageWithdrawalHitsReminderAndTracker() throws {
        let env = try makeEnv()
        let pkg = ("claude.paket-aaaaaa", "Paket")
        let items = [reminderItem("claude.rem-aaaaaa"), trackerItem()]
        XCTAssertEqual(run(try delivery("pkg-1", items: items, package: pkg), env), .applied)
        XCTAssertEqual(try storedReminders(env.defaults).filter { $0.claude != nil }.count, 1)
        XCTAssertNotNil(try onlyTracker(env).claudeOrigin)

        XCTAssertEqual(run(try delivery("pkg-w1", items: [withdrawal(package: pkg.0)]), env), .applied)
        XCTAssertTrue(try storedReminders(env.defaults).filter { $0.claude != nil }.isEmpty, "Erinnerung entfernt")
        XCTAssertNil(try onlyTracker(env).claudeOrigin, "Herkunft geloest")

        XCTAssertEqual(run(try delivery("pkg-w2", items: [withdrawal(package: pkg.0)]), env), .noEffect)
    }

    /// Verhalten (AC-7): Trifft eine Ruecknahme nur einen Tracker, ist sie `.applied`; unbekannte itemId ist `.noEffect`.
    func testWithdrawalOnlyTrackerIsApplied() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try delivery("w-1", items: [trackerItem()]), env), .applied)
        XCTAssertEqual(run(try delivery("w-unknown", items: [withdrawal(item: "claude.gibtsnicht-zzzzzz")]), env), .noEffect)
        XCTAssertNotNil(try onlyTracker(env).claudeOrigin, "unbekannte itemId aendert nichts")
        XCTAssertEqual(run(try delivery("w-2", items: [withdrawal(item: "claude.wasser-aaaaaa")]), env), .applied)
        XCTAssertNil(try onlyTracker(env).claudeOrigin)
        XCTAssertEqual(run(try delivery("w-3", items: [withdrawal(item: "claude.wasser-aaaaaa")]), env), .noEffect)
    }

    // MARK: - AC-8 Ruecknahme behaelt Eintraege

    /// Verhalten (AC-8): Nach der Ruecknahme bleibt der Tracker aktiv, alle drei Eintraege sind da.
    func testWithdrawalKeepsAllLogsAndTracker() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try delivery("keep-1", items: [trackerItem()]), env), .applied)
        let t = try onlyTracker(env)
        for i in 0..<3 {
            let log = TrackerLog(timestamp: now.addingTimeInterval(Double(i) * 3600), value: i + 1)
            env.context.insert(log)
            log.tracker = t
        }
        try env.context.save()
        let logIds = Set(try env.context.fetch(FetchDescriptor<TrackerLog>()).map(\.id))
        XCTAssertEqual(logIds.count, 3)

        XCTAssertEqual(run(try delivery("keep-w", items: [withdrawal(item: "claude.wasser-aaaaaa")]), env), .applied)

        let active = try env.context.fetch(FetchDescriptor<Tracker>(predicate: #Predicate { $0.isActive }))
        XCTAssertEqual(active.count, 1, "Tracker erscheint weiter in der Liste")
        let kept = try XCTUnwrap(active.first)
        XCTAssertNil(kept.claudeOrigin)
        XCTAssertEqual(kept.logs.count, 3)
        XCTAssertEqual(Set(try env.context.fetch(FetchDescriptor<TrackerLog>()).map(\.id)), logIds)
    }

    /// Verhalten (AC-8): Erneute Lieferung derselben itemId nach der Ruecknahme legt einen neuen Tracker an, der alte bleibt.
    func testRedeliveryAfterWithdrawalCreatesNewTrackerKeepsOld() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try delivery("re-1", items: [trackerItem(name: "Alt")]), env), .applied)
        let old = try onlyTracker(env)
        let oldId = old.id
        let log = TrackerLog(timestamp: now, value: 1)
        env.context.insert(log)
        log.tracker = old
        try env.context.save()
        XCTAssertEqual(run(try delivery("re-w", items: [withdrawal(item: "claude.wasser-aaaaaa")]), env), .applied)

        XCTAssertEqual(run(try delivery("re-3", items: [trackerItem(rev: 3, name: "Neu")]), env), .applied)

        let all = try trackers(env)
        XCTAssertEqual(all.count, 2)
        let kept = try XCTUnwrap(all.first { $0.id == oldId })
        XCTAssertEqual(kept.name, "Alt")
        XCTAssertNil(kept.claudeOrigin)
        XCTAssertEqual(kept.logs.count, 1)
        let fresh = try XCTUnwrap(all.first { $0.id != oldId })
        XCTAssertEqual(fresh.name, "Neu")
        XCTAssertEqual(fresh.claudeOrigin?.revision, 3)
    }

    // MARK: - AC-9 Altbestand

    /// Verhalten (AC-9): Ein Store vom Stand vor dem Feld `claudeOriginData` oeffnet mit dem neuen Schema, alle Daten
    /// sind vollstaendig, `claudeOriginData == nil`, und ein neu angenommener Claude-Tracker liegt daneben.
    /// Fixture: Fixtures/altbestand-tracker.store, erzeugt mit dem Schema von `main` (ohne das Feld), ein Datei-Store
    /// ohne -wal/-shm. Der Test arbeitet auf einer Kopie im Temp-Ordner.
    func testLegacyStoreOpensWithNewSchema() throws {
        let fixture = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
            .appendingPathComponent("Fixtures/altbestand-tracker.store")
        XCTAssertTrue(FileManager.default.fileExists(atPath: fixture.path), "Fixture fehlt")
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("altbestand-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        let copy = dir.appendingPathComponent("altbestand-tracker.store")
        try FileManager.default.copyItem(at: fixture, to: copy)

        let container = try ModelContainer(for: Schema([Tracker.self, TrackerLog.self]),
                                           configurations: [ModelConfiguration(url: copy)])
        let context = ModelContext(container)
        let all = try context.fetch(FetchDescriptor<Tracker>(sortBy: [SortDescriptor(\.name)]))
        XCTAssertEqual(all.map(\.name), ["Abend", "Wasser"])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<TrackerLog>()), 5)
        for t in all { XCTAssertNil(t.claudeOriginData, "\(t.name): kein Claude-Ursprung im Altbestand") }

        let evening = try XCTUnwrap(all.first { $0.name == "Abend" })
        XCTAssertEqual(evening.type, .saboteur)
        XCTAssertEqual(evening.trackingMode, .levels)
        XCTAssertEqual(evening.levels?.map(\.labelKey), ["Ruhig", "Unruhig", "Schlecht"])
        XCTAssertEqual(evening.levels?.map(\.streakEffect), [.success, .needsGrace, .breaksStreak])
        XCTAssertEqual(evening.rewardConfig, RewardConfig(earnEveryDays: 7, maxOnHand: 3, canHealGrace: true))
        XCTAssertEqual(evening.dayAssignmentRaw, "cutoffHour:4")
        XCTAssertTrue(evening.showInCalendar)
        XCTAssertEqual(evening.logs.count, 2)
        let water = try XCTUnwrap(all.first { $0.name == "Wasser" })
        XCTAssertEqual(water.icon, "💧")
        XCTAssertEqual(water.dailyGoal, 8)
        XCTAssertEqual(water.logs.count, 3)
        XCTAssertEqual(water.logs.compactMap(\.value).sorted(), [3, 5, 8])
        XCTAssertEqual(water.logs.first { $0.value == 8 }?.note, "viel")

        let env = Env(container: container, context: context, defaults: makeDefaults(),
                      gateway: ClaudeTrackerGateway(context: context))
        XCTAssertEqual(run(try delivery("legacy-1", items: [trackerItem()]), env), .applied)
        let combined = try context.fetch(FetchDescriptor<Tracker>())
        XCTAssertEqual(combined.count, 3, "Altbestand plus der neue Claude-Tracker")
        XCTAssertEqual(combined.filter { $0.claudeOrigin != nil }.count, 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<TrackerLog>()), 5)
    }

    // MARK: - AC-10 Kern bleibt rein

    /// Verhalten (AC-10): Der Kern arbeitet rein mit Snapshots und Operationen, ohne ModelContext und Speicher.
    func testCoreProducesOpsFromSnapshotsWithoutStore() throws {
        let empty = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])

        // Neu: kein Snapshot -> upsert
        let first = try delivery("core-1", items: [trackerItem(rev: 1)])
        let (afterFirst, r1) = apply(first, to: empty, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r1, .applied)
        XCTAssertEqual(afterFirst.trackerOps.count, 1)
        guard case .upsert(let t, let origin) = try XCTUnwrap(afterFirst.trackerOps.first) else {
            return XCTFail("upsert erwartet")
        }
        XCTAssertEqual(t.itemId, "claude.wasser-aaaaaa")
        XCTAssertEqual(origin.itemId, "claude.wasser-aaaaaa")
        XCTAssertEqual(origin.revision, 1)
        XCTAssertEqual(afterFirst.trackers.map(\.itemId), ["claude.wasser-aaaaaa"], "Snapshot ergaenzt")

        // Gleiche Revision gegen vorhandenen Snapshot -> keine Wirkung, keine Ops
        let snap = ClaudeTrackerSnapshot(itemId: "claude.wasser-aaaaaa", revision: 1, packageId: nil)
        let seeded = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [], trackers: [snap])
        let same = try delivery("core-2", items: [trackerItem(rev: 1)])
        let (afterSame, r2) = apply(same, to: seeded, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r2, .noEffect)
        XCTAssertTrue(afterSame.trackerOps.isEmpty)

        // Hoehere Revision -> upsert
        let higher = try delivery("core-3", items: [trackerItem(rev: 2, name: "Neu")])
        let (afterHigher, r3) = apply(higher, to: seeded, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r3, .applied)
        XCTAssertEqual(afterHigher.trackerOps.count, 1)
        XCTAssertEqual(afterHigher.trackers.first?.revision, 2)

        // Ruecknahme -> release, nur Tracker getroffen ist .applied
        let withdraw = try delivery("core-4", items: [withdrawal(item: "claude.wasser-aaaaaa")])
        let (afterWithdraw, r4) = apply(withdraw, to: seeded, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r4, .applied)
        XCTAssertEqual(afterWithdraw.trackerOps, [.release(itemId: "claude.wasser-aaaaaa")])
        XCTAssertTrue(afterWithdraw.trackers.isEmpty)

        // Abgelehnt verwirft Ops
        let bad: Json = ["kind": "exercise", "itemId": "claude.ex-aaaaaa", "revision": 1, "name": "X",
                         "category": "unbekannt", "effect": "e", "instructions": "i"]
        let rejected = try delivery("core-5", items: [trackerItem(), bad])
        let (afterRejected, r5) = apply(rejected, to: empty, lastSnapshotAt: nil, now: now)
        XCTAssertNotNil(rejection(r5))
        XCTAssertTrue(afterRejected.trackerOps.isEmpty)
        XCTAssertTrue(afterRejected.trackers.isEmpty)
    }

    /// Verhalten (AC-10 / Risiken): Kern importiert nur Foundation; der Gateway loescht nie (`delete(` kommt nicht vor),
    /// denn Loeschen kaskadiert auf alle Eintraege.
    func testGatewayNeverDeletesAndCoreStaysFoundationOnly() throws {
        let base = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Models")
        let gateway = try String(contentsOf: base.appendingPathComponent("ClaudeTrackerGateway.swift").standardized,
                                 encoding: .utf8)
        let gatewayCode = gateway.components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
        XCTAssertFalse(gatewayCode.contains("delete("), "Der Gateway darf nie loeschen")

        let core = try String(contentsOf: base.appendingPathComponent("ClaudeApply.swift").standardized, encoding: .utf8)
        let imports = core.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }.filter { $0.hasPrefix("import ") }
        XCTAssertFalse(imports.isEmpty)
        for line in imports { XCTAssertEqual(line, "import Foundation") }
        XCTAssertFalse(core.contains("ModelContext"), "Kern kennt keinen ModelContext")
    }

    // MARK: - #173 S6 Karte: Frage und Skala (AC-1, AC-4, AC-6, AC-7, AC-8)
    //
    // Angenommene API: ClaudeOrigin.card: ClaudeCard? mit text, answer.type (.scale/.note), answer.note, fulfilled?.rule.
    // Die Beispieldateien tragen Fassung hhhaven.delivery/2.

    private let schlafCheckItemId = "claude.schlaf-check-s6k1a2"

    /// Lieferung aus einer Beispieldatei (valid/) mit eigener deliveryId, optional veraendertem Element.
    private func cardDelivery(_ file: String, id: String, mutate: (inout Json) -> Void = { _ in }) throws -> ClaudeDelivery {
        var raw = try CardTestSupport.rawDelivery(file)
        raw["deliveryId"] = id
        var items = try XCTUnwrap(raw["items"] as? [Json])
        mutate(&items[0])
        raw["items"] = items
        return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
    }

    /// Verhalten (AC-1): Der Schlaf-Check aus der Beispieldatei wird ein Karten-Tracker: Stufen 1 bis 5, Frage in der Herkunft.
    func testSchlafCheckBeispieldateiWirdZuKartenTracker() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try cardDelivery(CardTestSupport.schlafCheck, id: "s6-a"), env), .applied)
        let t = try onlyTracker(env)
        XCTAssertEqual(t.name, "Schlaf-Check")
        XCTAssertEqual(t.icon, "😴")
        XCTAssertEqual(t.trackingMode, .levels)
        let levels = try XCTUnwrap(t.levels)
        XCTAssertEqual(levels.map(\.id), [1, 2, 3, 4, 5])
        XCTAssertEqual(levels.map(\.key), ["scale1", "scale2", "scale3", "scale4", "scale5"])
        XCTAssertEqual(levels.map(\.labelKey), ["1", "2", "3", "4", "5"])
        XCTAssertTrue(levels.allSatisfy { $0.streakEffect == .success })
        let card = try XCTUnwrap(t.claudeOrigin?.card, "Karte fehlt in der Herkunft")
        XCTAssertEqual(card.text, "Wie erholt bist du aufgewacht?")
        XCTAssertTrue(card.answer.type == .scale)
        XCTAssertEqual(card.answer.note, true)
        XCTAssertEqual(t.claudeOrigin?.itemId, schlafCheckItemId)
        XCTAssertTrue(t.isActive)
    }

    /// Verhalten (AC-4): Dankbarkeit mit Notiz wird ein Ja/Nein-Tracker mit Antwortart Notiz.
    func testDankbarkeitBeispieldateiWirdZuJaNeinTracker() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try cardDelivery(CardTestSupport.dankbarkeit, id: "s6-b"), env), .applied)
        let t = try onlyTracker(env)
        XCTAssertEqual(t.name, "Dankbarkeit")
        XCTAssertEqual(t.trackingMode, .yesNo)
        let card = try XCTUnwrap(t.claudeOrigin?.card)
        XCTAssertEqual(card.text, "Wofür bist du heute dankbar?")
        XCTAssertTrue(card.answer.type == .note)
    }

    /// Verhalten (AC-6): Alle drei neuen Beispieldateien aus valid/ sind fuer die App lesbar.
    func testBeispieldateienAusValidLesbar() throws {
        for file in [CardTestSupport.schlafCheck, CardTestSupport.dankbarkeit, "challenge-abendrueckblick.json"] {
            let raw = try CardTestSupport.rawDelivery(file)
            XCTAssertNoThrow(try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw)), file)
        }
    }

    /// Verhalten (AC-6): Skala ausserhalb 1 bis 5, unbekannte Antwortart, Text ohne Antwort, Antwort mit Modus
    /// und Erfuellt-Wert ohne Regel werden von der App abgelehnt (APP_CANNOT_READ).
    func testInvalidBeispieleWerdenAbgelehnt() throws {
        for file in ["tracker-scale-max-7.json", "tracker-scale-min-0.json", "tracker-answer-type-unknown.json",
                     "tracker-text-without-answer.json", "tracker-answer-with-mode.json",
                     "tracker-fulfilled-value-without-rule.json"] {
            let raw = try CardTestSupport.rawDelivery(file, dir: "invalid")
            assertCannotRead(try JSONSerialization.data(withJSONObject: raw), file)
        }
    }

    /// Verhalten (AC-7): Eine gespeicherte Herkunft ohne Feld `card` bleibt lesbar und hat keine Karte.
    func testClaudeOriginWithoutCardStillDecodes() throws {
        let origin = ClaudeOrigin(itemId: "claude.alt-aaaaaa", revision: 1, why: "alt", packageId: nil,
                                  packageName: nil, deliveredAt: now)
        var json = try XCTUnwrap(try JSONSerialization.jsonObject(with: JSONEncoder().encode(origin)) as? Json)
        json.removeValue(forKey: "card")
        let decoded = try JSONDecoder().decode(ClaudeOrigin.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(decoded.itemId, "claude.alt-aaaaaa")
        XCTAssertNil(decoded.card)
    }

    /// Verhalten (AC-8, K7): Es gibt keine Vorlage "Check-in" mehr.
    func testPresetsContainNoCheckIn() {
        XCTAssertFalse(TrackerPreset.all.isEmpty)
        XCTAssertFalse(TrackerPreset.all.contains { $0.name == "Check-in" })
    }

    /// Verhalten (AC-8): Loeschen entfernt den Karten-Tracker samt Eintraegen.
    func testDeleteCardTrackerRemovesTrackerAndLogs() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try cardDelivery(CardTestSupport.schlafCheck, id: "s6-c"), env), .applied)
        let t = try onlyTracker(env)
        let log = TrackerLog(timestamp: now, value: 4, note: "gut", tracker: t)
        env.context.insert(log)
        try env.context.save()
        XCTAssertEqual(try env.context.fetchCount(FetchDescriptor<TrackerLog>()), 1)

        TrackerManager.shared.deleteTracker(t, from: env.context)

        XCTAssertEqual(try trackers(env).count, 0)
        XCTAssertEqual(try env.context.fetchCount(FetchDescriptor<TrackerLog>()), 0)
    }

    /// Verhalten (AC-8): Nach dem Loeschen legt eine erneute Lieferung derselben itemId die Karte neu an, ohne alte Eintraege.
    func testRedeliverySameItemIdRecreatesCard() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try cardDelivery(CardTestSupport.schlafCheck, id: "s6-d1"), env), .applied)
        let old = try onlyTracker(env)
        env.context.insert(TrackerLog(timestamp: now, value: 4, note: "alt", tracker: old))
        try env.context.save()
        TrackerManager.shared.deleteTracker(old, from: env.context)

        XCTAssertEqual(run(try cardDelivery(CardTestSupport.schlafCheck, id: "s6-d2"), env), .applied)

        let fresh = try onlyTracker(env)
        XCTAssertNotNil(fresh.claudeOrigin?.card)
        XCTAssertEqual(fresh.claudeOrigin?.itemId, schlafCheckItemId)
        XCTAssertEqual(fresh.logs.count, 0)
        XCTAssertEqual(try env.context.fetchCount(FetchDescriptor<TrackerLog>()), 0)
    }

    /// Verhalten (AC-8): Dieselbe itemId mit anderer Antwortart wird abgelehnt, der vorhandene Tracker bleibt unveraendert.
    func testChangingAnswerTypeIsRejected() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try cardDelivery(CardTestSupport.schlafCheck, id: "s6-e1"), env), .applied)

        let changed = try cardDelivery(CardTestSupport.schlafCheck, id: "s6-e2") {
            $0["revision"] = 2
            $0["answer"] = ["type": "note"]
        }
        let result = run(changed, env)

        XCTAssertNotNil(rejection(result), "Wechsel der Antwortart muss abgelehnt werden, war \(result)")
        let t = try onlyTracker(env)
        XCTAssertEqual(t.trackingMode, .levels)
        XCTAssertEqual(t.claudeOrigin?.revision, 1)
        XCTAssertTrue(t.claudeOrigin?.card?.answer.type == .scale)
    }

    /// Verhalten (#229 S0-8, AC-7d): Der Wechsel der Antwortart meldet einen eigenen Ablehnungsgrund: Code
    /// `ANSWER_TYPE_CHANGED`, Text nennt das Feld `answer.type` und sagt nicht mehr "bitte spaeter neu liefern"
    /// (das war der irrefuehrende Speicherfehler-Text). Der vorhandene Tracker bleibt unveraendert.
    func testChangingAnswerTypeIsRejectedWithOwnCode() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try cardDelivery(CardTestSupport.schlafCheck, id: "s0-e1"), env), .applied)

        let changed = try cardDelivery(CardTestSupport.schlafCheck, id: "s0-e2") {
            $0["revision"] = 2
            $0["answer"] = ["type": "note"]
        }
        let result = run(changed, env)

        guard case .rejected(let code, let reason) = result else {
            return XCTFail("Wechsel der Antwortart muss abgelehnt werden, war \(result)")
        }
        XCTAssertEqual(code, "ANSWER_TYPE_CHANGED", "Eigener Code statt TRACKER_SAVE_FAILED")
        XCTAssertTrue(reason.contains("answer.type"), "Text nennt das Feld answer.type: \(reason)")
        XCTAssertFalse(reason.contains("später neu liefern"), "Irrefuehrender Text darf nicht mehr stehen: \(reason)")
        let t = try onlyTracker(env)
        XCTAssertEqual(t.claudeOrigin?.revision, 1)
        XCTAssertTrue(t.claudeOrigin?.card?.answer.type == .scale)
    }

    /// Verhalten (#233 AC-G-50): Der Ablehnungstext beim Wechsel der Antwortart nennt den Ausweg: die Gewohnheit unter einer
    /// neuen itemId neu liefern. Der Test haelt den Wortlaut "neuen itemId" fest (App-Meldung in ClaudeStore).
    func testChangingAnswerTypeRejectionNamesWayOut() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try cardDelivery(CardTestSupport.schlafCheck, id: "g50-e1"), env), .applied)

        let changed = try cardDelivery(CardTestSupport.schlafCheck, id: "g50-e2") {
            $0["revision"] = 2
            $0["answer"] = ["type": "note"]
        }
        guard case .rejected(_, let reason) = run(changed, env) else {
            return XCTFail("Wechsel der Antwortart muss abgelehnt werden")
        }
        XCTAssertTrue(reason.contains("neuen itemId"), "Der Text nennt den Ausweg (neue itemId) nicht: \(reason)")
    }

    /// Verhalten (AC-8): Zieht Claude die Karte zurueck, ist die Herkunft geloest und die Karte weg; Eintraege bleiben.
    func testWithdrawalReleasesCard() throws {
        let env = try makeEnv()
        XCTAssertEqual(run(try cardDelivery(CardTestSupport.schlafCheck, id: "s6-f1"), env), .applied)
        let t = try onlyTracker(env)
        env.context.insert(TrackerLog(timestamp: now, value: 3, tracker: t))
        try env.context.save()

        let result = run(try delivery("s6-f2", items: [withdrawal(item: schlafCheckItemId)]), env)

        XCTAssertEqual(result, .applied)
        let after = try onlyTracker(env)
        XCTAssertNil(after.claudeOrigin)
        XCTAssertNil(after.claudeOrigin?.card)
        XCTAssertEqual(after.logs.count, 1)
    }

    // MARK: - #213 Ziel-Stufe auf eigenen Tracker ueber den echten Weg (ClaudeStore.apply)

    private func goalChallenge(_ deliveryId: String, trackerId: String) throws -> ClaudeDelivery {
        let item: Json = ["kind": "challenge", "itemId": "claude.ziel-\(deliveryId)", "revision": 1, "title": "Dehnen",
                          "symbol": "🧘", "startDate": "2026-11-14",
                          "stages": [["days": 2, "content": ["type": "goal",
                                                             "goal": ["type": "tracker", "trackerId": trackerId]]]]]
        return try delivery(deliveryId, items: [item])
    }

    private func storedChallenges(_ env: Env) throws -> [ClaudeStoredChallenge] {
        guard let data = env.defaults.data(forKey: "claudeChallenges") else { return [] }
        return try JSONDecoder().decode([ClaudeStoredChallenge].self, from: data)
    }

    /// Verhalten (S8 Entscheidung 3): Ein vorhandener eigener Tracker wird im echten Betrieb als `own.<uuid>` aufgeloest.
    func testStoreApplyResolvesExistingOwnTrackerForGoalStage() throws {
        let env = try makeEnv()
        let own = Tracker(name: "Dehnen", icon: "🧘", type: .good, trackingMode: .counter, dailyGoal: 1)
        env.context.insert(own)
        try env.context.save()

        let result = run(try goalChallenge("own-ok", trackerId: "own.\(own.id.uuidString.lowercased())"), env)

        XCTAssertEqual(result, .applied)
        let stored = try storedChallenges(env)
        XCTAssertEqual(stored.count, 1)
        XCTAssertEqual(stored.first?.impulses.map { $0.goal?.trackerName }, ["Dehnen", "Dehnen"], "jeder Ziel-Tag traegt den Namen")
    }

    /// Verhalten (S8 Entscheidung 3): Unbekannte eigene Kennung bleibt `TARGET_UNKNOWN`, nichts wird gespeichert.
    func testStoreApplyRejectsUnknownOwnTrackerForGoalStage() throws {
        let env = try makeEnv()
        env.context.insert(Tracker(name: "Dehnen", icon: "🧘", type: .good, trackingMode: .counter, dailyGoal: 1))
        try env.context.save()

        let result = run(try goalChallenge("own-unknown", trackerId: "own.0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d"), env)

        guard case .rejected(let code, _) = result else { return XCTFail("erwartet Ablehnung, war \(result)") }
        XCTAssertEqual(code, "TARGET_UNKNOWN")
        XCTAssertNil(env.defaults.data(forKey: "claudeChallenges"), "nichts gespeichert")
    }
}
