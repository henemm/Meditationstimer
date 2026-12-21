//
//  ReminderItemIdTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #178 (S10/11, Epic #160): Erinnerung mit `target.itemId` an Meditation, Atemuebung, Workout-Programm
//  oder Karte einlesen und annehmen (AC-1, AC-5 App-Seite, AC-6, AC-11).
//  Spec: DOCS/specs/features/feature-178-erinnerung.md (Entscheidungen 1, 8; Variante A).
//
//  Eingaben sind die Beispieldateien unter `Contracts/deliveries/{valid,invalid,vertrag}/` (Namen laut Spec,
//  Abschnitt "Beispielinhalte"); geladen ueber `S10` (ReminderS10Support.swift).
//
//  Vertrag fuer den Developer (Variante A, ohne neuen Enum-Fall in `ReminderTarget`):
//  - `ClaudeDelivery.read` liest `target.itemId` und normalisiert `ClaudeReminder.Target`:
//      meditation|breath + itemId  -> Target(type: "breath",  targetId: itemId)
//      workout + itemId            -> Target(type: "workout", targetId: itemId)
//      card + itemId               -> Target(type: "card",    targetId: itemId)
//    Bestandsformen unveraendert (meditation ohne itemId -> ("meditation", nil), breath+breathId, workout+programId, noalc).
//    `itemId` zusammen mit `breathId`/`programId` ist ein Fehler (Lesen wirft oder Annehmen lehnt ab).
//  - `apply` bildet ab: meditation/breath-Ziel -> `.breath(breathId:)`, workout -> `.workout(programId:)`;
//    unbekannte Kennung oder Karte ohne Tracker mit Karte -> `rejected("TARGET_UNKNOWN", …)`.
//  - `SmartReminderEngine.notificationUserInfo(for:)["target"]` traegt fuer eine Karten-Erinnerung
//    `["type": "card", "id": <Karten-itemId>]` (Gegenstueck: `ReminderRouting.plan(userInfo:…)`, ReminderRouteTests).
//

import XCTest
@testable import Lean_Health_Timer

final class ReminderItemIdTests: XCTestCase {

    private let now = S10.monday

    private func rejection(_ result: ClaudeApplyResult) -> String? {
        if case .rejected(let code, _) = result { return code }
        return nil
    }

    // MARK: - AC-1 / AC-5: Lieferprobe Zazen 25

    /// Verhalten: Die Erinnerung "Zazen 25" (Ziel meditation mit itemId) zeigt nach dem Annehmen genau auf die
    /// Meditation Zazen 25, die dieselbe Lieferung mitbringt.
    func testReadReminderMeditationItemIdMapsToBreathPreset() throws {
        let d = try S10.delivery("valid/reminder-zazen-25.json")
        let r = try XCTUnwrap(S10.reminders(d).first, "Lieferung enthaelt keine Erinnerung")
        XCTAssertEqual(r.target, ClaudeReminder.Target(type: "breath", targetId: "claude.zazen-25"),
                       "meditation + itemId muss als Ziel auf das Atem-Preset gelesen werden")

        let (state, result) = apply(d, to: S10.empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        XCTAssertTrue(state.presets.contains { $0.claude?.itemId == "claude.zazen-25" }, "Zazen 25 fehlt im Zustand")
        let reminder = try XCTUnwrap(state.reminders.first { $0.claude != nil })
        XCTAssertEqual(reminder.target, .breath(breathId: "claude.zazen-25"))
        XCTAssertEqual(reminder.activityType, .mindfulness)
        XCTAssertEqual(SmartReminderEngine.notificationUserInfo(for: reminder)["target"] as? [String: String],
                       ["type": "breath", "id": "claude.zazen-25"])
    }

    /// Verhalten: Ziel workout mit itemId ist gleichbedeutend mit programId ("Kraft zu Hause").
    func testReadReminderWorkoutItemIdMapsToProgram() throws {
        let d = try S10.delivery("valid/reminder-kraft-zu-hause.json")
        XCTAssertEqual(S10.reminders(d).first?.target, ClaudeReminder.Target(type: "workout", targetId: "claude.kraft-zu-hause"))
        let (_, reminder) = try S10.appliedReminder("valid/reminder-kraft-zu-hause.json", now: now)
        XCTAssertEqual(reminder.target, .workout(programId: "claude.kraft-zu-hause"))
        XCTAssertEqual(reminder.activityType, .workout)
    }

    /// Verhalten: Ziel card mit itemId wird angenommen, wenn die Lieferung die Karte "Schlaf-Check" mitbringt; die
    /// Mitteilung traegt die Karte als Ziel.
    func testReadReminderCardItemIdTargetsCard() throws {
        let d = try S10.delivery("valid/reminder-schlaf-check.json")
        XCTAssertEqual(S10.reminders(d).first?.target, ClaudeReminder.Target(type: "card", targetId: "claude.schlaf-check"))
        let (_, reminder) = try S10.appliedReminder("valid/reminder-schlaf-check.json", now: now)
        XCTAssertEqual(SmartReminderEngine.notificationUserInfo(for: reminder)["target"] as? [String: String],
                       ["type": "card", "id": "claude.schlaf-check"])
    }

    // MARK: - Ablehnung (Entscheidungen 1, 3, 8)

    /// Verhalten: Ziel ohne Inhalt (unbekannte Kennung, unbekannte Karte) wird mit TARGET_UNKNOWN abgelehnt; nichts angelegt.
    func testTargetWithoutStockIsTargetUnknown() throws {
        for file in ["invalid/reminder-target-without-stock.json", "invalid/reminder-card-unknown.json"] {
            let d = try S10.delivery(file)
            let (state, result) = apply(d, to: S10.empty(), lastSnapshotAt: nil, now: now)
            XCTAssertEqual(rejection(result), "TARGET_UNKNOWN", file)
            XCTAssertTrue(state.reminders.isEmpty, "\(file): keine Erinnerung anlegen")
        }
    }

    /// Verhalten (Adversary, AC-5, Entscheidung 1/3): Eine Karte gibt es nur fuer Tracker mit Karte (`text`). Eine Erinnerung
    /// mit Ziel card auf einen Claude-Tracker OHNE Karte wird wie ein unbekanntes Ziel abgelehnt, ob der Tracker im Bestand
    /// steht oder in derselben Lieferung kommt; nichts wird angelegt.
    func testCardTargetOnTrackerWithoutCardIsTargetUnknown() throws {
        let counter = try XCTUnwrap((try S10.deliveryJSON("valid/tracker-counter.json")["items"] as? [S10.Json])?.first)
        XCTAssertNil(counter["text"], "Voraussetzung: dieser Tracker hat keine Karte")
        let trackerId = try XCTUnwrap(counter["itemId"] as? String)
        var reminder = try S10.reminderItemJSON("valid/reminder-schlaf-check.json")
        reminder["target"] = ["type": "card", "itemId": trackerId]

        func envelope(_ id: String, _ items: [S10.Json]) throws -> ClaudeDelivery {
            let json: S10.Json = ["format": "hhhaven.delivery/2", "deliveryId": id, "source": "claude",
                                  "createdAt": "2026-12-06T10:15:00Z", "why": "Test", "items": items]
            return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
        }

        // (a) Tracker ohne Karte steht im Bestand
        let stock = try S10.applied("valid/tracker-counter.json", now: now)
        XCTAssertFalse(stock.trackers.isEmpty, "Voraussetzung: Tracker im Bestand")
        let (afterA, resultA) = apply(try envelope("card-a", [reminder]), to: stock, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(rejection(resultA), "TARGET_UNKNOWN", "(a) Bestand: \(resultA)")
        XCTAssertTrue(afterA.reminders.isEmpty, "(a) keine Erinnerung anlegen")

        // (b) Tracker ohne Karte kommt in derselben Lieferung
        let (afterB, resultB) = apply(try envelope("card-b", [counter, reminder]), to: S10.empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(rejection(resultB), "TARGET_UNKNOWN", "(b) Lieferung: \(resultB)")
        XCTAssertTrue(afterB.reminders.isEmpty, "(b) keine Erinnerung anlegen")
        XCTAssertTrue(afterB.trackers.isEmpty, "(b) ganz oder gar nicht: auch der Tracker bleibt weg")
    }

    /// Verhalten: itemId zusammen mit breathId (Doppelangabe) wird nicht angenommen.
    func testItemIdTogetherWithBreathIdIsRejected() throws {
        let raw = try S10.deliveryJSON("invalid/reminder-itemid-and-breathid.json")
        let data = try JSONSerialization.data(withJSONObject: raw)
        guard let d = try? ClaudeDelivery.read(data) else { return }   // Lesen lehnt ab: erfuellt
        let (state, result) = apply(d, to: S10.empty(), lastSnapshotAt: nil, now: now)
        XCTAssertNotEqual(result, .applied, "Doppelangabe itemId + breathId darf nicht angenommen werden")
        XCTAssertTrue(state.reminders.isEmpty)
    }

    // MARK: - AC-6 Bestand

    /// Verhalten: Erinnerungen aus der Zeit vor S10 (gespeichert in `smartReminders`) lesen sich unveraendert, mit
    /// jedem Bestandsziel und ganz ohne Ziel; die Bestandsformen der Lieferung lesen sich wie bisher.
    func testLegacyTargetsStillDecode() throws {
        let targets: [ReminderTarget?] = [nil, .meditation, .noalc, .workout(programId: nil),
                                          .workout(programId: "claude.ruecken-a-7hq2mz"), .breath(breathId: "own.abc")]
        for target in targets {
            var r = SmartReminder(id: UUID(), title: "T", message: "M", hoursInactive: 6, triggerTime: now,
                                  isEnabled: true, selectedDays: [.monday], activityType: .mindfulness)
            r.target = target
            let data = try JSONEncoder().encode([r])
            let back = try JSONDecoder().decode([SmartReminder].self, from: data)
            XCTAssertEqual(back.first?.target, target, "Ziel \(String(describing: target))")
        }
        // Gespeicherte Form ohne die Claude-Felder (vor #61)
        let legacy = """
        [{"id":"\(UUID().uuidString)","title":"Alt","message":"m","hoursInactive":6,"triggerTime":0,
          "isEnabled":true,"selectedDays":["monday"],"activityType":"workout"}]
        """
        let old = try JSONDecoder().decode([SmartReminder].self, from: Data(legacy.utf8))
        XCTAssertNil(old.first?.target)

        let expected: [(String, ClaudeReminder.Target)] = [
            ("valid/reminder-meditation.json", .init(type: "meditation", targetId: nil)),
            ("valid/reminder-noalc.json", .init(type: "noalc", targetId: nil)),
            ("valid/reminder-workout-without-program.json", .init(type: "workout", targetId: nil)),
            ("valid/reminder-workout-program.json", .init(type: "workout", targetId: "claude.ruecken-a-7hq2mz")),
            ("valid/reminder-breath.json", .init(type: "breath", targetId: "claude.abendatem-p0x8rt"))]
        for (file, target) in expected {
            XCTAssertEqual(S10.reminders(try S10.delivery(file)).first?.target, target, file)
        }
    }

    /// Verhalten: Die Bestandsbeispiele (meditation, noalc, workout, breath) werden weiter angenommen.
    func testBestandFilesAreAccepted() throws {
        var base = S10.empty()
        base = try S10.applied("valid/reminder-program-in-delivery.json", to: base, now: now)
        // Ziele der Bestandsbeispiele (Programm und Atemuebung) bereitstellen
        let seed = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: [
            "format": "hhhaven.delivery/1", "deliveryId": "s10-seed", "source": "claude",
            "createdAt": "2026-12-06T10:00:00Z", "why": "Ziele",
            "items": [["kind": "program", "itemId": "claude.ruecken-a-7hq2mz", "revision": 1, "name": "Rücken A",
                       "symbol": "💪", "rounds": 2,
                       "steps": [["exerciseId": "builtin.planke", "workSeconds": 30, "restSeconds": 10]]],
                      ["kind": "breath", "itemId": "claude.abendatem-p0x8rt", "revision": 1, "name": "Abendatem",
                       "symbol": "🌙", "inhaleSeconds": 4, "holdInSeconds": 2, "exhaleSeconds": 6,
                       "holdOutSeconds": 0, "rounds": 10]]] as [String: Any]))
        let (targets, seeded) = apply(seed, to: S10.empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(seeded, .applied)
        for file in ["valid/reminder-meditation.json", "valid/reminder-noalc.json", "valid/reminder-workout-program.json",
                     "valid/reminder-workout-without-program.json", "valid/reminder-breath.json"] {
            let (state, result) = apply(try S10.delivery(file), to: targets, lastSnapshotAt: nil, now: now)
            XCTAssertEqual(result, .applied, file)
            XCTAssertEqual(state.reminders.count, 1, file)
        }
        XCTAssertEqual(base.reminders.count, 1, "reminder-program-in-delivery.json")
    }

    /// Verhalten: Auch mit den neuen Zielen bleibt es bei hoechstens sechs Claude-Erinnerungen.
    func testSeventhReminderStillRejected() throws {
        let program = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: [
            "format": "hhhaven.delivery/1", "deliveryId": "s10-prog", "source": "claude",
            "createdAt": "2026-12-06T10:00:00Z", "why": "Ziel",
            "items": [["kind": "program", "itemId": "claude.ruecken-a-7hq2mz", "revision": 1, "name": "Rücken A",
                       "symbol": "💪", "rounds": 2,
                       "steps": [["exerciseId": "builtin.planke", "workSeconds": 30, "restSeconds": 10]]]]] as [String: Any]))
        let (withProgram, r0) = apply(program, to: S10.empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r0, .applied)
        let six = try S10.applied("valid/reminder-six.json", to: withProgram, now: now)
        XCTAssertEqual(six.reminders.filter { $0.claude != nil && $0.isEnabled }.count, 6)

        let (after, result) = apply(try S10.delivery("valid/reminder-zazen-25.json"), to: six, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(rejection(result), "REMINDER_LIMIT", "siebte Erinnerung (Zazen 25) muss abgelehnt werden")
        XCTAssertEqual(after.reminders, six.reminders)
        XCTAssertFalse(after.presets.contains { $0.claude?.itemId == "claude.zazen-25" }, "ganz oder gar nicht")
    }

    // MARK: - AC-11 Kette

    /// Verhalten: Jede S10-Beispieldatei (Paar input/delivery) ist in der App lesbar und wird angenommen; die
    /// `valid/`-Kopie ist gleich der `delivery` des Paars.
    func testVertragDeliveriesAreReadable() throws {
        let pairs: [(vertrag: String, valid: String, targetType: String)] = [
            ("vertrag/s10-zazen-25-erinnerung.json", "valid/reminder-zazen-25.json", "breath"),
            ("vertrag/s10-kraft-zu-hause-erinnerung.json", "valid/reminder-kraft-zu-hause.json", "workout"),
            ("vertrag/s10-schlaf-check-erinnerung.json", "valid/reminder-schlaf-check.json", "card"),
            ("vertrag/s10-wenn-dann-anker.json", "valid/reminder-wenn-dann-anker.json", "breath")]
        for p in pairs {
            let root = try S10.root(p.vertrag)
            XCTAssertNotNil(root["input"], "\(p.vertrag): input fehlt")
            XCTAssertEqual(root["deliverableToday"] as? Bool, true, "\(p.vertrag): nach S10 lieferbar")
            let delivery = try S10.deliveryJSON(p.vertrag)
            XCTAssertEqual(NSDictionary(dictionary: delivery), NSDictionary(dictionary: try S10.deliveryJSON(p.valid)),
                           "\(p.valid) ist nicht gleich der delivery von \(p.vertrag)")
            let d = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: delivery))
            XCTAssertEqual(d.format, "hhhaven.delivery/2", p.vertrag)
            let r = try XCTUnwrap(S10.reminders(d).first, "\(p.vertrag): keine Erinnerung")
            XCTAssertEqual(r.target?.type, p.targetType, p.vertrag)
            let (_, result) = apply(d, to: S10.empty(), lastSnapshotAt: nil, now: now)
            XCTAssertEqual(result, .applied, p.vertrag)
        }
    }
}
