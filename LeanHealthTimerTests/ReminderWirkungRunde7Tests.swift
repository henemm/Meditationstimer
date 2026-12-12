//
//  ReminderWirkungRunde7Tests.swift
//  LeanHealthTimerTests
//
//  TDD RED #229 Runde 7 (AC-47, AC-3), Spec DOCS/specs/fast/feat-229-runde7-abdeckung-paare.md.
//  Wirkung der Erinnerungs-Angaben `title`, `lookbackHours`, `target` und der Ruecknahme: Basis und Variante kommen aus EINEM Paar,
//  `Contracts/deliveries/vertrag/s10b-zazen-25-2000.json` (Meditation Zazen 25 samt Erinnerung um 20:00 an allen Tagen), laufen
//  ueber den echten Leser und die echte Annahme und werden im selben Test verglichen.
//
//  Neu im Paar (Aufgabe der gruenen Phase, bis dahin rot: "Variante ... fehlt"):
//    variants[titel-anders]    change.path title          (anderer Titel der Erinnerung)
//    variants[lookback-kurz]   change.path lookbackHours  (12 durch 2)
//    variants[ziel-ohne]       change.path target, remove true (die Erinnerung traegt kein Ziel, das Ziel ist NoAlc)
//    withdraw                  { input: { why }, delivery: { ... items: [{ kind: withdrawal, itemId: <Erinnerung> }] } }
//                              wie `withdraw` der Paare der anderen Bereiche (z. B. s9-kraft-dreimal-die-woche.json)
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class ReminderWirkungRunde7Tests: XCTestCase {

    private typealias Json = [String: Any]
    private let file = "vertrag/s10b-zazen-25-2000.json"
    private let cal = S10.calendar

    // MARK: - Hilfen

    /// Lieferung des Paars: Basis (variant nil), `variants[name].delivery` oder `withdraw.delivery` (name "withdraw").
    private func deliveryJSON(_ name: String?, path: StaticString = #filePath) throws -> Json {
        let root = try S10.root(file)
        guard let name else { return try XCTUnwrap(root["delivery"] as? Json, "\(file): delivery fehlt") }
        if name == "withdraw" {
            let w = try XCTUnwrap(root["withdraw"] as? Json, "\(file): withdraw fehlt (Paar noch ohne Ruecknahme)")
            return try XCTUnwrap(w["delivery"] as? Json, "\(file): withdraw.delivery fehlt")
        }
        let list = try XCTUnwrap(root["variants"] as? [Json], "\(file): variants fehlt (Paar noch ohne Varianten)")
        let names = list.compactMap { $0["name"] as? String }.joined(separator: ", ")
        let variant = try XCTUnwrap(list.first { $0["name"] as? String == name }, "\(file): Variante \(name) fehlt (vorhanden: \(names))")
        return try XCTUnwrap(variant["delivery"] as? Json, "\(file): \(name).delivery fehlt")
    }

    private func read(_ json: Json) throws -> ClaudeDelivery {
        var copy = json
        copy["deliveryId"] = UUID().uuidString.lowercased()
        return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: copy))
    }

    /// Nimmt die Lieferung an (auf `state`) und gibt Zustand und die Claude-Erinnerung des Paars zurueck (nil, wenn keine mehr da).
    private func apply(_ name: String?, to state: ClaudeApplyState = S10.empty()) throws -> (state: ClaudeApplyState, reminder: SmartReminder?) {
        let (next, result) = Lean_Health_Timer.apply(try read(try deliveryJSON(name)), to: state, lastSnapshotAt: nil, now: S10.monday)
        XCTAssertEqual(result, .applied, "\(file) \(name ?? "delivery") wird nicht angenommen")
        return (next, next.reminders.first { $0.claude != nil })
    }

    private func plan(_ r: SmartReminder, context: ReminderPlanContext = ReminderPlanContext(), now: Date) -> [PlannedReminderRequest] {
        SmartReminderEngine.plannedRequests([r], context: context, now: now, calendar: cal).filter { $0.reminderId == r.id }
    }

    // MARK: - Wirkung

    /// Verhalten (Runde 7, reminder.title): Der Titel der Erinnerung ist der Titel jeder geplanten Mitteilung; die Variante
    /// `titel-anders` hat einen anderen Titel, Text, Uhrzeit und Tage bleiben.
    func testTitelWirktAufDieMitteilung() throws {
        let base = try XCTUnwrap(try apply(nil).reminder), variant = try XCTUnwrap(try apply("titel-anders").reminder)
        let a = plan(base, now: S10.monday), b = plan(variant, now: S10.monday)
        XCTAssertFalse(a.isEmpty, "nichts geplant")
        XCTAssertEqual(a.count, b.count)
        let titleA = try XCTUnwrap(S10.reminderItemJSON(file)["title"] as? String)
        XCTAssertEqual(Set(a.map(\.title)), [titleA], "Basis: Titel der Lieferung")
        XCTAssertEqual(b.count, 7)
        XCTAssertEqual(Set(b.map(\.title)).count, 1)
        XCTAssertNotEqual(Set(b.map(\.title)), Set(a.map(\.title)), "Variante titel-anders: gleicher Titel wie die Basis")
        XCTAssertEqual(a.map(\.body), b.map(\.body), "nur der Titel darf sich aendern")
        XCTAssertEqual(a.map(\.hour), b.map(\.hour))
    }

    /// Verhalten (Runde 7, reminder.lookbackHours): Eine Sitzung des Ziels um 17:30 liegt bei 12 Stunden Rueckblick (Fenster ab
    /// 08:00) im Fenster vor der Ausloesung um 20:00 und laesst die Mitteilung des Tages entfallen; bei der Variante `lookback-kurz`
    /// (2 Stunden, Fenster ab 18:00) liegt sie davor und zaehlt nicht.
    func testRueckblickFensterEntscheidetUeberErledigt() throws {
        let base = try XCTUnwrap(try apply(nil).reminder), variant = try XCTUnwrap(try apply("lookback-kurz").reminder)
        let now = S10.firstDay(in: base.selectedDays, hour: 19, minute: 0)
        let session = S10.firstDay(in: base.selectedDays, hour: 17, minute: 30)
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.zazen-25", at: session)])
        XCTAssertTrue(SmartReminderEngine.isDoneToday(base, context: ctx, now: now, calendar: cal), "Basis (12 h): Sitzung im Fenster")
        XCTAssertFalse(SmartReminderEngine.isDoneToday(variant, context: ctx, now: now, calendar: cal),
                       "lookback-kurz (2 h): Sitzung liegt vor dem Fenster")
        XCTAssertEqual(plan(base, context: ctx, now: now).first { $0.weekday == S10.weekday(of: now) }?.cancelledToday, true)
        XCTAssertEqual(plan(variant, context: ctx, now: now).first { $0.weekday == S10.weekday(of: now) }?.cancelledToday, false)
    }

    /// Verhalten (Runde 7, reminder.target): Das Ziel steht in der geplanten Mitteilung (Tipp oeffnet genau diesen Inhalt); ohne
    /// Ziel (Variante `ziel-ohne`) steht der Inhalt nicht mehr darin, das Ziel ist NoAlc, und Sitzungen von Zazen 25 lassen die
    /// Mitteilung nicht mehr entfallen.
    func testZielOhneIstNoAlcUndOhneInhalt() throws {
        let base = try XCTUnwrap(try apply(nil).reminder), variant = try XCTUnwrap(try apply("ziel-ohne").reminder)
        let a = plan(base, now: S10.monday), b = plan(variant, now: S10.monday)
        XCTAssertFalse(a.isEmpty)
        XCTAssertTrue(a.allSatisfy { $0.target?.values.contains("claude.zazen-25") == true }, "Basis: Ziel ist Zazen 25")
        XCTAssertEqual(a.count, b.count, "nur das Ziel darf sich aendern")
        XCTAssertTrue(b.allSatisfy { $0.target?.values.contains("claude.zazen-25") != true }, "ziel-ohne: Ziel zeigt noch auf Zazen 25")

        let now = S10.firstDay(in: base.selectedDays, hour: 19, minute: 0)
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.zazen-25", at: S10.firstDay(in: base.selectedDays, hour: 18, minute: 30))])
        XCTAssertEqual(plan(base, context: ctx, now: now).first { $0.weekday == S10.weekday(of: now) }?.cancelledToday, true,
                       "Basis: Sitzung von Zazen 25 hebt auf")
        XCTAssertEqual(plan(variant, context: ctx, now: now).first { $0.weekday == S10.weekday(of: now) }?.cancelledToday, false,
                       "ziel-ohne: die Sitzung von Zazen 25 darf nichts aufheben")
    }

    /// Verhalten (Runde 7, reminder.withdraw): Die Ruecknahme des Paars nimmt die Erinnerung zurueck: Zustand ohne Erinnerung,
    /// keine geplante Mitteilung mehr; das Meditationsstueck der Lieferung bleibt (nur die Erinnerung wird zurueckgenommen).
    func testRuecknahmeNimmtDieErinnerungZurueck() throws {
        let (state, reminder) = try apply(nil)
        let r = try XCTUnwrap(reminder)
        XCTAssertFalse(plan(r, now: S10.monday).isEmpty, "vor der Ruecknahme ist etwas geplant")
        let (after, _) = try apply("withdraw", to: state)
        XCTAssertTrue(after.reminders.filter { $0.claude != nil }.isEmpty, "Erinnerung nach der Ruecknahme noch da")
        XCTAssertEqual(after.presets.count, state.presets.count, "nur die Erinnerung geht, nicht ihr Inhalt")
    }
}
