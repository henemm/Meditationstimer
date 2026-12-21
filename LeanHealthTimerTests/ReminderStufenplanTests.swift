//
//  ReminderStufenplanTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #342 Runde 342-2 (AC-10 bis AC-18): Stufenplan als Ziel einer Erinnerung (Fassung 3).
//  Spec: DOCS/specs/features/feature-342-2-erinnerung-stufenplan.md.
//
//  Vorgegebene Schnittstellen (Namen verbindlich):
//    ReminderTarget.challenge(itemId:), userInfo ["type": "challenge", "id": <Plan-Kennung>]
//    PlannedReminderRequest.fixedEnd (Einmal-Anfrage mit festem Ende), `week` = fortlaufende Woche je Wochentag
//    ReminderPlanContext.challenges: [ReminderPlanChallenge(plan:, fulfilledDays:)]
//    SmartReminderEngine.planChallenges(_:diary:trackers:now:calendar:) -> [ReminderPlanChallenge]
//  Die Planung rechnet mit dem Kalender, den der Aufruf nennt; die Motor-Tests mit `Calendar.current` wie der Motor selbst.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ReminderStufenplanTests: XCTestCase {

    private typealias S = TranscriptTestSupport
    private typealias Json = [String: Any]

    private let cal = Calendar.current
    private let planId = "claude.fensterblick"
    private let paar = "vertrag/reminder-wirkung-ziel-stufenplan.json"
    private let a2 = "own.00000000-0000-4000-8000-0000000000a2"
    private let keineSerien = TranscriptStreaks(meditation: .init(current: 0, longest: 0), workout: .init(current: 0, longest: 0))

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        container = try CardTestSupport.makeContainer()
        context = ModelContext(container)
    }

    // MARK: - Hilfen

    /// Zeitpunkt in Ortszeit (Kalender des Tests), Monat/Tag im Dezember 2026 oder ab `y`.
    private func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func tag(_ y: Int, _ m: Int, _ d: Int) -> Date { at(y, m, d) }

    private func text(_ y: Int, _ m: Int, _ d: Int) -> String { String(format: "%04d-%02d-%02d", y, m, d) }

    /// Mittwoch, 9.12.2026, 08:00.
    private var jetzt: Date { at(2026, 12, 9, 8) }

    private func plan(start: String, days: Int, id: String? = nil) -> ClaudeStoredChallenge {
        S.plan(id ?? planId, title: "Fensterblick", start: start, stages: [.impulses((1...days).map { "Tag \($0)" })])
    }

    private func herkunft(_ itemId: String) -> ClaudeOrigin {
        ClaudeOrigin(itemId: itemId, revision: 1, why: "Test", packageId: nil, packageName: nil, deliveredAt: at(2026, 12, 1, 9))
    }

    private func erinnerung(tage: Set<Weekday> = Set(Weekday.allCases), hour: Int = 17, minute: Int = 30,
                            ziel: ReminderTarget? = nil, id: String = "claude.erinnerung-plan") -> SmartReminder {
        var r = SmartReminder(id: UUID(), title: "Fensterblick", message: "Ein Blick aus dem Fenster wartet auf dich.", hoursInactive: 12,
                              triggerTime: at(2026, 12, 1, hour, minute), isEnabled: true, selectedDays: tage, activityType: .mindfulness)
        r.target = ziel ?? .challenge(itemId: planId)
        r.claude = herkunft(id)
        return r
    }

    private func kontext(_ plaene: [(ClaudeStoredChallenge, Set<Date>)] = [], bekannt: Set<String>? = nil,
                         diary: [SessionDiaryEntry] = []) -> ReminderPlanContext {
        var k = ReminderPlanContext(diary: diary)
        k.challenges = plaene.map { ReminderPlanChallenge(plan: $0.0, fulfilledDays: $0.1) }
        k.knownItemIds = bekannt
        return k
    }

    private func geplant(_ r: SmartReminder, _ context: ReminderPlanContext, now: Date? = nil) -> [PlannedReminderRequest] {
        SmartReminderEngine.plannedRequests([r], context: context, now: now ?? jetzt, calendar: cal)
    }

    private func tage(_ requests: [PlannedReminderRequest]) -> [Date] {
        requests.compactMap(\.oneShotDate).map { cal.startOfDay(for: $0) }.sorted()
    }

    private func eigeneAblage(_ reminders: [SmartReminder]) throws -> UserDefaults {
        let suite = "reminder-342-2-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defaults.set(try JSONEncoder().encode(reminders), forKey: "smartReminders")
        return defaults
    }

    private func motor(_ reminders: [SmartReminder], plaene: [(ClaudeStoredChallenge, Set<Date>)] = [], now: Date? = nil,
                       center: NotificationCenter = NotificationCenter()) throws -> SmartReminderEngine {
        let stand = now ?? jetzt
        let k = kontext(plaene)
        return SmartReminderEngine(nowProvider: { stand }, defaults: try eigeneAblage(reminders), notificationCenter: center,
                                   contextProvider: { k })
    }

    private func lieferung(_ items: [Json], format: String = "hhhaven.delivery/3") throws -> ClaudeDelivery {
        try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: [
            "format": format, "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
            "createdAt": "2026-12-21T10:00:00Z", "why": "Test", "items": items] as Json))
    }

    private func paarItems() throws -> [Json] {
        try XCTUnwrap(try S10.deliveryJSON(paar)["items"] as? [Json])
    }

    private func item(_ kind: String, in items: [Json]) throws -> Json {
        try XCTUnwrap(items.first { $0["kind"] as? String == kind }, "\(kind) fehlt im Paar")
    }

    // MARK: - AC-10 Lieferung lesen und anwenden

    private let heuteDerLieferung = S10.date(2026, 12, 21)

    /// Verhalten (#342 AC-10): Plan und Erinnerung in derselben Lieferung, in beiden Reihenfolgen: Die Erinnerung traegt den Plan als Ziel.
    func testPlanUndErinnerungInDerselbenLieferungInBeidenReihenfolgen() throws {
        let items = try paarItems()
        for (name, reihenfolge) in [("Plan zuerst", items), ("Erinnerung zuerst", Array(items.reversed()))] {
            let (state, result) = apply(try lieferung(reihenfolge), to: S10.empty(), lastSnapshotAt: nil, now: heuteDerLieferung)
            XCTAssertEqual(result, .applied, "\(name): Lieferung wird angenommen")
            let r = try XCTUnwrap(state.reminders.first, "\(name): Erinnerung fehlt")
            XCTAssertEqual(r.target, .challenge(itemId: planId), "\(name): Ziel")
            XCTAssertEqual(state.challenges.count, 1, "\(name): der Plan kommt mit")
        }
    }

    /// Verhalten (#342 AC-10): Der Plan ist schon im Bestand, die Erinnerung kommt spaeter allein.
    func testErinnerungAufPlanAusDemBestand() throws {
        let items = try paarItems()
        let (mitPlan, r1) = apply(try lieferung([try item("challenge", in: items)]), to: S10.empty(), lastSnapshotAt: nil,
                                  now: heuteDerLieferung)
        XCTAssertEqual(r1, .applied, "Aufbau: Plan angelegt")
        let (state, result) = apply(try lieferung([try item("reminder", in: items)]), to: mitPlan, lastSnapshotAt: nil,
                                    now: heuteDerLieferung)
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(state.reminders.first?.target, .challenge(itemId: planId))
    }

    /// Verhalten (#342 AC-10): Ein unbekannter Plan ergibt TARGET_UNKNOWN, und es aendert sich nichts.
    func testUnbekannterPlanWirdAbgelehntUndAendertNichts() throws {
        let unbekannt = try S10.delivery("valid/reminder-challenge.json")   // Plan nur im Dienst bekannt, nicht in der App
        let (state, result) = apply(unbekannt, to: S10.empty(), lastSnapshotAt: nil, now: heuteDerLieferung)
        guard case .rejected(let code, _) = result else { return XCTFail("erwartet abgelehnt, ist \(result)") }
        XCTAssertEqual(code, "TARGET_UNKNOWN")
        XCTAssertTrue(state.reminders.isEmpty, "keine Erinnerung angelegt")
        XCTAssertTrue(state.challenges.isEmpty, "kein Plan angelegt")
    }

    /// Verhalten (#342 AC-10): Speichern und Laden erhaelt das Ziel; die Mitteilung traegt es als `userInfo`.
    func testZielUeberlebtSpeichernUndLaden() throws {
        let r = erinnerung()
        let geladen = try JSONDecoder().decode([SmartReminder].self, from: try JSONEncoder().encode([r]))
        XCTAssertEqual(geladen.first?.target, .challenge(itemId: planId))
        XCTAssertEqual(ReminderTarget.challenge(itemId: planId).userInfo, ["type": "challenge", "id": planId])
    }

    // MARK: - AC-11 Plan ueber 14 Tage

    /// Verhalten (#342 AC-11): Plan ueber 14 Tage ab morgen, taegliche Erinnerung: genau 14 Einmal-Anfragen mit verschiedenen Kennungen,
    /// die erste am Starttag, die letzte am letzten Plantag, keine wiederholende. Auch wenn die Pruefung gegen bekannte Kennungen laeuft,
    /// gilt der Plan nicht als geloescht.
    func testPlanUeber14TageErgibt14EinmalAnfragen() throws {
        let p = plan(start: text(2026, 12, 10), days: 14)
        for bekannt in [nil, Set(["claude.irgendwas"])] as [Set<String>?] {
            let ergebnis = geplant(erinnerung(), kontext([(p, [])], bekannt: bekannt))
            XCTAssertEqual(ergebnis.count, 14, "je Plantag eine Anfrage (bekannt: \(String(describing: bekannt)))")
            XCTAssertTrue(ergebnis.allSatisfy { $0.oneShotDate != nil && $0.fixedEnd }, "nur Einmal-Anfragen mit festem Ende")
            let kennungen = Set(ergebnis.map { "\($0.weekday)-\($0.week)" })
            XCTAssertEqual(kennungen.count, 14, "verschiedene Kennungen (Wochentag plus Woche)")
            XCTAssertEqual(tage(ergebnis).first, tag(2026, 12, 10), "erste am Starttag")
            XCTAssertEqual(tage(ergebnis).last, tag(2026, 12, 23), "letzte am letzten Plantag")
            XCTAssertEqual(ergebnis.compactMap(\.oneShotDate).min(), at(2026, 12, 10, 17, 30), "Uhrzeit der Erinnerung")
            XCTAssertTrue(ergebnis.allSatisfy { $0.target == ["type": "challenge", "id": planId] }, "Sprungziel ist der Plan")
        }
    }

    // MARK: - AC-12 Wochentage und vergangene Uhrzeit

    /// Verhalten (#342 AC-12): Nur Montag und Donnerstag: Anfragen nur an diesen Wochentagen innerhalb der Plantage.
    func testNurGewaehlteWochentageInnerhalbDerPlantage() throws {
        let p = plan(start: text(2026, 12, 10), days: 14)   // Do 10.12. bis Mi 23.12.
        let ergebnis = geplant(erinnerung(tage: [.monday, .thursday]), kontext([(p, [])]))
        XCTAssertEqual(tage(ergebnis), [tag(2026, 12, 10), tag(2026, 12, 14), tag(2026, 12, 17), tag(2026, 12, 21)])
    }

    /// Verhalten (#342 AC-12): Ist die Uhrzeit heute schon vorbei, gibt es keine Anfrage fuer heute; steht sie noch bevor, gibt es sie.
    func testHeuteVergangeneUhrzeitErgibtKeineAnfrageFuerHeute() throws {
        let p = plan(start: text(2026, 12, 9), days: 3)   // Mi 9. bis Fr 11.12., heute ist Plantag 1
        let abends = at(2026, 12, 9, 20)
        XCTAssertEqual(tage(geplant(erinnerung(), kontext([(p, [])]), now: abends)), [tag(2026, 12, 10), tag(2026, 12, 11)],
                       "17:30 ist um 20:00 vorbei: nichts fuer heute")
        XCTAssertEqual(tage(geplant(erinnerung(), kontext([(p, [])]), now: jetzt)),
                       [tag(2026, 12, 9), tag(2026, 12, 10), tag(2026, 12, 11)], "um 08:00 steht 17:30 noch bevor")
    }

    // MARK: - AC-13 kein Plan, keine Mitteilung

    /// Verhalten (#342 AC-13): Plan vorbei, Plan unbekannt (beendet oder zurueckgenommen = nicht im Kontext) oder ungueltiges Startdatum:
    /// keine Anfrage.
    func testKeinePlanTageKeineAnfrage() throws {
        let vorbei = plan(start: text(2026, 11, 1), days: 5)
        let ungueltig = plan(start: "2026-13-45", days: 5)
        XCTAssertTrue(geplant(erinnerung(), kontext([(vorbei, [])])).isEmpty, "Plan vorbei")
        XCTAssertTrue(geplant(erinnerung(), kontext([])).isEmpty, "Plan unbekannt, beendet oder zurueckgenommen")
        XCTAssertTrue(geplant(erinnerung(), kontext([(ungueltig, [])])).isEmpty, "Startdatum ungueltig")
        let andererPlan = plan(start: text(2026, 12, 10), days: 5, id: "claude.anderer-plan")
        XCTAssertTrue(geplant(erinnerung(), kontext([(andererPlan, [])])).isEmpty, "nur ein anderer Plan bekannt")
    }

    /// Verhalten (#342 AC-13): Die Erinnerung bleibt trotzdem in der Ablage (und damit in der Liste).
    func testErinnerungBleibtOhnePlanInDerAblage() throws {
        let r = erinnerung()
        let defaults = try eigeneAblage([r])
        let k = kontext([])
        let engine = SmartReminderEngine(nowProvider: { self.jetzt }, defaults: defaults, notificationCenter: NotificationCenter(),
                                         contextProvider: { k })
        engine.scheduleNotifications()
        XCTAssertTrue(engine.lastPlannedRequests.filter { $0.reminderId == r.id }.isEmpty, "keine Mitteilung")
        let geladen = try JSONDecoder().decode([SmartReminder].self, from: try XCTUnwrap(defaults.data(forKey: "smartReminders")))
        XCTAssertEqual(geladen.map(\.id), [r.id], "Erinnerung steht weiter in der Ablage")
    }

    // MARK: - AC-14 Erledigt

    private func alleTracker() -> [Tracker] { (try? context.fetch(FetchDescriptor<Tracker>())) ?? [] }

    private func ableitung(_ p: ClaudeStoredChallenge, diary: [SessionDiaryEntry] = []) -> [ReminderPlanChallenge] {
        SmartReminderEngine.planChallenges([p], diary: diary, trackers: alleTracker(), now: jetzt, calendar: cal)
    }

    private func planTage(_ p: ClaudeStoredChallenge, diary: [SessionDiaryEntry] = [], now: Date? = nil) -> [Date] {
        var k = ReminderPlanContext(diary: diary)
        k.challenges = ableitung(p, diary: diary)
        return tage(geplant(erinnerung(), k, now: now))
    }

    /// Verhalten (#342 AC-14): Ein Eintrag von heute (echter Schreibweg der Antwort) erledigt den heutigen Plantag: nur die Anfrage fuer
    /// heute fehlt. Ein Eintrag von gestern aendert nichts.
    func testEintragHeuteLaesstNurHeuteEntfallen() throws {
        let p = plan(start: text(2026, 12, 8), days: 5)   // Di 8. bis Sa 12.12.
        let alle = [tag(2026, 12, 9), tag(2026, 12, 10), tag(2026, 12, 11), tag(2026, 12, 12)]
        XCTAssertEqual(planTage(p), alle, "Aufbau: ohne Eintrag ist heute geplant")
        S.antworte(p, at: at(2026, 12, 9, 7), context: context, calendar: cal)
        XCTAssertEqual(planTage(p), Array(alle.dropFirst()), "Eintrag von heute: nur heute fehlt")
    }

    func testEintragVonGesternAendertNichts() throws {
        let p = plan(start: text(2026, 12, 8), days: 5)
        S.antworte(p, at: at(2026, 12, 8, 19), context: context, calendar: cal)
        XCTAssertEqual(planTage(p), [tag(2026, 12, 9), tag(2026, 12, 10), tag(2026, 12, 11), tag(2026, 12, 12)],
                       "Eintrag von gestern zaehlt nicht fuer heute")
    }

    private func sitzung(_ kind: SessionDiaryEntry.Kind, _ start: Date, sekunden: Int) -> SessionDiaryEntry {
        SessionDiaryEntry(id: UUID(), startedAt: start, kind: kind, programId: nil, durationSeconds: sekunden, completed: true)
    }

    /// Verhalten (#342 AC-14): Minuten-Ziel laut Tagebuch der App: erreicht = heute entfaellt; zu wenige Minuten oder die Sitzung von
    /// gestern aendern nichts.
    func testMinutenZielLautTagebuch() throws {
        let p = S.plan(planId, title: "Fensterblick", start: text(2026, 12, 8), stages: [.meditation(days: 5, minutes: 10)])
        let mitHeute = [tag(2026, 12, 10), tag(2026, 12, 11), tag(2026, 12, 12)]
        XCTAssertEqual(planTage(p, diary: [sitzung(.meditation, at(2026, 12, 9, 7), sekunden: 600)]), mitHeute, "10 Minuten erreichen das Ziel")
        let alle = [tag(2026, 12, 9)] + mitHeute
        XCTAssertEqual(planTage(p, diary: [sitzung(.meditation, at(2026, 12, 9, 7), sekunden: 300)]), alle, "zu wenige Minuten")
        XCTAssertEqual(planTage(p, diary: [sitzung(.meditation, at(2026, 12, 8, 7), sekunden: 1800)]), alle, "Sitzung von gestern")
    }

    /// Verhalten (#342 AC-14): Ziel-Gewohnheit: gelungen heute = heute entfaellt; gelungen nur gestern aendert nichts.
    func testZielGewohnheitGelungen() throws {
        let tracker = Tracker(id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A2")!, name: "Dehnen", icon: "🤸", type: .good,
                              trackingMode: .yesNo, displayOrder: 1)
        context.insert(tracker)
        let p = S.plan(planId, title: "Fensterblick", start: text(2026, 12, 8), stages: [.tracker(days: 5, a2)])
        let ohneHeute = [tag(2026, 12, 10), tag(2026, 12, 11), tag(2026, 12, 12)]
        _ = TrackerManager.shared.logEntry(for: tracker, value: nil, note: nil, trigger: nil, location: nil,
                                           timestamp: at(2026, 12, 8, 8), in: context)
        XCTAssertEqual(planTage(p), [tag(2026, 12, 9)] + ohneHeute, "gestern gelungen: heute bleibt offen")
        _ = TrackerManager.shared.logEntry(for: tracker, value: nil, note: nil, trigger: nil, location: nil,
                                           timestamp: at(2026, 12, 9, 7), in: context)
        XCTAssertEqual(planTage(p), ohneHeute, "heute gelungen: nur heute fehlt")
    }

    // MARK: - AC-15 Leiter und Kappung

    /// Verhalten (#342 AC-15): Eine Plan-Erinnerung ueber 90 Tage plus zwei wiederholende Erinnerungen: Die Leiter verlaengert die
    /// Einmal-Anfragen mit festem Ende nicht, die Kappung laesst hoechstens 60 uebrig, keine nach dem Planende, die naechsten bleiben,
    /// und wiederholende fallen nicht weg.
    func testNeunzigTagePlanWirdAufSechzigGekappt() throws {
        let p = plan(start: text(2026, 12, 10), days: 90)   // letzter Plantag 9.3.2027
        let planErinnerung = erinnerung()
        var wiederholend: [SmartReminder] = []
        for stunde in [20, 21] {
            wiederholend.append(erinnerung(hour: stunde, ziel: .breath(breathId: "claude.atem-a"), id: "claude.atem-\(stunde)"))
        }
        let k = kontext([(p, [])])
        let geplant = SmartReminderEngine.plannedRequests([planErinnerung] + wiederholend, context: k, now: jetzt, calendar: cal)
        let einmalige = geplant.filter { $0.fixedEnd }
        XCTAssertEqual(einmalige.count, 90, "Aufbau: je Plantag eine Anfrage")
        XCTAssertEqual(geplant.filter { $0.oneShotDate == nil }.count, 14, "Aufbau: zwei taegliche wiederholende")

        let erweitert = SmartReminderEngine.expandedRequests(geplant, now: jetzt, calendar: cal)
        XCTAssertEqual(erweitert.filter { $0.fixedEnd }.count, 90, "Einmal-Anfragen mit festem Ende werden nicht verlaengert")

        let gekappt = SmartReminderEngine.cappedRequests(erweitert, now: jetzt, calendar: cal)
        XCTAssertLessThanOrEqual(gekappt.count, 60, "Budget")
        let ende = at(2027, 3, 10)
        XCTAssertTrue(gekappt.compactMap(\.oneShotDate).allSatisfy { $0 < ende }, "keine Anfrage nach dem Planende")
        XCTAssertEqual(gekappt.filter { $0.oneShotDate == nil }.count, 14, "wiederholende fallen nicht weg")
        let behalten = gekappt.filter { $0.fixedEnd }.compactMap(\.oneShotDate).sorted()
        let naechste = Array(einmalige.compactMap(\.oneShotDate).sorted().prefix(behalten.count))
        XCTAssertEqual(behalten, naechste, "es bleiben die naechsten Plantage")
    }

    /// Verhalten (#342 AC-15): Neben einem Plan verlaengert die Leiter nur gewoehnliche Einmal-Anfragen; die Plantage zaehlen
    /// vom Budget ab und bleiben alle erhalten.
    func testLeiterVerlaengertNurGewoehnlicheEinmalAnfragenNebenDemPlan() throws {
        let p = plan(start: text(2026, 12, 10), days: 10)
        let planTage = SmartReminderEngine.plannedRequests([erinnerung()], context: kontext([(p, [])]), now: jetzt, calendar: cal)
        XCTAssertEqual(planTage.count, 10, "Aufbau: je Plantag eine Anfrage")
        let einmal = PlannedReminderRequest(reminderId: UUID(), reminderItemId: nil, weekday: .monday, hour: 20, minute: 0,
                                            title: "Einmal", body: "Zeit.", target: nil, cancelledToday: false,
                                            oneShotDate: at(2026, 12, 14))
        let erweitert = SmartReminderEngine.expandedRequests(planTage + [einmal], now: jetzt, calendar: cal)
        XCTAssertEqual(erweitert.filter { $0.fixedEnd }.count, 10, "Plantage werden nicht verlaengert")
        XCTAssertEqual(erweitert.count, 60, "die gewoehnliche Einmal-Anfrage fuellt den Rest des Budgets")
    }

    // MARK: - AC-16 Neuplanung nach dem Speichern

    /// Verhalten (#342 AC-16): Zeigt eine Erinnerung auf einen Stufenplan, plant der Motor beim Speichern der Gewohnheiten neu, genau
    /// einmal, und die Planung loest kein weiteres Speichern aus.
    func testSpeichernPlantNeuWennEineErinnerungAufEinenPlanZeigt() throws {
        let p = plan(start: text(2026, 12, 8), days: 5)
        let center = NotificationCenter()
        let engine = try motor([erinnerung()], plaene: [(p, [])], center: center)
        var weitereSpeicherungen = 0
        let beobachter = center.addObserver(forName: ModelContext.didSave, object: nil, queue: nil) { _ in weitereSpeicherungen += 1 }
        defer { center.removeObserver(beobachter) }
        let vorher = engine.planRunCount
        center.post(name: ModelContext.didSave, object: context)
        XCTAssertEqual(engine.planRunCount, vorher + 1, "genau eine Neuplanung nach dem Speichern")
        XCTAssertEqual(weitereSpeicherungen, 1, "nur das eine Speichern des Tests, die Planung speichert nichts")
    }

    /// Verhalten (#342 AC-16, Gegenprobe): Ohne Erinnerung auf einen Stufenplan bleibt das Speichern ohne Wirkung auf die Planung.
    func testSpeichernPlantNichtNeuOhneErinnerungAufEinenPlan() throws {
        let center = NotificationCenter()
        let engine = try motor([erinnerung(ziel: .breath(breathId: "claude.atem-a"))], center: center)
        let vorher = engine.planRunCount
        center.post(name: ModelContext.didSave, object: context)
        XCTAssertEqual(engine.planRunCount, vorher, "keine Neuplanung ohne Plan-Erinnerung")
    }

    /// Verhalten (#342 AC-16): Kommt die Speicher-Meldung aus einem Hintergrund-Thread (wie im Betrieb), plant der Motor trotzdem
    /// genau einmal neu, wenn eine Erinnerung auf einen Stufenplan zeigt.
    func testSpeichernAusHintergrundThreadPlantNeu() throws {
        let p = plan(start: text(2026, 12, 8), days: 5)
        let center = NotificationCenter()
        let engine = try motor([erinnerung()], plaene: [(p, [])], center: center)
        let vorher = engine.planRunCount
        let ctx = context!
        let fertig = expectation(description: "Meldung gesendet und Hauptthread abgearbeitet")
        DispatchQueue.global().async {
            XCTAssertFalse(Thread.isMainThread, "Aufbau: die Meldung kommt nicht vom Hauptthread")
            center.post(name: ModelContext.didSave, object: ctx)
            // Der Motor reiht seine Planung vor dieser Marke auf dem Hauptthread ein (gleiche Warteschlange, Reihenfolge bleibt).
            DispatchQueue.main.async { fertig.fulfill() }
        }
        wait(for: [fertig], timeout: 10)
        XCTAssertEqual(engine.planRunCount, vorher + 1, "genau eine Neuplanung nach dem Speichern aus dem Hintergrund")
    }

    /// Verhalten (#342 AC-16, Gegenprobe): Aus dem Hintergrund gemeldet, ohne Erinnerung auf einen Stufenplan, bleibt die Planung aus.
    func testSpeichernAusHintergrundThreadPlantNichtNeuOhnePlanErinnerung() throws {
        let center = NotificationCenter()
        let engine = try motor([erinnerung(ziel: .breath(breathId: "claude.atem-a"))], center: center)
        let vorher = engine.planRunCount
        let ctx = context!
        let fertig = expectation(description: "Meldung gesendet und Hauptthread abgearbeitet")
        DispatchQueue.global().async {
            center.post(name: ModelContext.didSave, object: ctx)
            DispatchQueue.main.async { fertig.fulfill() }
        }
        wait(for: [fertig], timeout: 10)
        XCTAssertEqual(engine.planRunCount, vorher, "keine Neuplanung ohne Plan-Erinnerung")
    }

    // MARK: - Beschreibung in der Erinnerungsliste

    /// Verhalten (#342): Die Beschreibung einer Plan-Erinnerung in der Liste nennt weder Meditation noch einen Rueckblick in Stunden,
    /// sondern den Text der Karten-Erinnerung ("an diesem Tag noch kein Eintrag da ist").
    func testBeschreibungDerPlanErinnerungNenntKeineMeditationUndKeinenRueckblick() {
        let plan = erinnerung(ziel: .challenge(itemId: planId)).description
        let karte = erinnerung(ziel: .card(itemId: "claude.karte-a")).description
        let meditation = erinnerung(ziel: .meditation).description
        XCTAssertEqual(plan, karte, "Plan-Erinnerung zeigt denselben Bedingungstext wie eine Karten-Erinnerung")
        XCTAssertNotEqual(plan, meditation, "nicht die Meditations-Beschreibung")
        let bedingung = NSLocalizedString("there is no entry for that day yet", comment: "Card reminder condition")
        XCTAssertTrue(plan.contains(bedingung), "Beschreibung nennt '\(bedingung)': \(plan)")
        for verboten in ["editation", "Rückblick", "Stunde", "hour", "last"] {
            XCTAssertFalse(plan.contains(verboten), "Beschreibung enthaelt '\(verboten)': \(plan)")
        }
    }

    // MARK: - AC-17 Nicht streichen nach Art

    /// Verhalten (#342 AC-17): Nach einer Meditation streicht `cancelMatchingReminders` die Plan-Erinnerung nicht; die Planung bleibt
    /// unveraendert, ohne Storno und ohne Folgewoche.
    func testPlanErinnerungWirdNachMeditationNichtGestrichen() throws {
        let heute = at(2026, 12, 9, 23)
        let p = plan(start: text(2026, 12, 8), days: 5)
        let r = erinnerung(hour: 7)
        let engine = try motor([r], plaene: [(p, [])], now: heute)
        let vorher = engine.lastPlannedRequests.filter { $0.reminderId == r.id }
        XCTAssertFalse(vorher.isEmpty, "Aufbau: die Plan-Erinnerung ist geplant")

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: at(2026, 12, 9, 22, 30))

        let nachher = engine.lastPlannedRequests.filter { $0.reminderId == r.id }
        XCTAssertEqual(nachher, vorher, "unveraendert")
        XCTAssertTrue(nachher.allSatisfy { !$0.cancelledToday }, "nicht gestrichen")
    }

    // MARK: - AC-18 Abschrift

    private func abschrift(_ r: SmartReminder, challenges: [ClaudeStoredChallenge]?) throws -> Json {
        let data = TranscriptBuilder.build(sets: [], presets: [], claudeExercises: [], log: [], diary: [], streaks: keineSerien,
                                           trackers: nil, challenges: challenges, withoutHabits: false, reminders: [r],
                                           calendar: cal, now: at(2026, 12, 21, 12))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json)
        let alle = try XCTUnwrap(root["reminders"] as? [Json], "reminders fehlt in der Abschrift")
        return try XCTUnwrap(alle.first, "Erinnerung steht nicht in der Abschrift")
    }

    /// Verhalten (#342 AC-18): Die Abschrift meldet `target {type: challenge, itemId}` ohne weitere Felder (Form des Schemas), fuer einen
    /// laufenden Plan ebenso wie fuer einen beendeten, der gar nicht mehr in der Plan-Liste steht.
    func testAbschriftMeldetDasPlanZielAuchBeiBeendetemPlan() throws {
        let r = erinnerung()
        let laufend = plan(start: text(2026, 12, 20), days: 5)
        for (name, plaene) in [("laufender Plan", [laufend]), ("beendet, nicht mehr in der Liste", []), ("ohne Plan-Liste", nil)]
            as [(String, [ClaudeStoredChallenge]?)] {
            let e = try abschrift(r, challenges: plaene)
            let ziel = try XCTUnwrap(e["target"] as? Json, "\(name): target fehlt")
            XCTAssertEqual(Set(ziel.keys), ["type", "itemId"], "\(name): nur type und itemId")
            XCTAssertEqual(ziel["type"] as? String, "challenge", name)
            XCTAssertEqual(ziel["itemId"] as? String, planId, name)
            XCTAssertEqual(e["id"] as? String, "claude.erinnerung-plan", name)
            XCTAssertEqual(e["lookbackHours"] as? Int, 12, "\(name): lookbackHours bleibt Pflicht")
        }
    }

    /// Verhalten (#342 AC-18): Die Abschrift einer Plan-Erinnerung besteht das Schema `transcript-v2.schema.json` (Weg wie
    /// `TranscriptBuilderTests`: jeder Schluessel der Ausgabe steht an dieser Stelle im Schema; dazu Ziel-Art und Kennung gegen die Regeln).
    func testAbschriftDerPlanErinnerungBestehtDasSchema() throws {
        let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/transcript/transcript-v2.schema.json").standardized
        let schema = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json)
        let defs = try XCTUnwrap(schema["$defs"] as? Json)
        let e = try abschrift(erinnerung(), challenges: nil)
        let reminderDef = try XCTUnwrap(defs["reminder"] as? Json)
        try schluesselKenntDasSchema(e, node: reminderDef, defs: defs, path: "$.reminders[0]")
        for pflicht in (reminderDef["required"] as? [String]) ?? [] { XCTAssertNotNil(e[pflicht], "Pflichtfeld \(pflicht) fehlt") }
        let ziel = try XCTUnwrap(e["target"] as? Json)
        let zielDef = try XCTUnwrap(defs["reminderTarget"] as? Json)
        let schemaText = String(decoding: try JSONSerialization.data(withJSONObject: zielDef), as: UTF8.self)
        XCTAssertTrue(schemaText.contains("challenge"), "das Schema kennt die Ziel-Art challenge")
        let kennung = try XCTUnwrap(ziel["itemId"] as? String)
        XCTAssertNotNil(kennung.range(of: "^claude\\.[a-z0-9][a-z0-9-]{1,62}$", options: .regularExpression), "itemId: \(kennung)")
    }

    private func schluesselKenntDasSchema(_ value: Any, node: Json, defs: Json, path: String) throws {
        var n = node
        while let ref = n["$ref"] as? String { n = try XCTUnwrap(defs[String(ref.split(separator: "/").last ?? "")] as? Json, ref) }
        if let obj = value as? Json {
            var props = n["properties"] as? Json ?? [:]
            // Bedingte Zweige (`if type const` / `then`): gilt der Zweig fuer dieses Objekt, zaehlen seine Felder und Pflichten.
            for zweig in (n["allOf"] as? [Json]) ?? [] {
                guard let bedingung = ((zweig["if"] as? Json)?["properties"] as? Json)?["type"] as? Json,
                      let art = bedingung["const"] as? String, obj["type"] as? String == art, let dann = zweig["then"] as? Json else { continue }
                props = props.merging((dann["properties"] as? Json) ?? [:]) { _, neu in neu }
                for pflicht in (dann["required"] as? [String]) ?? [] { XCTAssertNotNil(obj[pflicht], "\(path): Pflichtfeld \(pflicht) fehlt") }
                if dann["additionalProperties"] as? Bool == false {
                    XCTAssertTrue(Set(obj.keys).isSubset(of: Set(props.keys)), "\(path): Schluessel ausserhalb des Zweigs \(art): \(Set(obj.keys).subtracting(props.keys))")
                }
            }
            for (k, v) in obj {
                guard let sub = props[k] as? Json else { XCTFail("Schluessel \(path).\(k) kennt das Schema nicht"); continue }
                try schluesselKenntDasSchema(v, node: sub, defs: defs, path: "\(path).\(k)")
            }
        }
    }
}
