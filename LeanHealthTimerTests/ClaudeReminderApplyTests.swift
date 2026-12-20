//
//  ClaudeReminderApplyTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #61 Runde 61-1: Lieferart `reminder` anwenden (AC-2 bis AC-8).
//  Spec: docs/specs/features/feature-61-erinnerung-annehmen.md (R2 bis R7).
//  Reine Funktion `apply`: kein Speicher, keine Echtzeit (Zeit nur ueber `now`).
//

import XCTest
@testable import Lean_Health_Timer

final class ClaudeReminderApplyTests: XCTestCase {

    // MARK: - Hilfen

    private typealias Json = [String: Any]

    private func t(_ seconds: TimeInterval) -> Date { Date(timeIntervalSince1970: seconds) }
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private let programA = "claude.ruecken-a-7hq2mz"
    private let breathA = "claude.abendatem-p0x8rt"

    private func empty() -> ClaudeApplyState { ClaudeApplyState(sets: [], presets: [], exercises: [], log: []) }

    private func sampleDelivery(_ name: String, file: StaticString = #filePath) throws -> ClaudeDelivery {
        let dir = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid").standardized
        let data = try Data(contentsOf: dir.appendingPathComponent(name))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json)
        let delivery = try XCTUnwrap(root["delivery"] as? Json)
        return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: delivery))
    }

    private func programItem(_ id: String, rev: Int = 1, name: String = "Programm") -> Json {
        ["kind": "program", "itemId": id, "revision": rev, "name": name, "symbol": "💪", "rounds": 2,
         "steps": [["exerciseId": "builtin.planke", "workSeconds": 30, "restSeconds": 10] as Json]]
    }

    private func breathItem(_ id: String, rev: Int = 1, name: String = "Atem") -> Json {
        ["kind": "breath", "itemId": id, "revision": rev, "name": name, "symbol": "🌙",
         "inhaleSeconds": 4, "holdInSeconds": 2, "exhaleSeconds": 6, "holdOutSeconds": 0, "rounds": 10]
    }

    private func reminderItem(_ id: String, rev: Int = 1, title: String = "Rücken A", time: String = "18:00",
                              weekdays: [String] = ["monday", "thursday"], lookback: Int = 12,
                              target: Json = ["type": "meditation"]) -> Json {
        ["kind": "reminder", "itemId": id, "revision": rev, "title": title,
         "message": "Zeit für Rücken A, falls heute noch kein Training war.", "time": time,
         "weekdays": weekdays, "lookbackHours": lookback, "target": target]
    }

    private func withdrawal(item: String? = nil, package: String? = nil) -> Json {
        var j: Json = ["kind": "withdrawal"]
        if let item { j["itemId"] = item }
        if let package { j["packageId"] = package }
        return j
    }

    private func delivery(_ id: String, items: [Json], why: String = "Weil es passt.",
                          package: (String, String)? = nil, format: String = "hhhaven.delivery/1") throws -> ClaudeDelivery {
        var json: Json = ["format": format, "deliveryId": id, "source": "claude",
                          "createdAt": "2026-11-13T10:15:00Z", "why": why, "items": items]
        if let package { json["package"] = ["packageId": package.0, "name": package.1] }
        return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
    }

    private func rejection(_ result: ClaudeApplyResult) -> (code: String, reason: String)? {
        if case .rejected(let code, let reason) = result { return (code, reason) }
        return nil
    }

    private func assertRejected(_ result: ClaudeApplyResult, _ code: String, _ ctx: String = "",
                                file: StaticString = #filePath, line: UInt = #line) {
        guard let r = rejection(result) else {
            return XCTFail("\(ctx) erwartet rejected(\(code)), war \(result)", file: file, line: line)
        }
        XCTAssertEqual(r.code, code, ctx, file: file, line: line)
        XCTAssertFalse(r.reason.isEmpty, "\(ctx) Grund leer", file: file, line: line)
    }

    /// Wendet eine Vorbereitungs-Lieferung an und prueft, dass sie wirkt.
    private func applied(_ items: [Json], to state: ClaudeApplyState, id: String,
                         package: (String, String)? = nil, format: String = "hhhaven.delivery/1") throws -> ClaudeApplyState {
        let d = try delivery(id, items: items, package: package, format: format)
        let (next, result) = apply(d, to: state, lastSnapshotAt: nil, now: t(100))
        XCTAssertEqual(result, .applied, "Vorbereitung \(id)")
        return next
    }

    /// Zustand mit Programm und Atemuebung, auf die die Vertragsbeispiele zeigen.
    private func stateWithTargets() throws -> ClaudeApplyState {
        try applied([programItem(programA), breathItem(breathA)], to: empty(), id: "seed-targets")
    }

    /// Zustand mit `count` aktiven Claude-Erinnerungen ohne Zielkennung (je eine eigene Lieferung).
    private func stateWithReminders(_ count: Int, base: ClaudeApplyState? = nil) throws -> ClaudeApplyState {
        var state = base ?? empty()
        for i in 0..<count {
            state = try applied([reminderItem("claude.r\(i)-aaaaaa")], to: state, id: "seed-r\(i)")
        }
        return state
    }

    private func ownReminder(_ title: String) -> SmartReminder {
        SmartReminder(id: UUID(), title: title, message: "m", hoursInactive: 6,
                      triggerTime: Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: now)!,
                      isEnabled: true, selectedDays: [.monday], activityType: .mindfulness)
    }

    private func reminder(_ state: ClaudeApplyState, _ itemId: String) throws -> SmartReminder {
        try XCTUnwrap(state.reminders.first { $0.claude?.itemId == itemId }, "Erinnerung \(itemId) fehlt")
    }

    private func hourMinute(_ date: Date) -> (Int, Int) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? -1, c.minute ?? -1)
    }

    /// Zustand ohne das Gedaechtnis, zum Vergleich "unveraendert".
    private func withoutLog(_ s: ClaudeApplyState) -> ClaudeApplyState {
        var c = s
        c.log = []
        return c
    }

    // MARK: - AC-2 Abbildung

    /// Verhalten: Jede Zielart landet mit den richtigen Feldern, Aktivitaetsart und Ziel in der Erinnerung.
    func testAbbildungDerFelderJeZielart() throws {
        // Workout mit Programm
        let d1 = try sampleDelivery("reminder-workout-program.json")
        let (s1, r1) = apply(d1, to: try stateWithTargets(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r1, .applied)
        let w = try XCTUnwrap(s1.reminders.first)
        XCTAssertEqual(w.title, "Rücken A")
        XCTAssertEqual(w.message, "Zeit für Rücken A, falls heute noch kein Training war.")
        XCTAssertEqual(hourMinute(w.triggerTime).0, 18)
        XCTAssertEqual(hourMinute(w.triggerTime).1, 0)
        XCTAssertEqual(w.selectedDays, [.monday, .thursday])
        XCTAssertEqual(w.hoursInactive, 12)
        XCTAssertEqual(w.activityType, .workout)
        XCTAssertEqual(w.target, .workout(programId: programA))
        XCTAssertNil(w.trackerID)
        XCTAssertNil(w.trackerName)

        // Weitere Zielarten
        let cases: [(String, ActivityType, ReminderTarget)] = [
            ("reminder-meditation.json", .mindfulness, .meditation),
            ("reminder-breath.json", .mindfulness, .breath(breathId: breathA)),
            ("reminder-noalc.json", .noalc, .noalc),
            ("reminder-workout-without-program.json", .workout, .workout(programId: nil))]
        for (file, activity, target) in cases {
            let d = try sampleDelivery(file)
            let (state, result) = apply(d, to: try stateWithTargets(), lastSnapshotAt: nil, now: now)
            XCTAssertEqual(result, .applied, file)
            let r = try XCTUnwrap(state.reminders.first, file)
            XCTAssertEqual(r.activityType, activity, file)
            XCTAssertEqual(r.target, target, file)
            XCTAssertNil(r.trackerID, file)
            XCTAssertNil(r.trackerName, file)
        }
    }

    /// Verhalten: Die Raender der Uhrzeit (00:00 und 23:59) bleiben erhalten.
    func testAbbildungUhrzeitRaender() throws {
        let (s0, _) = apply(try sampleDelivery("reminder-meditation.json"), to: empty(), lastSnapshotAt: nil, now: now)
        let (h0, m0) = hourMinute(try XCTUnwrap(s0.reminders.first).triggerTime)
        XCTAssertEqual(h0, 0)
        XCTAssertEqual(m0, 0)
        let (s1, _) = apply(try sampleDelivery("reminder-noalc.json"), to: empty(), lastSnapshotAt: nil, now: now)
        let r = try XCTUnwrap(s1.reminders.first)
        let (h1, m1) = hourMinute(r.triggerTime)
        XCTAssertEqual(h1, 23)
        XCTAssertEqual(m1, 59)
        XCTAssertEqual(r.selectedDays, [.sunday])
        XCTAssertEqual(r.hoursInactive, 24)
    }

    // MARK: - AC-3 Neue Erinnerung

    /// Verhalten: Eine neue Erinnerung ist eingeschaltet und traegt die Herkunft der Lieferung.
    func testNeueErinnerungIstAktivMitHerkunft() throws {
        let d = try sampleDelivery("reminder-meditation.json")
        let (state, result) = apply(d, to: empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(state.reminders.count, 1)
        let r = try XCTUnwrap(state.reminders.first)
        XCTAssertTrue(r.isEnabled)
        XCTAssertNil(r.modifiedAt)
        XCTAssertEqual(r.claude, ClaudeOrigin(itemId: "claude.ruecken-montag-k3x9p2", revision: 1, why: d.why,
                                              packageId: d.package?.packageId, packageName: d.package?.name,
                                              deliveredAt: d.createdAt))
    }

    // MARK: - #342 Runde 342-1 AC-12 Erinnerung ohne Ziel

    private func ohneZiel(_ id: String, rev: Int = 1, title: String = "Kurz innehalten", time: String = "09:30") -> Json {
        var j = reminderItem(id, rev: rev, title: title, time: time)
        j.removeValue(forKey: "target")
        j.removeValue(forKey: "lookbackHours")
        return j
    }

    /// Verhalten (#342 AC-12): Ohne `target` entsteht eine Erinnerung ohne Ziel, mit Herkunft (itemId, Revision).
    func testErinnerungOhneZielHatKeinZielUndTraegtHerkunft() throws {
        let d = try delivery("ohne-ziel-1", items: [ohneZiel("claude.erinnerung-ohne-ziel")], format: "hhhaven.delivery/3")
        let (state, result) = apply(d, to: empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        let r = try reminder(state, "claude.erinnerung-ohne-ziel")
        XCTAssertNil(r.target, "SmartReminder.target == nil")
        XCTAssertEqual(r.claude?.itemId, "claude.erinnerung-ohne-ziel")
        XCTAssertEqual(r.claude?.revision, 1)
        XCTAssertTrue(r.isEnabled)
        XCTAssertEqual(hourMinute(r.triggerTime).0, 9)
        XCTAssertEqual(hourMinute(r.triggerTime).1, 30)
    }

    /// Verhalten (#342 AC-12): Hoehere Fassung ersetzt die Erinnerung ohne Ziel, gleiche bleibt `.noEffect`.
    func testErinnerungOhneZielRevision() throws {
        let state = try applied([ohneZiel("claude.erinnerung-ohne-ziel")], to: empty(), id: "oz-1", format: "hhhaven.delivery/3")
        let neu = try delivery("oz-2", items: [ohneZiel("claude.erinnerung-ohne-ziel", rev: 2, title: "Neu", time: "10:15")],
                               format: "hhhaven.delivery/3")
        let (after, result) = apply(neu, to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        let r = try reminder(after, "claude.erinnerung-ohne-ziel")
        XCTAssertEqual(r.title, "Neu")
        XCTAssertNil(r.target)
        XCTAssertEqual(r.claude?.revision, 2)
        XCTAssertEqual(after.reminders.count, 1)

        let gleich = try delivery("oz-2b", items: [ohneZiel("claude.erinnerung-ohne-ziel", rev: 2, title: "Andere")],
                                  format: "hhhaven.delivery/3")
        let (_, again) = apply(gleich, to: after, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(again, .noEffect)
    }

    // MARK: - AC-4 Revision

    /// Verhalten: Hoehere Fassung ersetzt Inhalt, Uhrzeit und Ziel, behaelt aber Kennung und Schalterstand.
    func testHoehereRevisionErsetztUndBehaeltIdUndSchalter() throws {
        var state = try applied([reminderItem("claude.rem-1", title: "Alt")], to: empty(), id: "rev-1")
        state.reminders[0].isEnabled = false
        let oldId = state.reminders[0].id

        let d = try delivery("rev-2", items: [reminderItem("claude.rem-1", rev: 2, title: "Neu", time: "07:30",
                                                          target: ["type": "noalc"])])
        let (after, result) = apply(d, to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(after.reminders.count, 1)
        let r = try XCTUnwrap(after.reminders.first)
        XCTAssertEqual(r.id, oldId)
        XCTAssertFalse(r.isEnabled, "Schalterstand bleibt")
        XCTAssertEqual(r.title, "Neu")
        XCTAssertEqual(hourMinute(r.triggerTime).0, 7)
        XCTAssertEqual(hourMinute(r.triggerTime).1, 30)
        XCTAssertEqual(r.target, .noalc)
        XCTAssertEqual(r.activityType, .noalc)
        XCTAssertEqual(r.claude?.revision, 2)
        XCTAssertNil(r.modifiedAt)
    }

    /// Verhalten: Gleiche oder niedrigere Fassung aendert nichts.
    func testGleicheOderNiedrigereRevisionIstOhneWirkung() throws {
        var state = try applied([reminderItem("claude.rem-1", title: "Alt")], to: empty(), id: "rev-1")
        state = try applied([reminderItem("claude.rem-1", rev: 2, title: "Zwei")], to: state, id: "rev-2")
        let before = withoutLog(state)

        let same = try delivery("rev-2b", items: [reminderItem("claude.rem-1", rev: 2, title: "Andere Zwei", time: "09:00")])
        let (s1, r1) = apply(same, to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r1, .noEffect)
        XCTAssertEqual(withoutLog(s1), before)

        let lower = try delivery("rev-1b", items: [reminderItem("claude.rem-1", rev: 1, title: "Eins")])
        let (s2, r2) = apply(lower, to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r2, .noEffect)
        XCTAssertEqual(withoutLog(s2), before)
        XCTAssertEqual(s2.reminders.first?.title, "Zwei")
    }

    // MARK: - AC-5 Das iPhone gewinnt

    /// Verhalten: Eine nach der letzten Abschrift geaenderte Erinnerung wird nicht ueberschrieben.
    func testAufIphoneGeaenderteErinnerungWirdNichtUeberschrieben() throws {
        let cases: [(modified: Date?, snapshot: Date?, blocked: Bool)] = [
            (t(1000), t(500), true), (t(1000), nil, true),
            (t(500), t(1000), false), (nil, t(500), false), (nil, nil, false)]
        for (index, c) in cases.enumerated() {
            var before = try applied([reminderItem("claude.rem-1", title: "Alt")], to: empty(), id: "iph-seed-\(index)")
            before.reminders[0].modifiedAt = c.modified
            let d = try delivery("iph-\(index)", items: [reminderItem("claude.rem-1", rev: 2, title: "Neu")])
            let (after, result) = apply(d, to: before, lastSnapshotAt: c.snapshot, now: now)
            if c.blocked {
                assertRejected(result, "CHANGED_ON_IPHONE", "Fall \(index)")
                XCTAssertEqual(after.reminders, before.reminders, "Fall \(index) unveraendert")
            } else {
                XCTAssertEqual(result, .applied, "Fall \(index)")
                XCTAssertEqual(after.reminders.first?.title, "Neu", "Fall \(index)")
            }
        }
    }

    // MARK: - AC-6 Ziel aufloesen

    /// Verhalten: Ein Ziel zaehlt als vorhanden, wenn es im Zustand oder in derselben Lieferung steht (oder keins noetig ist).
    func testZielWirdUeberKennungAufgeloest() throws {
        // (a) Claude-Programm im Zustand
        var (s, r) = apply(try delivery("z-a", items: [reminderItem("claude.z", target: ["type": "workout", "programId": programA])]),
                           to: try stateWithTargets(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "(a)")
        XCTAssertEqual(s.reminders.first?.target, .workout(programId: programA))

        // (b) eigenes Programm im Zustand
        var own = try stateWithTargets()
        let ownSet = WorkoutSet(name: "Eigenes", emoji: "💪", phases: [
            WorkoutPhase(name: "P", workDuration: 30, restDuration: 10)], repetitions: 1)
        own.sets.append(ownSet)
        let ownId = SessionDiary.programId(claudeItemId: nil, uuid: ownSet.id)
        XCTAssertTrue(ownId.hasPrefix("own."))
        (s, r) = apply(try delivery("z-b", items: [reminderItem("claude.z", target: ["type": "workout", "programId": ownId])]),
                       to: own, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "(b)")
        XCTAssertEqual(s.reminders.first?.target, .workout(programId: ownId))

        // (c) Programm derselben Lieferung
        (s, r) = apply(try sampleDelivery("reminder-program-in-delivery.json"), to: empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "(c)")
        XCTAssertEqual(s.sets.count, 1)
        XCTAssertEqual(s.reminders.first?.target, .workout(programId: "claude.ruecken-c-q8w2er"))

        // (d) Atemuebung im Zustand bzw. in der Lieferung
        (s, r) = apply(try delivery("z-d1", items: [reminderItem("claude.z", target: ["type": "breath", "breathId": breathA])]),
                       to: try stateWithTargets(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "(d) Zustand")
        XCTAssertEqual(s.reminders.first?.target, .breath(breathId: breathA))
        (s, r) = apply(try delivery("z-d2", items: [breathItem("claude.neu-atem"),
                                                    reminderItem("claude.z", target: ["type": "breath", "breathId": "claude.neu-atem"])]),
                       to: empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "(d) Lieferung")
        XCTAssertEqual(s.reminders.first?.target, .breath(breathId: "claude.neu-atem"))

        // (e) Workout ohne Programm
        (s, r) = apply(try sampleDelivery("reminder-workout-without-program.json"), to: empty(), lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "(e)")
        XCTAssertEqual(s.reminders.first?.target, .workout(programId: nil))
    }

    /// Verhalten: Unbekanntes oder artfremdes Ziel lehnt die Lieferung mit TARGET_UNKNOWN ab, nichts wird angelegt.
    func testUnbekanntesOderFalschesZielIstTargetUnknown() throws {
        let base = try stateWithTargets()
        let bad: [(String, Json)] = [
            ("(f) unbekannt", ["type": "workout", "programId": "claude.unbekannt-x1"]),
            ("(g) programId zeigt auf Atemuebung", ["type": "workout", "programId": breathA]),
            ("(h) breathId zeigt auf Programm", ["type": "breath", "breathId": programA]),
            ("(i) builtin", ["type": "workout", "programId": "builtin.tabata"])]
        for (index, (ctx, target)) in bad.enumerated() {
            let d = try delivery("zbad-\(index)", items: [reminderItem("claude.z", target: target)])
            let (after, result) = apply(d, to: base, lastSnapshotAt: nil, now: now)
            assertRejected(result, "TARGET_UNKNOWN", ctx)
            XCTAssertTrue(after.reminders.isEmpty, "\(ctx): keine Erinnerung angelegt")
            XCTAssertEqual(after.sets, base.sets, ctx)
            XCTAssertEqual(after.presets, base.presets, ctx)
        }
    }

    // MARK: - AC-7 Grenze sechs

    /// Verhalten: Genau sechs aktive Claude-Erinnerungen sind erlaubt, die siebte wird abgelehnt.
    func testGrenzeSechsGenauSechsErlaubtSiebteAbgelehnt() throws {
        let program = try applied([programItem(programA)], to: empty(), id: "seed-prog")
        let (six, r) = apply(try sampleDelivery("reminder-six.json"), to: program, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied)
        XCTAssertEqual(six.reminders.filter { $0.claude != nil && $0.isEnabled }.count, 6)

        let d = try delivery("seven", items: [reminderItem("claude.siebte")])
        let (after, result) = apply(d, to: six, lastSnapshotAt: nil, now: now)
        assertRejected(result, "REMINDER_LIMIT", "siebte")
        XCTAssertEqual(after.reminders, six.reminders)
    }

    /// Verhalten: Abgeschaltete Claude-Erinnerungen, eigene Erinnerungen und Revisionen zaehlen nicht zusaetzlich;
    /// ein Bestand ueber sechs blockiert nur Lieferungen mit Erinnerung.
    func testGrenzeSechsZaehltNurAktiveClaudeErinnerungen() throws {
        // sechs, eine ausgeschaltet, eine neue: 5 + 1 = 6
        var six = try stateWithReminders(6)
        six.reminders[0].isEnabled = false
        var (s, r) = apply(try delivery("c-1", items: [reminderItem("claude.neu")]), to: six, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "eine ausgeschaltet")
        XCTAssertEqual(s.reminders.count, 7)

        // sechs aktive, Revision einer dieser sechs
        let active = try stateWithReminders(6)
        (s, r) = apply(try delivery("c-2", items: [reminderItem("claude.r2-aaaaaa", rev: 2, title: "Zwei")]),
                       to: active, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "Revision zaehlt nicht doppelt")

        // sechs aktive plus sechs eigene, Revision einer der sechs
        var mixed = active
        for i in 0..<6 { mixed.reminders.append(ownReminder("Eigen \(i)")) }
        (s, r) = apply(try delivery("c-3", items: [reminderItem("claude.r3-aaaaaa", rev: 2, title: "Drei")]),
                       to: mixed, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "eigene zaehlen nicht")

        // sieben aktive im Bestand (von Henning eingeschaltet): Programm-Lieferung ohne reminder geht
        var seven = active
        var extra = ownReminder("Extra")
        extra.claude = ClaudeOrigin(itemId: "claude.extra", revision: 1, why: "x", packageId: nil, packageName: nil,
                                    deliveredAt: t(50))
        seven.reminders.append(extra)
        (s, r) = apply(try delivery("c-4", items: [programItem("claude.nur-programm")]), to: seven, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(r, .applied, "Programm-Lieferung ohne reminder wird nicht blockiert")
        XCTAssertEqual(s.sets.count, 1)

        // dagegen: Lieferung mit reminder (auch wirkungslos, gleiche Revision) bei sieben aktiven
        (s, r) = apply(try delivery("c-5", items: [reminderItem("claude.r0-aaaaaa", rev: 1)]), to: seven, lastSnapshotAt: nil, now: now)
        assertRejected(r, "REMINDER_LIMIT", "noEffect-Position bei sieben aktiven")
    }

    /// Verhalten: Ueberschreitet eine Lieferung die Grenze, wird nichts davon uebernommen, auch kein mitgeliefertes Programm.
    func testGrenzeSechsLehntDieGanzeLieferungAb() throws {
        let five = try stateWithReminders(5)
        let before = withoutLog(five)
        let d = try delivery("limit-2", items: [programItem("claude.mit-geliefert"),
                                                reminderItem("claude.n1"), reminderItem("claude.n2")])
        let (after, result) = apply(d, to: five, lastSnapshotAt: nil, now: now)
        assertRejected(result, "REMINDER_LIMIT")
        XCTAssertEqual(after.reminders.count, 5)
        XCTAssertTrue(after.sets.isEmpty, "mitgeliefertes Programm nicht angelegt")
        XCTAssertEqual(withoutLog(after), before)
        XCTAssertEqual(after.log.last?.deliveryId, "limit-2")
    }

    // MARK: - AC-8 Zuruecknehmen

    private func packageState() throws -> ClaudeApplyState {
        try applied([programItem("claude.pkg-prog"), breathItem("claude.pkg-atem"), reminderItem("claude.pkg-rem")],
                    to: empty(), id: "pkg-seed", package: ("pkg-1", "Paket Eins"))
    }

    /// Verhalten: Eine Paket-Ruecknahme nimmt Programm, Atemuebung und Erinnerung gemeinsam zurueck.
    func testRuecknahmeEntferntErinnerungenMitDemPaket() throws {
        let state = try packageState()
        XCTAssertEqual(state.reminders.count, 1)
        let d = try delivery("wd-pkg", items: [withdrawal(package: "pkg-1")])
        let (after, result) = apply(d, to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        XCTAssertTrue(after.reminders.isEmpty)
        XCTAssertTrue(after.sets.isEmpty)
        XCTAssertTrue(after.presets.isEmpty)
    }

    /// Verhalten: Ruecknahme per Kennung trifft nur die Erinnerung; unbekannte Kennung ist ohne Wirkung.
    func testRuecknahmeEinzelnPerItemId() throws {
        let state = try packageState()
        let (after, result) = apply(try delivery("wd-item", items: [withdrawal(item: "claude.pkg-rem")]),
                                    to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        XCTAssertTrue(after.reminders.isEmpty)
        XCTAssertEqual(after.sets.count, 1)
        XCTAssertEqual(after.presets.count, 1)

        let (same, unknown) = apply(try delivery("wd-unknown", items: [withdrawal(item: "claude.gibt-es-nicht")]),
                                    to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(unknown, .noEffect)
        XCTAssertEqual(withoutLog(same), withoutLog(state))
    }

    /// Verhalten: Eine auf dem iPhone geaenderte Erinnerung sperrt die ganze Paket-Ruecknahme.
    func testRuecknahmeBeiGeaenderterErinnerungIstAllesOderNichts() throws {
        var state = try packageState()
        state.reminders[0].modifiedAt = t(1000)
        let before = withoutLog(state)
        let (after, result) = apply(try delivery("wd-chg", items: [withdrawal(package: "pkg-1")]),
                                    to: state, lastSnapshotAt: t(500), now: now)
        assertRejected(result, "CHANGED_ON_IPHONE")
        XCTAssertEqual(withoutLog(after), before, "weder Erinnerung noch Programm noch Atemuebung entfernt")
        XCTAssertEqual(after.reminders.count, 1)
        XCTAssertEqual(after.sets.count, 1)
        XCTAssertEqual(after.presets.count, 1)

        // Gegenprobe: Abschrift nach der Aenderung, dann geht die Ruecknahme
        let (ok, okResult) = apply(try delivery("wd-chg-ok", items: [withdrawal(package: "pkg-1")]),
                                   to: state, lastSnapshotAt: t(2000), now: now)
        XCTAssertEqual(okResult, .applied)
        XCTAssertTrue(ok.reminders.isEmpty)
    }

    // MARK: - #178 (S10) AC-14 Aendern und Zuruecknehmen wirken auf die geplante Mitteilung
    //
    // Nutzt `SmartReminderEngine.plannedRequests(_:context:now:calendar:)` und `ReminderPlanContext`
    // (Vertrag im Kopf von ReminderDoneTests.swift).

    private func planned(_ state: ClaudeApplyState, _ itemId: String) -> [PlannedReminderRequest] {
        SmartReminderEngine.plannedRequests(state.reminders, context: ReminderPlanContext(), now: now, calendar: .current)
            .filter { $0.reminderItemId == itemId }
    }

    /// Verhalten: `item_update` (hoehere revision) mit neuer Uhrzeit aendert die geplante Mitteilung; alte Uhrzeit nicht mehr geplant.
    func testItemUpdateTimeChangesPlannedRequest() throws {
        let first = try applied([breathItem(breathA),
                                 reminderItem("claude.s10-rem", time: "18:00", target: ["type": "meditation", "itemId": breathA])],
                                to: empty(), id: "s10-upd-1", format: "hhhaven.delivery/2")
        let before = planned(first, "claude.s10-rem")
        XCTAssertEqual(before.count, 2)
        XCTAssertTrue(before.allSatisfy { $0.hour == 18 && $0.minute == 0 })

        let d = try delivery("s10-upd-2", items: [reminderItem("claude.s10-rem", rev: 2, time: "07:30",
                                                              target: ["type": "meditation", "itemId": breathA])],
                             format: "hhhaven.delivery/2")
        let (after, result) = apply(d, to: first, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        let changed = planned(after, "claude.s10-rem")
        XCTAssertEqual(changed.count, 2, "je Wochentag weiter genau eine Anfrage")
        XCTAssertTrue(changed.allSatisfy { $0.hour == 7 && $0.minute == 30 }, "neue Uhrzeit geplant")
        XCTAssertEqual(Set(changed.map(\.reminderId)), Set(before.map(\.reminderId)), "dieselbe Erinnerung, ersetzt")
    }

    /// Verhalten: `item_withdraw` der Erinnerung entfernt jede geplante Mitteilung dafuer.
    func testWithdrawRemovesPlannedRequest() throws {
        let state = try applied([breathItem(breathA),
                                 reminderItem("claude.s10-rem", target: ["type": "meditation", "itemId": breathA])],
                                to: empty(), id: "s10-wd-1", format: "hhhaven.delivery/2")
        XCTAssertFalse(planned(state, "claude.s10-rem").isEmpty, "Gegenprobe: vorher geplant")
        let (after, result) = apply(try delivery("s10-wd-2", items: [withdrawal(item: "claude.s10-rem")]),
                                    to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        XCTAssertTrue(planned(after, "claude.s10-rem").isEmpty, "nach Ruecknahme nichts mehr geplant")
        XCTAssertEqual(after.presets.count, 1, "der Inhalt selbst bleibt")
    }
}
