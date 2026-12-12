//
//  ReminderCenterTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #229 Runde 5 (S12 Restabschluss, Epic #160): Kappung auf 60 am Center selbst belegt, Zeitrennen zweier Planlaeufe
//  geschlossen.
//  Spec: DOCS/specs/features/feature-229-7-kappung-poster.md, Entscheidung 1, AC-8 bis AC-11 (Issue AC-38, AC-39).
//
//  Gezaehlt wird hier am Center (jeder echte `add`-Aufruf, Bestand, Hoechststand), nicht an `lastScheduledRequests`.
//
//  Vorgegebene Schnittstelle (der Developer baut genau diese in SmartReminderEngine.swift; Namen verbindlich):
//
//    protocol ReminderNotificationCenter: AnyObject {
//        func pendingIdentifiers(_ completion: @escaping ([String]) -> Void)
//        func removePending(identifiers: [String])
//        func add(_ request: UNNotificationRequest, completion: @escaping (Error?) -> Void)
//    }
//    extension UNUserNotificationCenter: ReminderNotificationCenter { ... }   // Adapter in der App
//
//    // neuer letzter init-Parameter, Vorgabe echtes Center:
//    SmartReminderEngine(nowProvider:defaults:notificationCenter:contextProvider:reminderCenter:)
//        // reminderCenter: ReminderNotificationCenter = UNUserNotificationCenter.current()
//
//  Verhalten: `scheduleNotifications()` plant synchron (`lastScheduledRequests`, `planRunCount` wie bisher). Das Anwenden
//  (pendingIdentifiers -> removePending der veralteten `activity-reminder-*` -> add je Anfrage) laeuft serialisiert auf dem
//  Hauptthread: Laeuft schon ein Anwenden, wird genau ein Folgelauf vorgemerkt, der den dann neuesten Plan nimmt. Ein Lauf
//  endet erst, wenn alle add-Rueckmeldungen da sind, auch bei Fehler.
//
//  Die Engine darf intern per `DispatchQueue.main.async` springen; die Tests drehen deshalb den RunLoop bis zu einer Bedingung
//  (Zeitgrenze 5 s) statt sofort zu pruefen. Der Planungs-Neustart wird per Post von `.claudeStoreDidChange` auf dem
//  eingespeisten `NotificationCenter` ausgeloest (die Engine laedt dann `smartReminders` aus den Defaults neu und plant).
//
//  Feste Uhr: Montag 7.12.2026 18:00 mit `Calendar.current` (wie die Engine), nie die Echtzeit.
//

import XCTest
import UserNotifications
@testable import Lean_Health_Timer

/// Fake-Center: Bestand als Menge von Kennungen, zaehlt Aufrufe, merkt den Hoechststand. Rueckmeldungen synchron auf dem
/// Hauptthread. Modus "zurueckhalten": `pendingIdentifiers` liefert erst bei `release()`, und zwar den Bestand zum Zeitpunkt
/// der Anfrage (so entsteht das echte Zeitrennen). Modus "add-Fehler": jede add-Rueckmeldung mit NSError, Kennung bleibt aus.
final class FakeReminderCenter: ReminderNotificationCenter {
    private(set) var pending: Set<String> = []
    private(set) var addCount = 0
    private(set) var pendingQueryCount = 0
    private(set) var maxPending = 0
    var holdPendingQueries = false
    var failAdds = false
    private var held: [(snapshot: [String], completion: ([String]) -> Void)] = []

    var waitingCount: Int { held.count }

    func pendingIdentifiers(_ completion: @escaping ([String]) -> Void) {
        pendingQueryCount += 1
        let snapshot = Array(pending)
        if holdPendingQueries { held.append((snapshot, completion)) } else { completion(snapshot) }
    }

    func removePending(identifiers: [String]) {
        pending.subtract(identifiers)
    }

    func add(_ request: UNNotificationRequest, completion: @escaping (Error?) -> Void) {
        addCount += 1
        if failAdds {
            completion(NSError(domain: "FakeReminderCenter", code: 1, userInfo: nil))
            return
        }
        pending.insert(request.identifier)   // gleiche Kennung ersetzt
        maxPending = max(maxPending, pending.count)
        completion(nil)
    }

    /// Gibt alle zurueckgehaltenen Rueckmeldungen frei (jede mit dem Bestand zum Zeitpunkt ihrer Anfrage).
    func release() {
        let waiting = held
        held = []
        for entry in waiting { entry.completion(entry.snapshot) }
    }
}

final class ReminderCenterTests: XCTestCase {

    private let allDays = Set(Weekday.allCases)
    private let doneContent = "claude.center-erledigt"
    private let local = Calendar.current
    private var now: Date { local.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 18))! }

    // MARK: - Hilfen

    private func trigger(_ hour: Int) -> Date {
        local.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: hour))!
    }

    /// `n` eigene taegliche Erinnerungen ohne Ziel (offen), jede mit neuer UUID.
    private func ownDaily(_ n: Int, hour: Int = 8) -> [SmartReminder] {
        (0..<n).map { i in
            SmartReminder(id: UUID(), title: "Eigene \(i)", message: "Eigene Erinnerung.", hoursInactive: 12,
                          triggerTime: trigger(hour), isEnabled: true, selectedDays: allDays, activityType: .mindfulness)
        }
    }

    /// `n` Claude-Erinnerungen taeglich um 20 Uhr, Inhalt `doneContent` (heute erledigt laut Tagebuch).
    private func claudeDaily(_ n: Int) -> [SmartReminder] {
        (0..<n).map { _ in
            var r = SmartReminder(id: UUID(), title: "Kappung", message: "Zeit.", hoursInactive: 12, triggerTime: trigger(20),
                                  isEnabled: true, selectedDays: allDays, activityType: .mindfulness)
            r.target = .breath(breathId: doneContent)
            r.claude = ClaudeOrigin(itemId: "claude.center-\(r.id.uuidString.prefix(8))", revision: 1, why: "Test",
                                    packageId: nil, packageName: nil, deliveredAt: trigger(20))
            return r
        }
    }

    private func store(_ reminders: [SmartReminder], in defaults: UserDefaults) throws {
        defaults.set(try JSONEncoder().encode(reminders), forKey: "smartReminders")
    }

    private func id(_ r: PlannedReminderRequest) -> String {
        SmartReminderEngine.notificationIdentifier(reminderId: r.reminderId, weekday: r.weekday, week: r.week)
    }

    private func scheduledIds(_ engine: SmartReminderEngine) -> Set<String> {
        Set(engine.lastScheduledRequests.map(id))
    }

    /// Dreht den Haupt-RunLoop, bis `condition` gilt oder die Zeitgrenze ablaeuft; gibt das Ergebnis der Bedingung zurueck.
    @discardableResult
    private func spin(timeout: TimeInterval = 5, until condition: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while !condition() && Date() < end {
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }
        return condition()
    }

    /// Laesst ausstehende Hauptthread-Bloecke der Engine ablaufen (ohne Bedingung).
    private func drain(_ seconds: TimeInterval = 0.3) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    /// Gibt zurueckgehaltene Rueckmeldungen frei, bis keine mehr wartet (Folgelaeufe fragen erneut an).
    private func releaseUntilQuiet(_ fake: FakeReminderCenter, rounds: Int = 10) {
        for _ in 0..<rounds {
            drain()
            if fake.waitingCount == 0 { return }
            fake.release()
        }
        drain()
    }

    private struct Setup {
        let engine: SmartReminderEngine
        let fake: FakeReminderCenter
        let defaults: UserDefaults
        let center: NotificationCenter
    }

    /// Engine mit Fake-Center, fester Uhr und eigenem NotificationCenter. `initial` steht vor dem `init` in den Defaults
    /// (der `init` plant selbst); danach laeuft der erste Lauf ohne Zurueckhalten zu Ende.
    private func makeEngine(initial: [SmartReminder] = [], diary: [SessionDiaryEntry] = []) throws -> Setup {
        let fixedNow = now
        let defaults = S10.isolatedDefaults("center-229-\(UUID().uuidString)")
        try store(initial, in: defaults)
        let center = NotificationCenter()
        let fake = FakeReminderCenter()
        let engine = SmartReminderEngine(nowProvider: { fixedNow }, defaults: defaults, notificationCenter: center,
                                         contextProvider: { ReminderPlanContext(diary: diary) }, reminderCenter: fake)
        releaseUntilQuiet(fake)
        return Setup(engine: engine, fake: fake, defaults: defaults, center: center)
    }

    /// Neuer Plan in die Defaults, dann Planungs-Neustart per Post.
    private func replan(_ s: Setup, with reminders: [SmartReminder]) throws {
        try store(reminders, in: s.defaults)
        s.center.post(name: .claudeStoreDidChange, object: nil)
    }

    // MARK: - AC-8 (Issue AC-38): Kappung am Center gezaehlt

    /// Verhalten: Sechs Claude-Erinnerungen taeglich (heute erledigt) plus vier eigene taegliche ergeben ungekappt 70 Anfragen.
    /// Beim Center kommen fuer diesen Lauf hoechstens 60 `add`-Aufrufe an, der Bestand liegt nie ueber 60, und am Ende steht
    /// genau das an, was die Engine als `lastScheduledRequests` geplant hat.
    func test_capAtCenter_sixClaudePlusFourOwnDaily_atMostSixtyAddsAndPending() throws {
        let diary = [S10.diaryEntry(doneContent, at: local.date(byAdding: .hour, value: -1, to: now)!)]
        let s = try makeEngine(initial: claudeDaily(6) + ownDaily(4), diary: diary)
        spin { s.fake.addCount > 0 }

        XCTAssertFalse(s.engine.lastScheduledRequests.isEmpty, "Aufbau: die Engine plant Anfragen")
        XCTAssertGreaterThan(s.fake.addCount, 0, "das Center hat keinen einzigen add-Aufruf bekommen")
        XCTAssertLessThanOrEqual(s.fake.addCount, 60, "add-Aufrufe am Center: \(s.fake.addCount), erlaubt hoechstens 60")
        XCTAssertLessThanOrEqual(s.fake.pending.count, 60, "Endbestand am Center: \(s.fake.pending.count)")
        XCTAssertLessThanOrEqual(s.fake.maxPending, 60, "Hoechststand am Center: \(s.fake.maxPending)")
        XCTAssertEqual(s.fake.pending, scheduledIds(s.engine), "Endbestand = Kennungen aus lastScheduledRequests")
    }

    // MARK: - AC-9 (Issue AC-38): Standard bleibt das echte Center

    /// Verhalten: Ohne eingespeistes Center laesst sich die Engine wie bisher anlegen (Vorgabe `UNUserNotificationCenter.current()`),
    /// und `UNUserNotificationCenter` erfuellt die Schnittstelle ohne Umweg.
    func test_defaultInit_withoutReminderCenter_usesRealCenter() {
        let center: ReminderNotificationCenter = UNUserNotificationCenter.current()
        XCTAssertTrue(center === UNUserNotificationCenter.current(), "das echte Center erfuellt die Schnittstelle selbst")

        let defaults = S10.isolatedDefaults("center-229-standard-\(UUID().uuidString)")
        let fixedNow = now
        let engine = SmartReminderEngine(nowProvider: { fixedNow }, defaults: defaults, notificationCenter: NotificationCenter(),
                                         contextProvider: { ReminderPlanContext(diary: []) })
        XCTAssertTrue(engine.lastScheduledRequests.isEmpty, "ohne Erinnerungen wird nichts geplant")
    }

    // MARK: - AC-10 (Issue AC-39): Zeitrennen zweier Planlaeufe

    /// Verhalten: Lauf 1 (Plan A, neun eigene taegliche, gekappt auf 60) wartet auf die Rueckmeldung "anstehende Kennungen";
    /// dazwischen kommt Lauf 2 mit Plan B (neun andere eigene taegliche). Nach der Freigabe stehen nie mehr als 60 an, und der
    /// Endbestand ist genau der neueste Plan B (nichts von A bleibt liegen, nichts doppelt).
    func test_race_secondPlanDuringPendingQuery_neverAboveSixty_endsWithNewestPlan() throws {
        let s = try makeEngine()
        let base = s.fake.pendingQueryCount
        s.fake.holdPendingQueries = true

        let planA = ownDaily(9)
        try replan(s, with: planA)
        XCTAssertTrue(spin { s.fake.pendingQueryCount >= base + 1 }, "Lauf 1 fragt den Bestand nicht an")
        let idsA = scheduledIds(s.engine)
        XCTAssertEqual(idsA.count, 60, "Aufbau: Plan A gekappt auf 60 (neun taegliche = 63)")

        let planB = ownDaily(9, hour: 9)
        try replan(s, with: planB)
        drain()
        let idsB = scheduledIds(s.engine)
        XCTAssertTrue(idsA.isDisjoint(with: idsB), "Aufbau: Plan B hat andere Kennungen als Plan A")

        releaseUntilQuiet(s.fake)

        XCTAssertEqual(s.fake.waitingCount, 0, "es wartet noch eine Rueckmeldung")
        XCTAssertLessThanOrEqual(s.fake.maxPending, 60, "Hoechststand am Center: \(s.fake.maxPending), erlaubt hoechstens 60")
        XCTAssertEqual(s.fake.pending, idsB, "Endbestand = neuester Plan B (\(s.fake.pending.count) anstehend, "
                       + "davon aus Plan A: \(s.fake.pending.intersection(idsA).count))")
        let planBIds = Set(planB.map(\.id))
        XCTAssertTrue(s.engine.lastScheduledRequests.allSatisfy { planBIds.contains($0.reminderId) }, "geplant ist Plan B")
    }

    // MARK: - AC-11 (Issue AC-39): genau ein Folgelauf, add-Fehler beendet den Lauf

    /// Verhalten: Waehrend Lauf 1 auf seine Rueckmeldung wartet, kommen drei weitere Anstoesse. Solange zurueckgehalten wird,
    /// fragt niemand sonst den Bestand an; nach der Freigabe folgt genau EIN weiterer Lauf mit dem dann neuesten Plan, danach
    /// keiner mehr. Am Ende steht genau der neueste Plan an.
    func test_followUp_threeTriggersDuringRun_exactlyOneFollowUpWithNewestPlan() throws {
        let s = try makeEngine()
        let base = s.fake.pendingQueryCount
        s.fake.holdPendingQueries = true

        try replan(s, with: ownDaily(3))
        XCTAssertTrue(spin { s.fake.pendingQueryCount >= base + 1 }, "Lauf 1 fragt den Bestand nicht an")
        XCTAssertEqual(s.fake.pendingQueryCount, base + 1, "Aufbau: genau Lauf 1 wartet")

        try replan(s, with: ownDaily(3, hour: 9))
        try replan(s, with: ownDaily(3, hour: 10))
        let newest = ownDaily(3, hour: 11)
        try replan(s, with: newest)
        drain()
        XCTAssertEqual(s.fake.pendingQueryCount, base + 1,
                       "waehrend Lauf 1 laeuft, darf kein weiterer Lauf anfragen (Anfragen: \(s.fake.pendingQueryCount - base))")

        s.fake.release()
        XCTAssertTrue(spin { s.fake.pendingQueryCount >= base + 2 }, "nach Lauf 1 kommt kein Folgelauf")
        drain()
        XCTAssertEqual(s.fake.pendingQueryCount, base + 2, "genau ein Folgelauf (Anfragen: \(s.fake.pendingQueryCount - base))")

        s.fake.release()
        drain()
        XCTAssertEqual(s.fake.pendingQueryCount, base + 2, "nach dem Folgelauf kein weiterer Lauf")
        XCTAssertEqual(s.fake.waitingCount, 0, "es wartet noch eine Rueckmeldung")
        XCTAssertEqual(s.fake.pending, scheduledIds(s.engine), "Endbestand = neuester Plan")
        let newestIds = Set(newest.map(\.id))
        XCTAssertFalse(s.fake.pending.isEmpty, "Endbestand leer")
        XCTAssertTrue(s.engine.lastScheduledRequests.allSatisfy { newestIds.contains($0.reminderId) }, "geplant ist der neueste Plan")
    }

    /// Verhalten: Melden alle `add`-Aufrufe einen Fehler, endet der Lauf trotzdem: Ein weiterer Anstoss fuehrt zu einer neuen
    /// Anfrage des Bestands (nichts haengt).
    func test_addError_runStillEnds_nextTriggerStartsNewRun() throws {
        let s = try makeEngine()
        let base = s.fake.pendingQueryCount
        s.fake.failAdds = true

        try replan(s, with: ownDaily(2))
        XCTAssertTrue(spin { s.fake.pendingQueryCount >= base + 1 && s.fake.addCount > 0 }, "Lauf 1 meldet nichts an")
        drain()
        XCTAssertTrue(s.fake.pending.isEmpty, "Aufbau: fehlgeschlagene add-Aufrufe landen nicht im Bestand")

        try replan(s, with: ownDaily(2, hour: 9))
        XCTAssertTrue(spin { s.fake.pendingQueryCount >= base + 2 },
                      "nach add-Fehlern startet kein neuer Lauf (Anfragen: \(s.fake.pendingQueryCount - base))")
    }
}
