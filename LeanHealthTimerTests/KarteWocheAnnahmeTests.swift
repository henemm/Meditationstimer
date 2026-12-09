//
//  KarteWocheAnnahmeTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #177 (S9): Die App liest und speichert Karten mit Wochenrhythmus und Antwortart "auto".
//  Spec: DOCS/specs/features/feature-177-karte-woche.md (AC-1, AC-5, AC-7, AC-14, D6).
//
//  VOM TEST VORAUSGESETZTE API:
//    ClaudeCard.rhythm: ClaudeCard.Rhythm?  mit  times: Int  (JSON-Schluessel "rhythm", "unit", "times")
//    ClaudeCard.Answer.Kind.auto;  ClaudeCard.Answer.goal: ClaudeChallenge.Impulse.Goal?  (JSON-Schluessel "goal")
//    ChallengeTodayItem.week: WeekRhythm.Progress?
//    Beispieldateien (legt ein anderer Agent an): valid/tracker-kraft-dreimal-die-woche.json,
//      tracker-wochenrueckblick-sonntag.json, tracker-dehnen-zweimal-die-woche.json; zehn Dateien unter invalid/.
//  Hinweis: Die Spec nennt `ChallengeTodayCard.cardItems`; die Funktion heisst im Code `ChallengeTodayState.cardItems`.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class KarteWocheAnnahmeTests: XCTestCase {

    private typealias Json = [String: Any]

    private let kraft = "tracker-kraft-dreimal-die-woche.json"
    private let rueckblick = "tracker-wochenrueckblick-sonntag.json"
    private let dehnen = "tracker-dehnen-zweimal-die-woche.json"
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private var container: ModelContainer!
    private var context: ModelContext!
    private var defaults: UserDefaults!
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.firstWeekday = 2
        return c
    }()

    override func setUp() async throws {
        try await super.setUp()
        container = try CardTestSupport.makeContainer()
        context = ModelContext(container)
        let name = "KarteWocheAnnahmeTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
    }

    override func tearDown() async throws {
        context = nil; container = nil; defaults = nil
        try await super.tearDown()
    }

    // MARK: - Helfer

    private func readCard(_ file: String, dir: String = "valid") throws -> ClaudeCard {
        let raw = try CardTestSupport.rawDelivery(file, dir: dir)
        let d = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        guard case .tracker(let t) = try XCTUnwrap(d.items.first, file) else {
            XCTFail("\(file): kein Tracker"); throw ClaudeDeliveryError(code: "TEST", reason: "\(file): kein Tracker")
        }
        return try XCTUnwrap(t.card, "\(file): keine Karte")
    }

    /// Lieferung aus der Beispieldatei; `edit` aendert das erste Element, eigene deliveryId.
    private func raw(_ file: String, id: String = UUID().uuidString, edit: (inout Json) -> Void = { _ in }) throws -> Json {
        var d = try CardTestSupport.rawDelivery(file)
        d["deliveryId"] = id
        var items = try XCTUnwrap(d["items"] as? [Json])
        edit(&items[0])
        d["items"] = items
        return d
    }

    @discardableResult
    private func apply(_ raw: Json) throws -> ClaudeApplyResult {
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        return ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: now, center: NotificationCenter(),
                                 trackerGateway: ClaudeTrackerGateway(context: context))
    }

    private func trackers() throws -> [Tracker] { try context.fetch(FetchDescriptor<Tracker>()) }

    private func items(_ t: [Tracker], day: Int = 9) -> [ChallengeTodayItem] {
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12))!
        return ChallengeTodayState.cardItems(trackers: t, today: today, calendar: calendar)
    }

    private func setRhythm(_ times: Int) -> (inout Json) -> Void {
        { $0["rhythm"] = ["unit": "week", "times": times] }
    }

    // MARK: - Lesen der drei Beispiele (AC-1, AC-5)

    /// Verhalten (AC-1): "Kraft dreimal die Woche" wird gelesen: fuellt sich selbst aus Workout ab 15 Minuten, 3-mal pro Woche.
    func testReadCardKraftDreimalIsAccepted() throws {
        let card = try readCard(kraft)
        XCTAssertTrue(card.answer.type == ClaudeCard.Answer.Kind.auto)
        XCTAssertEqual(card.answer.goal?.source, .workout)
        XCTAssertEqual(card.answer.goal?.minutes, 15)
        XCTAssertEqual(card.rhythm?.times, 3)
    }

    /// Verhalten (AC-5): "Wochenrueckblick" wird gelesen: Notiz, 1-mal pro Woche, Eintrag zaehlt.
    func testReadCardWochenrueckblickIsAccepted() throws {
        let card = try readCard(rueckblick)
        XCTAssertTrue(card.answer.type == ClaudeCard.Answer.Kind.note)
        XCTAssertEqual(card.rhythm?.times, 1)
        XCTAssertEqual(card.fulfilled?.rule, .entered)
    }

    /// Verhalten (AC-5): "Dehnen zweimal die Woche" wird gelesen: Skala mit Notiz, 2-mal pro Woche.
    func testReadCardDehnenIsAccepted() throws {
        let card = try readCard(dehnen)
        XCTAssertTrue(card.answer.type == ClaudeCard.Answer.Kind.scale)
        XCTAssertEqual(card.answer.note, true)
        XCTAssertEqual(card.rhythm?.times, 2)
    }

    // MARK: - Bestand (AC-7)

    /// Verhalten (AC-7): Eine gespeicherte Karte ohne rhythm/goal (Altdaten) bleibt lesbar und ist taeglich.
    func testStoredCardWithoutRhythmStillDecodes() throws {
        let json = #"{"itemId":"claude.alt-aaaaaa","revision":1,"why":"w","deliveredAt":0,"card":{"text":"Wie erholt?","answer":{"type":"scale","note":true},"fulfilled":{"rule":"entered"}}}"#
        let origin = try JSONDecoder().decode(ClaudeOrigin.self, from: Data(json.utf8))
        let card = try XCTUnwrap(origin.card)
        XCTAssertEqual(card.text, "Wie erholt?")
        XCTAssertNil(card.rhythm)
        XCTAssertNil(card.answer.goal)
    }

    /// Verhalten (AC-7, AC-10): Dieselbe Karte mit Rhythmus traegt einen Wochenstand, ohne Rhythmus ist sie taeglich.
    func testCardWithRhythmHasWeek() throws {
        try apply(raw(dehnen))
        let item = try XCTUnwrap(items(try trackers()).first)
        let week = try XCTUnwrap(item.week)
        XCTAssertEqual(week.times, 2)
        XCTAssertEqual(week.done, 0)
        XCTAssertEqual(week.marks.count, 7)
    }

    func testCardWithoutRhythmIsDaily() throws {
        try apply(raw(dehnen) { $0["rhythm"] = nil })
        let item = try XCTUnwrap(items(try trackers()).first)
        XCTAssertNil(item.week)
    }

    /// Verhalten (AC-7): "challenge-week.json" wird weiter angenommen.
    func testReadChallengeWeekStillAccepted() throws {
        let raw = try CardTestSupport.rawDelivery("challenge-week.json")
        let d = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        guard case .challenge = try XCTUnwrap(d.items.first) else { return XCTFail("erwartet .challenge") }
    }

    // MARK: - Aendern und Zuruecknehmen (AC-14)

    /// Verhalten (AC-14): Revision 2 ersetzt den Rhythmus (3 auf 2) an derselben Karte; es bleibt eine Karte.
    func testHigherRevisionReplacesRhythm() throws {
        XCTAssertEqual(try apply(raw(kraft)), .applied)
        XCTAssertEqual(try trackers().first?.claudeOrigin?.card?.rhythm?.times, 3)
        XCTAssertEqual(try apply(raw(kraft) { $0["revision"] = 2; setRhythm(2)(&$0) }), .applied)
        let all = try trackers()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.claudeOrigin?.card?.rhythm?.times, 2)
        XCTAssertEqual(all.first?.claudeOrigin?.revision, 2)
        XCTAssertEqual(items(all).count, 1)
        XCTAssertEqual(items(all).first?.week?.times, 2)
    }

    /// Verhalten (AC-14): Nach der Ruecknahme steht keine Karte mehr unter "Heute", die Gewohnheit besteht weiter.
    func testWithdrawalLeavesNoCardItem() throws {
        try apply(raw(kraft))
        let id = try XCTUnwrap(try trackers().first?.claudeOrigin?.itemId)
        var d = try raw(kraft)
        d["items"] = [["kind": "withdrawal", "itemId": id] as Json]
        try apply(d)
        let all = try trackers()
        XCTAssertEqual(all.count, 1, "Gewohnheit bleibt mit ihrem Verlauf")
        XCTAssertTrue(items(all).isEmpty)
    }

    /// Verhalten (AC-14): Gleiche oder niedrigere Revision aendert nichts.
    func testSameOrLowerRevisionHasNoEffect() throws {
        try apply(raw(kraft) { $0["revision"] = 2; setRhythm(2)(&$0) })
        for rev in [2, 1] {
            let result = try apply(raw(kraft) { $0["revision"] = rev; setRhythm(1)(&$0) })
            XCTAssertNotEqual(result, .applied, "Revision \(rev)")
            XCTAssertEqual(try trackers().first?.claudeOrigin?.card?.rhythm?.times, 2, "Revision \(rev)")
        }
        XCTAssertEqual(try trackers().count, 1)
    }

    // MARK: - Leser prueft dieselben Grenzen (D6)

    /// Verhalten (D6): Jede der zehn ungueltigen S9-Dateien lehnt der Leser der App ab.
    func testReaderRejectsEveryInvalidS9File() throws {
        let files = ["tracker-rhythm-times-0", "tracker-rhythm-times-8", "tracker-rhythm-unit-day",
                     "tracker-rhythm-without-answer", "tracker-auto-without-rhythm", "tracker-auto-without-goal",
                     "tracker-auto-with-fulfilled", "tracker-auto-goal-type-unknown", "tracker-auto-goal-minutes-0",
                     "tracker-atleast-daily"]
        for name in files {
            let raw = try CardTestSupport.rawDelivery("\(name).json", dir: "invalid")
            let data = try JSONSerialization.data(withJSONObject: raw)
            XCTAssertThrowsError(try ClaudeDelivery.read(data), "\(name) muss der Leser ablehnen") { error in
                XCTAssertEqual((error as? ClaudeDeliveryError)?.code, "APP_CANNOT_READ", name)
            }
        }
    }
}
