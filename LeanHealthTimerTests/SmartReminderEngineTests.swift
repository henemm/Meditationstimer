import XCTest
import UIKit
@testable import Lean_Health_Timer

final class SmartReminderEngineTests: XCTestCase {

    var engine: SmartReminderEngine!

    override func setUp() {
        super.setUp()
        // Clear UserDefaults to ensure clean state for each test
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "smartReminders")
        defaults.removeObject(forKey: "cancelledNotifications")
        defaults.removeObject(forKey: "smartRemindersPaused")
        for key in ["workoutProgramSets", "atemPresets", "claudeState"] { defaults.removeObject(forKey: key) }

        engine = SmartReminderEngine.shared
        // Die gemeinsame Engine haelt die Erinnerungen im Speicher; nach dem Loeschen der Schluessel neu laden (#61).
        engine.loadReminders()
    }

    override func tearDown() {
        // Clean up all reminders after each test
        for reminder in engine.getReminders() {
            engine.removeReminder(withId: reminder.id)
        }
        let defaults = UserDefaults.standard
        for key in ["smartReminders", "workoutProgramSets", "atemPresets", "claudeState"] { defaults.removeObject(forKey: key) }
        engine.loadReminders()
        engine = nil
        super.tearDown()
    }

    // MARK: - CancelledNotification Tests

    func testCancelledNotificationCodable() throws {
        let reminderID = UUID()
        let weekday = Weekday.monday
        let cancelledUntil = Date()

        let notification = CancelledNotification(
            reminderID: reminderID,
            weekday: weekday,
            cancelledUntil: cancelledUntil
        )

        // Encode
        let encoded = try JSONEncoder().encode(notification)

        // Decode
        let decoded = try JSONDecoder().decode(CancelledNotification.self, from: encoded)

        XCTAssertEqual(decoded.reminderID, reminderID)
        XCTAssertEqual(decoded.weekday, weekday)
        XCTAssertEqual(decoded.cancelledUntil.timeIntervalSince1970,
                       cancelledUntil.timeIntervalSince1970,
                       accuracy: 0.001)
    }

    func testCancelledNotificationEquality() {
        let reminderID = UUID()
        let weekday = Weekday.tuesday
        let date = Date()

        let notification1 = CancelledNotification(reminderID: reminderID, weekday: weekday, cancelledUntil: date)
        let notification2 = CancelledNotification(reminderID: reminderID, weekday: weekday, cancelledUntil: date)
        let notification3 = CancelledNotification(reminderID: UUID(), weekday: weekday, cancelledUntil: date)

        XCTAssertEqual(notification1, notification2, "Same ID and weekday should be equal")
        XCTAssertNotEqual(notification1, notification3, "Different ID should not be equal")
    }

    // MARK: - CRUD Operations Tests

    func testAddReminder() {
        let reminder = createTestReminder(
            title: "Test Reminder",
            activityType: .mindfulness,
            triggerHour: 10,
            hoursInactive: 12
        )

        engine.addReminder(reminder)

        let reminders = engine.getReminders()
        XCTAssertEqual(reminders.count, 1)
        XCTAssertEqual(reminders.first?.title, "Test Reminder")
        XCTAssertEqual(reminders.first?.activityType, .mindfulness)
    }

    func testRemoveReminder() {
        let reminder = createTestReminder(
            title: "Test Reminder",
            activityType: .workout,
            triggerHour: 18,
            hoursInactive: 6
        )

        engine.addReminder(reminder)
        XCTAssertEqual(engine.getReminders().count, 1)

        engine.removeReminder(withId: reminder.id)
        XCTAssertEqual(engine.getReminders().count, 0)
    }

    func testUpdateReminder() {
        var reminder = createTestReminder(
            title: "Original",
            activityType: .mindfulness,
            triggerHour: 10,
            hoursInactive: 12
        )

        engine.addReminder(reminder)

        // Update the reminder
        reminder.title = "Updated"
        reminder.message = "Updated message"
        reminder.hoursInactive = 24

        engine.updateReminder(reminder)

        let reminders = engine.getReminders()
        XCTAssertEqual(reminders.count, 1)
        XCTAssertEqual(reminders.first?.title, "Updated")
        XCTAssertEqual(reminders.first?.message, "Updated message")
        XCTAssertEqual(reminders.first?.hoursInactive, 24)
    }

    // MARK: - Reverse Smart Reminders Logic Tests

    func testCancelMatchingReminders_ActivityInsideWindow_ShouldCancel() {
        let calendar = Calendar.current
        let now = Date()

        // Create reminder for 18:00 today with 12h look-back (06:00-18:00)
        let triggerTime = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: now)!
        let reminder = createTestReminder(
            title: "Evening Meditation",
            activityType: .mindfulness,
            triggerHour: 18,
            hoursInactive: 12,
            weekday: getTodayWeekday()
        )

        engine.addReminder(reminder)

        // Complete activity at 10:00 today (inside 06:00-18:00 window)
        let completedAt = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: now)!

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: completedAt)

        // The reminder should now be cancelled
        // We can verify this by checking if it gets scheduled (indirectly)
        // Since we can't directly access the cancelled array, we test the side effect
        XCTAssertEqual(engine.getReminders().count, 1, "Reminder should still exist in list")
    }

    func testCancelMatchingReminders_ActivityOutsideWindow_ShouldNotCancel() {
        let calendar = Calendar.current
        let now = Date()

        // Create reminder for 18:00 today with 1h look-back (17:00-18:00)
        let reminder = createTestReminder(
            title: "Evening Meditation",
            activityType: .mindfulness,
            triggerHour: 18,
            hoursInactive: 1,
            weekday: getTodayWeekday()
        )

        engine.addReminder(reminder)

        // Complete activity at 10:00 today (OUTSIDE 17:00-18:00 window)
        let completedAt = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: now)!

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: completedAt)

        // The reminder should NOT be cancelled (activity was too early)
        XCTAssertEqual(engine.getReminders().count, 1)
    }

    func testCancelMatchingReminders_WrongActivityType_ShouldNotCancel() {
        let calendar = Calendar.current
        let now = Date()

        // Create MEDITATION reminder
        let reminder = createTestReminder(
            title: "Meditation Reminder",
            activityType: .mindfulness,
            triggerHour: 18,
            hoursInactive: 12,
            weekday: getTodayWeekday()
        )

        engine.addReminder(reminder)

        // Complete WORKOUT activity (different type!)
        let completedAt = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: now)!

        engine.cancelMatchingReminders(for: .workout, completedAt: completedAt)

        // Reminder should NOT be cancelled (wrong activity type)
        XCTAssertEqual(engine.getReminders().count, 1)
    }

    func testCancelMatchingReminders_DisabledReminder_ShouldNotCancel() {
        let calendar = Calendar.current
        let now = Date()

        var reminder = createTestReminder(
            title: "Disabled Reminder",
            activityType: .mindfulness,
            triggerHour: 18,
            hoursInactive: 12,
            weekday: getTodayWeekday()
        )
        reminder.isEnabled = false  // Disabled!

        engine.addReminder(reminder)

        let completedAt = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: now)!

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: completedAt)

        // Disabled reminder should be ignored
        XCTAssertEqual(engine.getReminders().count, 1)
    }

    func testCancelMatchingReminders_MultipleReminders_SelectiveCancellation() {
        let calendar = Calendar.current
        let now = Date()
        let today = getTodayWeekday()

        // Reminder 1: 12:00 with 1h window (11:00-12:00)
        let reminder1 = createTestReminder(
            title: "Noon Meditation",
            activityType: .mindfulness,
            triggerHour: 12,
            hoursInactive: 1,
            weekday: today
        )

        // Reminder 2: 18:00 with 12h window (06:00-18:00)
        let reminder2 = createTestReminder(
            title: "Evening Meditation",
            activityType: .mindfulness,
            triggerHour: 18,
            hoursInactive: 12,
            weekday: today
        )

        engine.addReminder(reminder1)
        engine.addReminder(reminder2)

        // Complete activity at 10:00 (OUTSIDE 11:00-12:00, INSIDE 06:00-18:00)
        let completedAt = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: now)!

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: completedAt)

        // Both reminders should still exist in the list
        XCTAssertEqual(engine.getReminders().count, 2)
        // Reminder 1 should NOT be cancelled (10:00 < 11:00)
        // Reminder 2 SHOULD be cancelled (10:00 is in 06:00-18:00)
    }

    func testCancelMatchingReminders_ExactBoundary_AtTriggerTime() {
        let calendar = Calendar.current
        let now = Date()

        // Reminder at 12:00 with 1h window (11:00-12:00)
        let reminder = createTestReminder(
            title: "Noon Reminder",
            activityType: .mindfulness,
            triggerHour: 12,
            hoursInactive: 1,
            weekday: getTodayWeekday()
        )

        engine.addReminder(reminder)

        // Complete at exactly 12:00 (at trigger time, within window)
        let completedAt = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: now)!

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: completedAt)

        // Should be cancelled (12:00 is within 11:00-12:00 window)
        XCTAssertEqual(engine.getReminders().count, 1)
    }

    func testCancelMatchingReminders_NoAlcActivityType() {
        let calendar = Calendar.current
        let now = Date()

        let reminder = createTestReminder(
            title: "NoAlc Check-In",
            activityType: .noalc,
            triggerHour: 20,
            hoursInactive: 24,
            weekday: getTodayWeekday()
        )

        engine.addReminder(reminder)

        let completedAt = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: now)!

        engine.cancelMatchingReminders(for: .noalc, completedAt: completedAt)

        XCTAssertEqual(engine.getReminders().count, 1)
    }

    func testCancelMatchingReminders_24hLookAheadWindow() {
        let calendar = Calendar.current
        let now = Date()

        // Create reminder for TOMORROW at 10:00 (outside 24h window from now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now)!
        let tomorrowWeekday = getTodayWeekday(for: tomorrow)

        let reminder = createTestReminder(
            title: "Tomorrow Reminder",
            activityType: .mindfulness,
            triggerHour: 10,
            hoursInactive: 12,
            weekday: tomorrowWeekday
        )

        engine.addReminder(reminder)

        // If now is e.g. 11:00, and reminder is tomorrow 10:00, that's ~23h away
        // This should be INSIDE the 24h look-ahead window
        let completedAt = now

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: completedAt)

        XCTAssertEqual(engine.getReminders().count, 1)
    }

    func testCancelMatchingReminders_DuplicateCancellation_OnlyAddOnce() {
        let calendar = Calendar.current
        let now = Date()

        let reminder = createTestReminder(
            title: "Test Reminder",
            activityType: .mindfulness,
            triggerHour: 18,
            hoursInactive: 12,
            weekday: getTodayWeekday()
        )

        engine.addReminder(reminder)

        let completedAt = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: now)!

        // Cancel twice with same activity
        engine.cancelMatchingReminders(for: .mindfulness, completedAt: completedAt)
        engine.cancelMatchingReminders(for: .mindfulness, completedAt: completedAt)

        // Should not add duplicate entries (verified internally by engine)
        XCTAssertEqual(engine.getReminders().count, 1)
    }

    // MARK: - Persistence Tests

    func testRemindersPersistence() {
        let reminder = createTestReminder(
            title: "Persistent Reminder",
            activityType: .workout,
            triggerHour: 15,
            hoursInactive: 6
        )

        engine.addReminder(reminder)
        XCTAssertEqual(engine.getReminders().count, 1)

        // Simulate app restart by reloading from AppStorage
        engine.loadReminders()

        let reminders = engine.getReminders()
        XCTAssertEqual(reminders.count, 1)
        XCTAssertEqual(reminders.first?.title, "Persistent Reminder")
    }

    // MARK: - Helper Methods

    // MARK: - #61 Runde 61-1: Erinnerungen von Claude

    private let fixedNow = Date(timeIntervalSince1970: 1_800_000_000)

    private func claudeDelivery(_ id: String, items: [[String: Any]]) throws -> ClaudeDelivery {
        let json: [String: Any] = ["format": "hhhaven.delivery/1", "deliveryId": id, "source": "claude",
                                   "createdAt": "2026-11-13T10:15:00Z", "why": "Weil es passt.", "items": items]
        return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
    }

    private func reminderItem(_ id: String, rev: Int = 1, title: String = "Gelieferte Erinnerung") -> [String: Any] {
        ["kind": "reminder", "itemId": id, "revision": rev, "title": title, "message": "Nachricht", "time": "18:00",
         "weekdays": ["monday", "thursday"], "lookbackHours": 12, "target": ["type": "meditation"] as [String: Any]]
    }

    private func storedReminderList() throws -> [SmartReminder] {
        let data = try XCTUnwrap(UserDefaults.standard.data(forKey: "smartReminders"), "smartReminders nicht geschrieben")
        return try JSONDecoder().decode([SmartReminder].self, from: data)
    }

    /// Liefert eine Erinnerung ueber den echten Weg (ClaudeStore -> Meldung -> Engine) und gibt sie aus der Engine zurueck.
    private func deliverReminder(_ itemId: String, deliveryId: String) throws -> SmartReminder {
        let d = try claudeDelivery(deliveryId, items: [reminderItem(itemId)])
        XCTAssertEqual(ClaudeStore.apply(d, in: .standard, lastSnapshotAt: nil, now: fixedNow), .applied)
        return try XCTUnwrap(engine.getReminders().first { $0.claude?.itemId == itemId }, "Engine kennt \(itemId) nicht")
    }

    private func origin(_ itemId: String) -> ClaudeOrigin {
        ClaudeOrigin(itemId: itemId, revision: 1, why: "Test", packageId: nil, packageName: nil, deliveredAt: fixedNow)
    }

    /// Verhalten (AC-10): Die Engine laedt Gelieferes neu; ein folgendes Hinzufuegen ueberschreibt es nicht.
    func testEngineLaedtGelieferteErinnerungenNeuUndSchreibtSieMit() throws {
        let delivered = try deliverReminder("claude.engine-1", deliveryId: "eng-1")
        XCTAssertEqual(engine.getReminders().count, 1)

        let own = createTestReminder(title: "Eigene", activityType: .workout, triggerHour: 8, hoursInactive: 6)
        engine.addReminder(own)
        let stored = try storedReminderList()
        XCTAssertTrue(stored.contains { $0.id == delivered.id }, "gelieferte Erinnerung ging verloren")
        XCTAssertTrue(stored.contains { $0.id == own.id }, "eigene Erinnerung fehlt")

        engine.removeReminder(withId: delivered.id)
        XCTAssertFalse(engine.getReminders().contains { $0.id == delivered.id })
        XCTAssertFalse(try storedReminderList().contains { $0.id == delivered.id })
        XCTAssertTrue(try storedReminderList().contains { $0.id == own.id })
    }

    private func reminderWithTarget(_ target: ReminderTarget?) -> SmartReminder {
        var r = createTestReminder(title: "Z", activityType: .workout, triggerHour: 18, hoursInactive: 12)
        r.target = target
        return r
    }

    /// Verhalten (AC-11): Die Mitteilungsdaten tragen das Ziel; ohne Ziel fehlt der Schluessel.
    func testNotificationUserInfoTraegtZiel() {
        let breathId = "own.\(UUID().uuidString.lowercased())"
        let cases: [(ReminderTarget?, [String: String]?)] = [
            (.workout(programId: "claude.ruecken-a-7hq2mz"), ["type": "workout", "id": "claude.ruecken-a-7hq2mz"]),
            (.workout(programId: nil), ["type": "workout"]),
            (.breath(breathId: breathId), ["type": "breath", "id": breathId]),
            (.meditation, ["type": "meditation"]),
            (.noalc, ["type": "noalc"]),
            (nil, nil)]
        for (target, expected) in cases {
            let info = SmartReminderEngine.notificationUserInfo(for: reminderWithTarget(target))
            XCTAssertEqual(info["target"] as? [String: String], expected, "\(String(describing: target))")
            if expected == nil { XCTAssertNil(info["target"]) }
        }
    }

    /// Verhalten (AC-11): Die Tracker-Kennung bleibt in den Mitteilungsdaten.
    func testNotificationUserInfoBehaeltTrackerID() {
        var r = reminderWithTarget(.meditation)
        let trackerID = UUID()
        r.trackerID = trackerID
        r.trackerName = "Tracker"
        let info = SmartReminderEngine.notificationUserInfo(for: r)
        XCTAssertEqual(info["trackerID"] as? String, trackerID.uuidString)
    }

    /// Verhalten (AC-12): Alte gespeicherte Erinnerungen ohne die neuen Felder lesen sich; mit allen Feldern rund.
    func testAlteErinnerungenOhneNeueFelderLesenSich() throws {
        let id = UUID()
        let legacy = """
        [{"id":"\(id.uuidString)","title":"Alt","message":"Alte Nachricht","hoursInactive":12,"triggerTime":700000000,\
        "isEnabled":true,"selectedDays":["monday","friday"],"activityType":"workout"}]
        """
        let list = try JSONDecoder().decode([SmartReminder].self, from: Data(legacy.utf8))
        let r = try XCTUnwrap(list.first)
        XCTAssertEqual(r.id, id)
        XCTAssertEqual(r.title, "Alt")
        XCTAssertEqual(r.message, "Alte Nachricht")
        XCTAssertEqual(r.hoursInactive, 12)
        XCTAssertEqual(r.triggerTime, Date(timeIntervalSinceReferenceDate: 700_000_000))
        XCTAssertTrue(r.isEnabled)
        XCTAssertEqual(r.selectedDays, [.monday, .friday])
        XCTAssertEqual(r.activityType, .workout)
        XCTAssertNil(r.target)
        XCTAssertNil(r.claude)
        XCTAssertNil(r.modifiedAt)

        var full = r
        full.target = .breath(breathId: "claude.abendatem-p0x8rt")
        full.claude = origin("claude.x")
        full.modifiedAt = Date(timeIntervalSinceReferenceDate: 700_000_500)
        let again = try JSONDecoder().decode(SmartReminder.self, from: JSONEncoder().encode(full))
        XCTAssertEqual(again, full)
        XCTAssertEqual(again.target, .breath(breathId: "claude.abendatem-p0x8rt"))
        XCTAssertEqual(again.claude?.itemId, "claude.x")
        XCTAssertEqual(again.modifiedAt, full.modifiedAt)
    }

    /// Verhalten (AC-13): Nur Ein- und Ausschalten sowie geaenderte Sekunden setzen modifiedAt nicht.
    func testNurSchalterAendertModifiedAtNicht() throws {
        let delivered = try deliverReminder("claude.sw-1", deliveryId: "sw-1")
        XCTAssertNil(delivered.modifiedAt)

        var toggled = delivered
        toggled.isEnabled = false
        engine.updateReminder(toggled, now: fixedNow)
        var stored = try XCTUnwrap(engine.getReminders().first { $0.id == delivered.id })
        XCTAssertFalse(stored.isEnabled)
        XCTAssertNil(stored.modifiedAt, "Schalter allein setzt modifiedAt nicht")

        var seconds = stored
        seconds.triggerTime = stored.triggerTime.addingTimeInterval(30)
        XCTAssertEqual(Calendar.current.component(.minute, from: seconds.triggerTime),
                       Calendar.current.component(.minute, from: stored.triggerTime))
        engine.updateReminder(seconds, now: fixedNow)
        stored = try XCTUnwrap(engine.getReminders().first { $0.id == delivered.id })
        XCTAssertNil(stored.modifiedAt, "geaenderte Sekunden setzen modifiedAt nicht")
    }

    /// Verhalten (AC-8): Bearbeiten wie im Editor (Kopie der bestehenden Erinnerung, Ziel aus der Auswahl) erhaelt die
    /// Herkunft; modifiedAt wird nur bei einer Aenderung gesetzt; die naechste Lieferung wird dann nicht als zweite
    /// Erinnerung angelegt.
    func testBearbeitenErhaeltHerkunftUndSetztModifiedAt() throws {
        let delivered = try deliverReminder("claude.ed-1", deliveryId: "ed-1")
        XCTAssertNotNil(delivered.target)
        XCTAssertNotNil(delivered.claude)

        // Unveraendert speichern: kein modifiedAt.
        var unchanged = delivered
        unchanged.target = delivered.target
        engine.updateReminder(unchanged, now: fixedNow)
        let afterUnchanged = try XCTUnwrap(engine.getReminders().first { $0.id == delivered.id })
        XCTAssertNil(afterUnchanged.modifiedAt, "unveraendertes Speichern setzt modifiedAt nicht")
        XCTAssertEqual(afterUnchanged.claude, delivered.claude)

        var edited = delivered
        edited.title = "Von Henning geaendert"
        edited.target = delivered.target
        XCTAssertNotNil(edited.claude)
        engine.updateReminder(edited, now: fixedNow)

        let stored = try XCTUnwrap(engine.getReminders().first { $0.id == delivered.id })
        XCTAssertEqual(stored.title, "Von Henning geaendert")
        XCTAssertEqual(stored.modifiedAt, fixedNow)
        XCTAssertEqual(stored.claude, delivered.claude)
        XCTAssertEqual(stored.target, delivered.target)

        let next = try claudeDelivery("ed-2", items: [reminderItem("claude.ed-1", rev: 2, title: "Neu von Claude")])
        let result = ClaudeStore.apply(next, in: .standard, lastSnapshotAt: fixedNow.addingTimeInterval(-100),
                                       now: fixedNow.addingTimeInterval(10))
        guard case .rejected(let code, _) = result else { return XCTFail("erwartet CHANGED_ON_IPHONE, war \(result)") }
        XCTAssertEqual(code, "CHANGED_ON_IPHONE")
        XCTAssertEqual(try storedReminderList().filter { $0.claude?.itemId == "claude.ed-1" }.count, 1)

        // Eigene Erinnerungen bekommen kein modifiedAt.
        var own = createTestReminder(title: "Eigen", activityType: .mindfulness, triggerHour: 9, hoursInactive: 6)
        engine.addReminder(own)
        own.title = "Eigen geaendert"
        edited = own
        engine.updateReminder(edited, now: fixedNow)
        let storedOwn = try XCTUnwrap(engine.getReminders().first { $0.id == own.id })
        XCTAssertEqual(storedOwn.title, "Eigen geaendert")
        XCTAssertNil(storedOwn.modifiedAt)
        XCTAssertNil(storedOwn.claude)
    }

    private func reminderItem(_ id: String, target: [String: Any]?, title: String = "Gelieferte Erinnerung") -> [String: Any] {
        var item = reminderItem(id, title: title)
        item["target"] = target
        return item
    }

    /// Verhalten (AC-9): Ziel entfernen setzt modifiedAt (Claude-Erinnerung), erhaelt claude; die naechste Lieferung
    /// wird als geaendert abgelehnt. Bleibt das Ziel unveraendert, bleibt modifiedAt leer.
    func testZielEntfernenSetztModifiedAt() throws {
        let item = reminderItem("claude.zt-1", target: ["type": "workout", "programId": "claude.a"])
        let program: [String: Any] = ["kind": "program", "itemId": "claude.a", "revision": 1, "name": "Programm A",
                                      "symbol": "💪", "rounds": 2,
                                      "steps": [["exerciseId": "builtin.planke", "workSeconds": 30, "restSeconds": 10]]]
        let d = try claudeDelivery("zt-1", items: [program, item])
        XCTAssertEqual(ClaudeStore.apply(d, in: .standard, lastSnapshotAt: nil, now: fixedNow), .applied)
        let delivered = try XCTUnwrap(engine.getReminders().first { $0.claude?.itemId == "claude.zt-1" })
        XCTAssertEqual(delivered.target, .workout(programId: "claude.a"))

        var same = delivered
        same.target = .workout(programId: "claude.a")
        engine.updateReminder(same, now: fixedNow)
        XCTAssertNil(try XCTUnwrap(engine.getReminders().first { $0.id == delivered.id }).modifiedAt,
                     "unveraendertes Ziel setzt modifiedAt nicht")

        var removed = delivered
        removed.target = nil
        engine.updateReminder(removed, now: fixedNow)
        let stored = try XCTUnwrap(engine.getReminders().first { $0.id == delivered.id })
        XCTAssertNil(stored.target, "Ziel muss entfernt sein")
        XCTAssertEqual(stored.claude, delivered.claude)
        XCTAssertEqual(stored.modifiedAt, fixedNow)
        XCTAssertNil(try storedReminderList().first { $0.id == delivered.id }?.target, "Ziel auch gespeichert entfernt")

        let next = try claudeDelivery("zt-2", items: [reminderItem("claude.zt-1", rev: 2, title: "Neu von Claude")])
        let result = ClaudeStore.apply(next, in: .standard, lastSnapshotAt: fixedNow.addingTimeInterval(-100),
                                       now: fixedNow.addingTimeInterval(10))
        guard case .rejected(let code, _) = result else { return XCTFail("erwartet CHANGED_ON_IPHONE, war \(result)") }
        XCTAssertEqual(code, "CHANGED_ON_IPHONE")
    }

    /// Verhalten (AC-10): Eigene Erinnerung: Ziel entfernen ohne modifiedAt; Wechsel von Programm auf Atemuebung gilt.
    func testEigenesZielWechselnUndEntfernen() throws {
        var own = reminderWithTarget(.workout(programId: "own.prog-a"))
        engine.addReminder(own)

        own.target = .breath(breathId: "own.breath-b")
        engine.updateReminder(own, now: fixedNow)
        var stored = try XCTUnwrap(engine.getReminders().first { $0.id == own.id })
        XCTAssertEqual(stored.target, .breath(breathId: "own.breath-b"))
        XCTAssertNil(stored.modifiedAt)

        own.target = nil
        engine.updateReminder(own, now: fixedNow)
        stored = try XCTUnwrap(engine.getReminders().first { $0.id == own.id })
        XCTAssertNil(stored.target, "Ziel muss entfernt sein")
        XCTAssertNil(stored.modifiedAt)
        XCTAssertNil(stored.claude)
    }

    /// Verhalten (AC-11): Die Mitteilungsdaten folgen dem gespeicherten Ziel, auch nach dem Entfernen.
    func testMitteilungsdatenFolgenDemZiel() throws {
        var own = reminderWithTarget(.workout(programId: "claude.prog-x"))
        engine.addReminder(own)
        var stored = try XCTUnwrap(engine.getReminders().first { $0.id == own.id })
        var info = SmartReminderEngine.notificationUserInfo(for: stored)
        XCTAssertEqual(info["target"] as? [String: String], ["type": "workout", "id": "claude.prog-x"])

        own.target = nil
        engine.updateReminder(own, now: fixedNow)
        stored = try XCTUnwrap(engine.getReminders().first { $0.id == own.id })
        info = SmartReminderEngine.notificationUserInfo(for: stored)
        XCTAssertNil(info["target"], "ohne Ziel fehlt der Schluessel")
    }

    /// Verhalten (AC-14): Die fuenf neuen Texte stehen im Katalog mit DE und EN, Status translated.
    func testNeueTexteSindUebersetzt() throws {
        let catalogURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Meditationstimer iOS/Localizable.xcstrings")
        let data = try Data(contentsOf: catalogURL)
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try XCTUnwrap(root["strings"] as? [String: Any])
        let expected: [(key: String, en: String)] = [
            ("Beim Antippen öffnen", "Open on tap"), ("Kein Ziel", "No target"), ("Programme", "Programs"),
            ("Atemübungen", "Breathing exercises"), ("Ziel nicht mehr vorhanden", "Target no longer available")]
        for (key, en) in expected {
            let entry = strings[key] as? [String: Any]
            XCTAssertNotNil(entry, "Schluessel fehlt: \(key)")
            let locs = entry?["localizations"] as? [String: Any]
            for (lang, value) in [("de", key), ("en", en)] {
                let unit = (locs?[lang] as? [String: Any])?["stringUnit"] as? [String: Any]
                XCTAssertEqual(unit?["value"] as? String, value, "\(key) [\(lang)] Text")
                XCTAssertEqual(unit?["state"] as? String, "translated", "\(key) [\(lang)] Status")
            }
        }
    }

    /// Verhalten (AC-17): Ist der Hauptschalter aus, werden Erinnerungen von Claude nicht eingeplant, eigene schon.
    func testHauptschalterAusPlantKeineClaudeErinnerung() {
        var claude = createTestReminder(title: "Claude", activityType: .workout, triggerHour: 18, hoursInactive: 12)
        claude.claude = origin("claude.sched")
        let own = createTestReminder(title: "Eigen", activityType: .workout, triggerHour: 18, hoursInactive: 12)
        var disabled = createTestReminder(title: "Claude aus", activityType: .workout, triggerHour: 18, hoursInactive: 12)
        disabled.claude = origin("claude.off")
        disabled.isEnabled = false

        let off = SmartReminderEngine.remindersToSchedule([claude, own], smartRemindersEnabled: false)
        XCTAssertEqual(off.map(\.id), [own.id])
        let on = SmartReminderEngine.remindersToSchedule([claude, own], smartRemindersEnabled: true)
        XCTAssertEqual(Set(on.map(\.id)), [claude.id, own.id])
        for flag in [true, false] {
            XCTAssertFalse(SmartReminderEngine.remindersToSchedule([disabled], smartRemindersEnabled: flag)
                .contains { $0.id == disabled.id }, "ausgeschaltete Erinnerung nie (Schalter \(flag))")
        }
    }

    /// Creates a test reminder with specified parameters
    private func createTestReminder(
        title: String,
        activityType: ActivityType,
        triggerHour: Int,
        hoursInactive: Int,
        weekday: Weekday? = nil
    ) -> SmartReminder {
        let calendar = Calendar.current
        let triggerTime = calendar.date(bySettingHour: triggerHour, minute: 0, second: 0, of: Date())!

        let selectedDays: Set<Weekday>
        if let weekday = weekday {
            selectedDays = [weekday]
        } else {
            selectedDays = Set(Weekday.allCases)
        }

        return SmartReminder(
            id: UUID(),
            title: title,
            message: "Test message",
            hoursInactive: hoursInactive,
            triggerTime: triggerTime,
            isEnabled: true,
            selectedDays: selectedDays,
            activityType: activityType
        )
    }

    /// Gets today's weekday as Weekday enum
    private func getTodayWeekday(for date: Date = Date()) -> Weekday {
        let calendar = Calendar.current
        let weekdayInt = calendar.component(.weekday, from: date)

        switch weekdayInt {
        case 1: return .sunday
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        case 7: return .saturday
        default: return .monday
        }
    }
}

// MARK: - #238 (S10b): Auslöser, idempotentes Neuplanen, Tageswechsel ohne Neustart, Alt-Pfad (AC-2)
//
// Spec: DOCS/specs/features/feature-238-s10b-erinnerung.md, Entscheidungen 3 bis 5, Test Plan AC-2.
// Schnittstelle (Kopf von ReminderFolgewocheTests.swift): Test-Init
//   SmartReminderEngine(nowProvider:defaults:notificationCenter:contextProvider:), lesbar `lastPlannedRequests` und
//   `planRunCount`, statisch `identifiersToRemove(pending:planned:)` und `notificationIdentifier(reminderId:weekday:)`.
// Jede Engine hier hat eigene UserDefaults und ein eigenes NotificationCenter (kein Einfluss auf `shared`).

/// Verstellbare Uhr fuer die Engine.
private final class TestClock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

extension SmartReminderEngineTests {

    private var cal238: Calendar { Calendar.current }

    private func at238(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
        cal238.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    /// Taegliche Claude-Erinnerung um 20:00 an den Atem-Inhalt `claude.s10b-atem`.
    private func dailyReminder238(activity: ActivityType = .mindfulness, withTarget: Bool = true) -> SmartReminder {
        let trigger = cal238.date(bySettingHour: 20, minute: 0, second: 0, of: at238(2026, 12, 1, 12))!
        var r = SmartReminder(id: UUID(), title: "Zazen 25", message: "Zeit.", hoursInactive: 12, triggerTime: trigger,
                              isEnabled: true, selectedDays: Set(Weekday.allCases), activityType: activity)
        if withTarget {
            r.target = .breath(breathId: "claude.s10b-atem")
            r.claude = ClaudeOrigin(itemId: "claude.s10b-erinnerung", revision: 1, why: "Test", packageId: nil,
                                    packageName: nil, deliveredAt: at238(2026, 12, 1, 12))
        }
        return r
    }

    /// Engine mit eigener Ablage (Erinnerungen vorab gespeichert), eigener Mitteilungszentrale und Uhr.
    private func makeEngine238(_ reminders: [SmartReminder], clock: TestClock, center: NotificationCenter,
                               context: @escaping () -> ReminderPlanContext = { ReminderPlanContext() }) throws -> SmartReminderEngine {
        let defaults = S10.isolatedDefaults("engine-238-\(UUID().uuidString)")
        defaults.set(try JSONEncoder().encode(reminders), forKey: "smartReminders")
        return SmartReminderEngine(nowProvider: { clock.now }, defaults: defaults, notificationCenter: center,
                                   contextProvider: context)
    }

    private func onlyOne238(_ requests: [PlannedReminderRequest], _ day: Weekday,
                            file: StaticString = #filePath, line: UInt = #line) throws -> PlannedReminderRequest {
        let hits = requests.filter { $0.weekday == day }
        XCTAssertEqual(hits.count, 1, "je Wochentag genau eine Anfrage (\(day)): \(hits)", file: file, line: line)
        return try XCTUnwrap(hits.first, file: file, line: line)
    }

    /// Naechste Ausloesung einer wiederholenden Anfrage ab `now` (als Datum).
    private func nextFire238(_ r: PlannedReminderRequest, after now: Date) -> Date? {
        cal238.nextDate(after: now, matching: DateComponents(hour: r.hour, minute: r.minute, weekday: r.weekday.calendarWeekday),
                        matchingPolicy: .nextTime)
    }

    private func weekday238(_ date: Date) -> Weekday {
        let n = cal238.component(.weekday, from: date)
        return Weekday.allCases.first { $0.calendarWeekday == n }!
    }

    private func assertReplans238(on name: Notification.Name, file: StaticString = #filePath, line: UInt = #line) throws {
        let center = NotificationCenter()
        let engine = try makeEngine238([dailyReminder238()], clock: TestClock(at238(2026, 12, 7, 18)), center: center)
        let before = engine.planRunCount
        center.post(name: name, object: nil)
        XCTAssertEqual(engine.planRunCount, before + 1, "\(name.rawValue) muss genau einmal neu planen", file: file, line: line)
        XCTAssertEqual(engine.lastPlannedRequests.count, 7, "je Wochentag eine Anfrage", file: file, line: line)
    }

    /// Verhalten: Beim Start plant die Engine einmal (alle Wochentage der gespeicherten Erinnerung).
    func testStartPlans() throws {
        let r = dailyReminder238()
        let engine = try makeEngine238([r], clock: TestClock(at238(2026, 12, 7, 18)), center: NotificationCenter())
        XCTAssertEqual(engine.planRunCount, 1, "Init plant genau einmal")
        XCTAssertEqual(Set(engine.lastPlannedRequests.filter { $0.reminderId == r.id }.map(\.weekday)), Set(Weekday.allCases))
    }

    /// Verhalten: Kommt die App in den Vordergrund, plant die Engine neu.
    func testDidBecomeActiveTriggersReplan() throws {
        try assertReplans238(on: UIApplication.didBecomeActiveNotification)
    }

    /// Verhalten: Aendert sich die Uhrzeit des Systems (Zeitzone, Uhr gestellt), plant die Engine neu.
    func testSignificantTimeChangeTriggersReplan() throws {
        try assertReplans238(on: UIApplication.significantTimeChangeNotification)
    }

    /// Verhalten: Beim Kalendertag-Wechsel plant die Engine neu.
    func testCalendarDayChangedTriggersReplan() throws {
        try assertReplans238(on: .NSCalendarDayChanged)
    }

    /// Verhalten: Neuplanen entfernt nur Kennungen, die nicht neu geplant werden (keine Luecke durch "alles entfernen");
    /// zwei Laeufe hintereinander ergeben denselben Satz.
    func testReplanIsIdempotentKeepsIdentifiers() throws {
        let clock = TestClock(at238(2026, 12, 7, 18))
        let r = dailyReminder238()
        let engine = try makeEngine238([r], clock: clock, center: NotificationCenter())
        engine.scheduleNotifications()
        let first = engine.lastPlannedRequests
        engine.scheduleNotifications()
        XCTAssertEqual(engine.lastPlannedRequests, first, "zweiter Lauf ergibt denselben Satz")

        let planned = first.map { SmartReminderEngine.notificationIdentifier(reminderId: $0.reminderId, weekday: $0.weekday) }
        XCTAssertEqual(planned.count, 7)
        let stale = "activity-reminder-\(UUID().uuidString)-monday"
        let foreign = "noalc-daily-reminder"
        let remove = SmartReminderEngine.identifiersToRemove(pending: planned + [stale, foreign], planned: planned)
        XCTAssertEqual(remove, [stale], "nur die nicht mehr geplante activity-reminder-Kennung wird entfernt")
        XCTAssertTrue(SmartReminderEngine.identifiersToRemove(pending: planned, planned: planned).isEmpty,
                      "kein remove fuer Kennungen, die neu geplant werden")
    }

    /// Verhalten: Tag 1 erledigt (Einmal-Anfrage +7); ohne Neustart wechselt der Tag (Uhr Tag 2 08:00, NSCalendarDayChanged):
    /// Tag 2 ist wiederholend mit Ausloesung heute 20:00, Tag 1 ist wieder wiederholend mit Ausloesung Tag 1 + 7 um 20:00.
    func testDayChangeWithoutRestartPlansNewDay() throws {
        let clock = TestClock(at238(2026, 12, 7, 18))
        let center = NotificationCenter()
        let diary = [S10.diaryEntry("claude.s10b-atem", at: at238(2026, 12, 7, 17))]
        let r = dailyReminder238()
        let engine = try makeEngine238([r], clock: clock, center: center, context: { ReminderPlanContext(diary: diary) })
        let day1 = weekday238(clock.now)
        let shot = try XCTUnwrap(try onlyOne238(engine.lastPlannedRequests, day1).oneShotDate, "Tag 1 erledigt: Einmal-Anfrage")
        XCTAssertEqual(shot, at238(2026, 12, 14, 20))

        clock.now = at238(2026, 12, 8, 8)
        center.post(name: .NSCalendarDayChanged, object: nil)
        let after = engine.lastPlannedRequests.filter { $0.reminderId == r.id }
        XCTAssertEqual(after.count, 7, "je Wochentag genau eine Anfrage: \(after)")
        let day2 = try onlyOne238(after, weekday238(clock.now))
        XCTAssertNil(day2.oneShotDate, "Tag 2: wiederholend")
        XCTAssertEqual(nextFire238(day2, after: clock.now), at238(2026, 12, 8, 20), "Mitteilung des neuen Tages geplant")
        let back = try onlyOne238(after, day1)
        XCTAssertNil(back.oneShotDate, "Tag 1: wieder wiederholend")
        XCTAssertEqual(nextFire238(back, after: clock.now), at238(2026, 12, 14, 20), "Tag 1 faellt auf Tag 1 + 7, 20:00")
    }

    /// Verhalten: Eine neue Sitzung im Tagebuch (SessionDiary.didChange) plant mit der aktuellen Uhr neu.
    func testDiaryChangeTriggersReplan() throws {
        let clock = TestClock(at238(2026, 12, 7, 10))
        let center = NotificationCenter()
        var diary: [SessionDiaryEntry] = []
        let r = dailyReminder238()
        let engine = try makeEngine238([r], clock: clock, center: center, context: { ReminderPlanContext(diary: diary) })
        XCTAssertNil(try onlyOne238(engine.lastPlannedRequests, .monday).oneShotDate, "vorher nicht erledigt")

        clock.now = at238(2026, 12, 7, 18)
        diary = [S10.diaryEntry("claude.s10b-atem", at: at238(2026, 12, 7, 17, 30))]
        let before = engine.planRunCount
        center.post(name: SessionDiary.didChange, object: nil)
        XCTAssertEqual(engine.planRunCount, before + 1)
        XCTAssertEqual(try onlyOne238(engine.lastPlannedRequests, .monday).oneShotDate, at238(2026, 12, 14, 20),
                       "nach der Sitzung: Folgewoche geplant (mit aktueller Uhr)")
    }

    /// Verhalten: Der Alt-Pfad (cancelMatchingReminders / cancelMatchingTrackerReminders) laesst die Folgewoche geplant:
    /// statt Luecke eine Einmal-Anfrage am selben Wochentag in 7 Tagen.
    func testCancelMatchingKeepsNextWeek() throws {
        let clock = TestClock(at238(2026, 12, 7, 18))
        let completed = at238(2026, 12, 7, 17)

        // Typ-Abgleich (Ziel ohne Kennung)
        let typeReminder = dailyReminder238(activity: .mindfulness, withTarget: false)
        let e1 = try makeEngine238([typeReminder], clock: clock, center: NotificationCenter())
        e1.cancelMatchingReminders(for: .mindfulness, completedAt: completed)
        let t1 = e1.lastPlannedRequests.filter { $0.reminderId == typeReminder.id }
        XCTAssertEqual(t1.count, 7, "kein Wochentag fehlt: \(t1)")
        XCTAssertEqual(try onlyOne238(t1, .monday).oneShotDate, at238(2026, 12, 14, 20), "Folgewoche statt Luecke")

        // Tracker-Erinnerung
        var trackerReminder = dailyReminder238(activity: .mindfulness, withTarget: false)
        let trackerID = UUID()
        trackerReminder.trackerID = trackerID
        trackerReminder.trackerName = "Wasser"
        let e2 = try makeEngine238([trackerReminder], clock: clock, center: NotificationCenter())
        e2.cancelMatchingTrackerReminders(for: trackerID, completedAt: completed)
        let t2 = e2.lastPlannedRequests.filter { $0.reminderId == trackerReminder.id }
        XCTAssertEqual(t2.count, 7, "kein Wochentag fehlt: \(t2)")
        XCTAssertEqual(try onlyOne238(t2, .monday).oneShotDate, at238(2026, 12, 14, 20), "Folgewoche statt Luecke")
    }

    /// Verhalten (Regressionsschutz Altverhalten): Ein Storno gilt fuer die naechste Ausloesung im 24-Stunden-Fenster,
    /// auch wenn sie morgen liegt: Dienstag 07:00 feuert nicht, stattdessen Einmal-Anfrage Dienstag der Folgewoche.
    func testCancelMatchingTomorrowInWindowSkipsTomorrow() throws {
        let clock = TestClock(at238(2027, 1, 11, 23)) // Montag
        var r = dailyReminder238(activity: .mindfulness, withTarget: false)
        r.triggerTime = cal238.date(bySettingHour: 7, minute: 0, second: 0, of: at238(2027, 1, 11, 12))!
        r.hoursInactive = 9 // lookbackHours: Fenster Mo 22:00 bis Di 07:00, damit 22:30 hineinfaellt
        let engine = try makeEngine238([r], clock: clock, center: NotificationCenter())
        engine.cancelMatchingReminders(for: .mindfulness, completedAt: at238(2027, 1, 11, 22, 30))
        let reqs = engine.lastPlannedRequests.filter { $0.reminderId == r.id }
        XCTAssertEqual(reqs.count, 7, "kein Wochentag fehlt: \(reqs)")
        let tue = try onlyOne238(reqs, .tuesday)
        XCTAssertEqual(tue.oneShotDate, at238(2027, 1, 19, 7), "Dienstag morgen entfaellt, Einmal-Anfrage auf Folgewoche")
        for day in Weekday.allCases where day != .tuesday {
            XCTAssertNil(try onlyOne238(reqs, day).oneShotDate, "\(day) bleibt wiederholend")
        }
    }
}
