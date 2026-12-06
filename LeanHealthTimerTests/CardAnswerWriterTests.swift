//
//  CardAnswerWriterTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #173 (S6, Epic #160): Karte "Frage und Skala 1-5 mit Notiz".
//  Spec: DOCS/specs/features/feature-173-checkin.md (AC-1 bis AC-8), ersetzt CheckInTests.
//  Tracker entstehen aus Contracts/deliveries/valid/tracker-schlaf-check.json ueber den Annahme-Weg.
//
//  Angenommene API:
//    CardAnswerWriter(context:save:)                      (@MainActor, save: (ModelContext) throws -> Void)
//    CardAnswerWriter.answer(tracker:level:note:now:calendar:) -> Bool   (level: Int?, nil = keine Zahl gewaehlt)
//    ChallengeTodayItem.answer (.none/.note/.scale), .trackerID, .scaleValue
//    ChallengeTodayState.cardItems(trackers:today:calendar:) -> [ChallengeTodayItem]   [Name vom QA gewaehlt]
//    ChallengeTodayState.listTrackers(from:) -> [Tracker]
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class CardAnswerWriterTests: XCTestCase {

    private struct SaveFailure: Error {}

    private var container: ModelContainer!
    private var context: ModelContext!
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        container = try! CardTestSupport.makeContainer()
        context = ModelContext(container)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Berlin")!
        calendar = cal
    }

    override func tearDown() {
        context = nil
        container = nil
        calendar = nil
        super.tearDown()
    }

    // MARK: - Helfer

    private func at(_ d: Int, _ hour: Int = 10, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: d, hour: hour, minute: minute))!
    }

    @discardableResult
    private func makeCard(order: Int = 0, file: String = CardTestSupport.schlafCheck) throws -> Tracker {
        let t = try CardTestSupport.applyExample(file, context: context)
        t.displayOrder = order
        try context.save()
        return t
    }

    @discardableResult
    private func addLog(_ t: Tracker, at date: Date, value: Int, note: String? = nil) -> TrackerLog {
        let log = TrackerLog(timestamp: date, value: value, note: note, tracker: t)
        context.insert(log)
        try! context.save()
        return log
    }

    private func logs() throws -> [TrackerLog] {
        try context.fetch(FetchDescriptor<TrackerLog>())
    }

    // MARK: - Karten-Items (Entscheidungen 6 und 7)

    /// Verhalten: Je Karten-Tracker gibt es eine Karte mit der Frage als Titel, Skala-Antwort, in Anzeige-Reihenfolge.
    func testCardItemsOnePerCardTrackerInDisplayOrder() throws {
        let schlaf = try makeCard(order: 2)
        let dank = try makeCard(order: 1, file: CardTestSupport.dankbarkeit)
        let items = ChallengeTodayState.cardItems(trackers: [schlaf, dank], today: at(17), calendar: calendar)
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.map(\.trackerID), [dank.id, schlaf.id])
        XCTAssertEqual(items.map(\.title), ["Wofür bist du heute dankbar?", "Wie erholt bist du aufgewacht?"])
        XCTAssertTrue(items[0].answer == ChallengeTodayItem.AnswerKind.note)
        XCTAssertTrue(items[1].answer == ChallengeTodayItem.AnswerKind.scale)
        XCTAssertTrue(items.allSatisfy { $0.itemId.hasPrefix("card-") })
    }

    /// Verhalten: Inaktive und normale Tracker erzeugen keine Karte.
    func testInactiveAndNormalTrackersGiveNoCardItem() throws {
        let inactive = try makeCard()
        inactive.isActive = false
        let normal = Tracker(name: "Wasser", icon: "💧", type: .good, trackingMode: .counter)
        context.insert(normal)
        let items = ChallengeTodayState.cardItems(trackers: [inactive, normal], today: at(17), calendar: calendar)
        XCTAssertTrue(items.isEmpty)
    }

    /// Verhalten: Ohne Antwort heute ist die Karte offen.
    func testItemOpenWithoutLogToday() throws {
        let t = try makeCard()
        let item = try XCTUnwrap(ChallengeTodayState.cardItems(trackers: [t], today: at(17), calendar: calendar).first)
        XCTAssertFalse(item.isDone)
        XCTAssertNil(item.scaleValue)
    }

    /// Verhalten: Mit Antwort 4 und Notiz heute zeigt die Karte erledigt, 4 und die Notiz.
    func testItemDoneWithScaleAndNote() throws {
        let t = try makeCard()
        addLog(t, at: at(17, 8), value: 4, note: "gut")
        let item = try XCTUnwrap(ChallengeTodayState.cardItems(trackers: [t], today: at(17, 20), calendar: calendar).first)
        XCTAssertTrue(item.isDone)
        XCTAssertEqual(item.scaleValue, 4)
        XCTAssertEqual(item.todayNote, "gut")
    }

    /// Verhalten: Eine Antwort von gestern macht die Karte heute nicht erledigt.
    func testYesterdayLogDoesNotCountAsDone() throws {
        let t = try makeCard()
        addLog(t, at: at(16, 22), value: 5, note: "gestern")
        let item = try XCTUnwrap(ChallengeTodayState.cardItems(trackers: [t], today: at(17), calendar: calendar).first)
        XCTAssertFalse(item.isDone)
        XCTAssertNil(item.scaleValue)
    }

    /// Verhalten: Bei mehreren Antworten heute zaehlt die spaeteste.
    func testLatestLogOfTodayWins() throws {
        let t = try makeCard()
        addLog(t, at: at(17, 8), value: 2, note: "frueh")
        addLog(t, at: at(17, 18), value: 5, note: "spaet")
        let item = try XCTUnwrap(ChallengeTodayState.cardItems(trackers: [t], today: at(17, 20), calendar: calendar).first)
        XCTAssertEqual(item.scaleValue, 5)
        XCTAssertEqual(item.todayNote, "spaet")
    }

    // MARK: - AC-7 Antwortart der Challenge-Items

    private func challengeFrame(kind: ClaudeChallenge.Impulse.Kind) -> ClaudeStoredChallenge {
        let impulses = (1...7).map { n in
            ClaudeChallenge.Impulse(text: "Impuls \(n)", moment: .day, question: n == 1 ? "Was fiel auf?" : nil,
                                    kind: n == 1 ? kind : .impulse)
        }
        return ClaudeStoredChallenge(title: "Testchallenge", symbol: "🌿", description: nil, startDate: "2026-11-17",
                                     days: 7, impulses: impulses,
                                     claude: ClaudeOrigin(itemId: "c1", revision: 1, why: "", packageId: nil,
                                                          packageName: nil, deliveredAt: Date()))
    }

    private func challengeItem(kind: ClaudeChallenge.Impulse.Kind) throws -> ChallengeTodayItem {
        let items = ChallengeTodayState.items(frames: [challengeFrame(kind: kind)], entryDaysByItemId: [:],
                                              notesByItemId: [:], today: at(17), calendar: calendar,
                                              locale: Locale(identifier: "de_DE"))
        return try XCTUnwrap(items.first)
    }

    /// Verhalten: Ein Impuls-Tag der Challenge hat keine Antwortart und gehoert keinem Karten-Tracker.
    func testChallengeItemAnswerKindNoneForImpulse() throws {
        let item = try challengeItem(kind: .impulse)
        XCTAssertTrue(item.answer == ChallengeTodayItem.AnswerKind.none)
        XCTAssertNil(item.trackerID)
    }

    /// Verhalten: Ein Frage-Tag der Challenge hat die Antwortart Notiz.
    func testChallengeItemAnswerKindNoteForQuestion() throws {
        let item = try challengeItem(kind: .question)
        XCTAssertTrue(item.answer == ChallengeTodayItem.AnswerKind.note)
        XCTAssertNil(item.trackerID)
    }

    /// Verhalten: Die Tracker-Liste enthaelt keine Karten-Tracker, die Reihenfolge der anderen bleibt.
    func testListTrackersExcludeCardTrackers() throws {
        let a = Tracker(name: "A", icon: "⭐️", type: .good, trackingMode: .yesNo, displayOrder: 0)
        let c = try makeCard(order: 1)
        let b = Tracker(name: "B", icon: "⭐️", type: .good, trackingMode: .yesNo, displayOrder: 2)
        context.insert(a)
        context.insert(b)
        let list = ChallengeTodayState.listTrackers(from: [a, c, b])
        XCTAssertEqual(list.map(\.name), ["A", "B"])
    }

    // MARK: - AC-2 Schreiber

    /// Verhalten: Die Antwort schreibt genau einen Eintrag mit Stufe, bereinigter einzeiliger Notiz und Zeitstempel.
    func testAnswerWritesLevelAndNormalizedNote() throws {
        let t = try makeCard()
        let writer = CardAnswerWriter(context: context)
        XCTAssertTrue(writer.answer(tracker: t, level: 4, note: "  Lange\ngeschlafen  ", now: at(17, 9), calendar: calendar))
        let all = try logs()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.value, 4)
        XCTAssertEqual(all.first?.note, "Lange geschlafen")
        XCTAssertEqual(all.first?.timestamp, at(17, 9))
    }

    /// Verhalten: Leere oder nur aus Leerzeichen bestehende Notiz wird als "keine Notiz" gespeichert.
    func testEmptyNoteIsStoredAsNil() throws {
        let t = try makeCard()
        XCTAssertTrue(CardAnswerWriter(context: context).answer(tracker: t, level: 3, note: "   ", now: at(17), calendar: calendar))
        let all = try logs()
        XCTAssertEqual(all.count, 1)
        XCTAssertNil(all.first?.note)
    }

    /// Verhalten: Eine Notiz mit 400 Zeichen wird auf 300 gekuerzt.
    func testLongNoteIsCutTo300() throws {
        let t = try makeCard()
        XCTAssertTrue(CardAnswerWriter(context: context).answer(tracker: t, level: 3, note: String(repeating: "a", count: 400),
                                                                now: at(17), calendar: calendar))
        XCTAssertEqual(try logs().first?.note?.count, 300)
    }

    /// Verhalten: Zahlen ausserhalb 1 bis 5 werden abgelehnt, es entsteht kein Eintrag.
    func testInvalidLevelIsRejected() throws {
        let t = try makeCard()
        let writer = CardAnswerWriter(context: context)
        XCTAssertFalse(writer.answer(tracker: t, level: 0, note: nil, now: at(17), calendar: calendar))
        XCTAssertFalse(writer.answer(tracker: t, level: 6, note: nil, now: at(17), calendar: calendar))
        XCTAssertEqual(try logs().count, 0)
    }

    /// Verhalten: Ohne gewaehlte Zahl wird nichts geschrieben (Abschliessen bleibt aus, bis eine Zahl gewaehlt ist).
    func testDeactivatedUntilScaleChosen() throws {
        let t = try makeCard()
        let writer = CardAnswerWriter(context: context)
        XCTAssertFalse(writer.answer(tracker: t, level: nil, note: "nur Notiz", now: at(17), calendar: calendar))
        XCTAssertEqual(try logs().count, 0)
    }

    /// Verhalten: Eine zweite Antwort am selben Tag ersetzt die erste (ein Eintrag, neue Zahl, neue Notiz).
    func testSecondAnswerSameDayReplacesFirst() throws {
        let t = try makeCard()
        let writer = CardAnswerWriter(context: context)
        XCTAssertTrue(writer.answer(tracker: t, level: 4, note: "erste", now: at(17, 8), calendar: calendar))
        XCTAssertTrue(writer.answer(tracker: t, level: 2, note: "zweite", now: at(17, 18), calendar: calendar))
        let all = try logs()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.value, 2)
        XCTAssertEqual(all.first?.note, "zweite")
        XCTAssertEqual(t.logs.count, 1)
    }

    /// Verhalten: Die Antwort von gestern bleibt erhalten, wenn heute geantwortet wird.
    func testAnswerKeepsLogsOfEarlierDays() throws {
        let t = try makeCard()
        addLog(t, at: at(16, 20), value: 5, note: "gestern")
        XCTAssertTrue(CardAnswerWriter(context: context).answer(tracker: t, level: 3, note: nil, now: at(17), calendar: calendar))
        let all = try logs().sorted { $0.timestamp < $1.timestamp }
        XCTAssertEqual(all.count, 2)
        XCTAssertEqual(all.first?.value, 5)
        XCTAssertEqual(all.last?.value, 3)
    }

    /// Verhalten: 23:50 und 00:10 des Folgetags sind zwei Tage, zwei Eintraege (Kalendertag, keine Tagesgrenze).
    func testAnswersAcrossMidnightAreSeparateDays() throws {
        let t = try makeCard()
        let writer = CardAnswerWriter(context: context)
        XCTAssertTrue(writer.answer(tracker: t, level: 4, note: nil, now: at(17, 23, 50), calendar: calendar))
        XCTAssertTrue(writer.answer(tracker: t, level: 2, note: nil, now: at(18, 0, 10), calendar: calendar))
        XCTAssertEqual(try logs().count, 2)
    }

    /// Verhalten: Scheitert das Speichern, bleibt die bisherige Antwort des Tages erhalten und es wird false gemeldet.
    func testWriteFailureKeepsPreviousAnswer() throws {
        let t = try makeCard()
        XCTAssertTrue(CardAnswerWriter(context: context).answer(tracker: t, level: 4, note: "alt", now: at(17, 8), calendar: calendar))

        let failing = CardAnswerWriter(context: context, save: { _ in throw SaveFailure() })
        XCTAssertFalse(failing.answer(tracker: t, level: 1, note: "neu", now: at(17, 18), calendar: calendar))

        let all = try logs()
        XCTAssertEqual(all.count, 1, "Die alte Antwort darf nicht verloren gehen")
        XCTAssertEqual(all.first?.value, 4)
        XCTAssertEqual(all.first?.note, "alt")
    }

    /// Verhalten: Eine Antwort schaltet weder Health noch Widget ein.
    func testAnswerDoesNotEnableHealthKit() throws {
        let t = try makeCard()
        XCTAssertTrue(CardAnswerWriter(context: context).answer(tracker: t, level: 4, note: nil, now: at(17), calendar: calendar))
        XCTAssertFalse(t.saveToHealthKit)
        XCTAssertFalse(t.showInWidget)
        XCTAssertNil(t.healthKitType)
    }
}
