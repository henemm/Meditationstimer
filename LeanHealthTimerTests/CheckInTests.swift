//
//  CheckInTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #173 (Epic #160 G13): Check-in = Tageskarte ohne Plan, Antwort 1-5 plus Notiz.
//  Spec: DOCS/specs/features/feature-173-checkin.md (AC-1 bis AC-8).
//
//  Angenommene API (laut Spec, Festlegungen 1-10):
//    TrackerLevel.checkInLevels, Tracker.isCheckIn, TrackerPreset.PresetCategory.checkIn
//    ChallengeTodayItem.answer (.none/.note/.scale), .trackerID, .scaleValue
//    ChallengeTodayState.checkInItems(trackers:today:calendar:) -> [ChallengeTodayItem]
//    ChallengeTodayState.listTrackers(from:) -> [Tracker]
//    CheckInWriter(context:save:).answer(tracker:level:note:now:calendar:) -> Bool
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class CheckInTests: XCTestCase {

    private struct SaveFailure: Error {}

    private var container: ModelContainer!
    private var context: ModelContext!
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        container = try! ModelContainer(for: Schema([Tracker.self, TrackerLog.self]),
                                        configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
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

    private func checkInPreset() throws -> TrackerPreset {
        try XCTUnwrap(TrackerPreset.all.first { $0.name == "Check-in" }, "Vorlage Check-in fehlt")
    }

    @discardableResult
    private func makeCheckIn(order: Int = 0, active: Bool = true, question: String = "Wie erholt bist du?") throws -> Tracker {
        let t = try checkInPreset().createTracker()
        t.name = question
        t.displayOrder = order
        t.isActive = active
        context.insert(t)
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

    // MARK: - AC-1

    /// Verhalten: Die fuenf Antwort-Stufen sind 1 bis 5, tragen die Schluessel checkin1 bis checkin5 und zaehlen alle als Erfolg.
    func testCheckInLevelsAreOneToFiveAllSuccess() {
        let levels = TrackerLevel.checkInLevels
        XCTAssertEqual(levels.count, 5)
        XCTAssertEqual(levels.map(\.id), [1, 2, 3, 4, 5])
        XCTAssertEqual(levels.map(\.key), ["checkin1", "checkin2", "checkin3", "checkin4", "checkin5"])
        XCTAssertTrue(levels.allSatisfy { $0.streakEffect == .success })
    }

    /// Verhalten: Ein Tracker aus der Vorlage Check-in wird als Check-in erkannt.
    func testPresetTrackerIsCheckIn() throws {
        let t = try checkInPreset().createTracker()
        XCTAssertTrue(t.isCheckIn)
    }

    /// Verhalten: Stimmung, NoAlc, Wasser und Challenge-Tracker sind keine Check-ins.
    func testOtherTrackersAreNotCheckIn() throws {
        for name in ["Mood", "NoAlc", "Drink Water"] {
            let preset = try XCTUnwrap(TrackerPreset.all.first { $0.name == name }, name)
            XCTAssertFalse(preset.createTracker().isCheckIn, "\(name) darf kein Check-in sein")
        }
        let challenge = Tracker(name: "Challenge", icon: "🌿", type: .good, trackingMode: .yesNo)
        challenge.challengeItemId = "claude.challenge-x"
        XCTAssertFalse(challenge.isCheckIn)
        // Die Vorlage muss existieren, sonst beweist "kein Check-in" fuer die anderen nichts.
        _ = try checkInPreset()
    }

    // MARK: - AC-2

    /// Verhalten: Die Vorlage legt einen Tracker ohne Health, Widget, Kalender, Belohnung und Tagesgrenze an.
    func testCheckInPresetCreatesTrackerWithoutIntegrations() throws {
        let t = try checkInPreset().createTracker()
        XCTAssertEqual(t.trackingMode, .levels)
        XCTAssertNil(t.healthKitType)
        XCTAssertFalse(t.saveToHealthKit)
        XCTAssertFalse(t.showInWidget)
        XCTAssertFalse(t.showInCalendar)
        XCTAssertNil(t.rewardConfig)
        XCTAssertNil(t.dayAssignmentRaw)
        XCTAssertEqual(t.levels, TrackerLevel.checkInLevels)
    }

    /// Verhalten: Beim Anlegen steht eine Standardfrage auf der Karte, nicht noch einmal der Titel "Check-in".
    func testCheckInPresetDefaultQuestionIsNotTitle() throws {
        let t = try checkInPreset().createTracker()
        XCTAssertFalse(t.name.isEmpty)
        XCTAssertNotEqual(t.name, "Check-in")
        XCTAssertTrue(t.name == "Wie geht es dir heute?" || t.name == "How are you today?", "Standardfrage: \(t.name)")
    }

    /// Verhalten: Die Vorlage liegt nur in der eigenen Kategorie, nicht zusaetzlich unter "Level-Based".
    func testCheckInPresetOnlyInOwnCategory() {
        XCTAssertEqual(TrackerManager.presets(for: .checkIn).count, 1)
        XCTAssertFalse(TrackerManager.presets(for: .levelBased).contains { $0.name == "Check-in" })
    }

    // MARK: - AC-3

    /// Verhalten: Je aktivem Check-in gibt es eine Karte, in Reihenfolge der Anzeige-Ordnung, mit Skala-Antwort.
    func testCheckInItemsOnePerActiveCheckInInDisplayOrder() throws {
        let b = try makeCheckIn(order: 2, question: "Zweite")
        let a = try makeCheckIn(order: 1, question: "Erste")
        let items = ChallengeTodayState.checkInItems(trackers: [b, a], today: at(17), calendar: calendar)
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.map(\.trackerID), [a.id, b.id])
        for item in items {
            XCTAssertTrue(item.answer == ChallengeTodayItem.AnswerKind.scale)
            XCTAssertEqual(item.title, "Check-in")
            XCTAssertTrue(item.itemId.hasPrefix("checkin-"))
            XCTAssertNotNil(item.trackerID)
        }
    }

    /// Verhalten: Inaktive Check-ins und normale Tracker erzeugen keine Karte.
    func testInactiveAndNonCheckInTrackersGiveNoItem() throws {
        let inactive = try makeCheckIn(active: false)
        let normal = Tracker(name: "Wasser", icon: "💧", type: .good, trackingMode: .counter)
        context.insert(normal)
        let items = ChallengeTodayState.checkInItems(trackers: [inactive, normal], today: at(17), calendar: calendar)
        XCTAssertTrue(items.isEmpty)
    }

    /// Verhalten: Ohne Antwort heute ist die Karte offen.
    func testItemOpenWithoutLogToday() throws {
        let t = try makeCheckIn()
        let item = try XCTUnwrap(ChallengeTodayState.checkInItems(trackers: [t], today: at(17), calendar: calendar).first)
        XCTAssertFalse(item.isDone)
        XCTAssertNil(item.scaleValue)
    }

    /// Verhalten: Mit Antwort 4 und Notiz heute zeigt die Karte erledigt, 4 und die Notiz.
    func testItemDoneWithScaleAndNote() throws {
        let t = try makeCheckIn()
        addLog(t, at: at(17, 8), value: 4, note: "gut")
        let item = try XCTUnwrap(ChallengeTodayState.checkInItems(trackers: [t], today: at(17, 20), calendar: calendar).first)
        XCTAssertTrue(item.isDone)
        XCTAssertEqual(item.scaleValue, 4)
        XCTAssertEqual(item.todayNote, "gut")
    }

    /// Verhalten: Eine Antwort von gestern macht die Karte heute nicht erledigt.
    func testYesterdayLogDoesNotCountAsDone() throws {
        let t = try makeCheckIn()
        addLog(t, at: at(16, 22), value: 5, note: "gestern")
        let item = try XCTUnwrap(ChallengeTodayState.checkInItems(trackers: [t], today: at(17), calendar: calendar).first)
        XCTAssertFalse(item.isDone)
        XCTAssertNil(item.scaleValue)
    }

    /// Verhalten: Bei mehreren Antworten heute zaehlt die spaeteste.
    func testLatestLogOfTodayWins() throws {
        let t = try makeCheckIn()
        addLog(t, at: at(17, 8), value: 2, note: "frueh")
        addLog(t, at: at(17, 18), value: 5, note: "spaet")
        let item = try XCTUnwrap(ChallengeTodayState.checkInItems(trackers: [t], today: at(17, 20), calendar: calendar).first)
        XCTAssertEqual(item.scaleValue, 5)
        XCTAssertEqual(item.todayNote, "spaet")
    }

    // MARK: - AC-4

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

    /// Verhalten: Ein Impuls-Tag der Challenge hat keine Antwortart und gehoert keinem Check-in-Tracker.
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

    // MARK: - AC-5

    /// Verhalten: Die Antwort schreibt genau einen Eintrag mit Stufe, bereinigter einzeiliger Notiz und Zeitstempel.
    func testAnswerWritesLevelAndNormalizedNote() throws {
        let t = try makeCheckIn()
        let writer = CheckInWriter(context: context)
        XCTAssertTrue(writer.answer(tracker: t, level: 4, note: "  Lange\ngeschlafen  ", now: at(17, 9), calendar: calendar))
        let all = try logs()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.value, 4)
        XCTAssertEqual(all.first?.note, "Lange geschlafen")
        XCTAssertEqual(all.first?.timestamp, at(17, 9))
    }

    /// Verhalten: Leere oder nur aus Leerzeichen bestehende Notiz wird als "keine Notiz" gespeichert.
    func testEmptyNoteIsStoredAsNil() throws {
        let t = try makeCheckIn()
        let writer = CheckInWriter(context: context)
        XCTAssertTrue(writer.answer(tracker: t, level: 3, note: "   ", now: at(17), calendar: calendar))
        let all = try logs()
        XCTAssertEqual(all.count, 1)
        XCTAssertNil(all.first?.note)
    }

    /// Verhalten: Eine Notiz mit 400 Zeichen wird auf 300 gekuerzt.
    func testLongNoteIsCutTo300() throws {
        let t = try makeCheckIn()
        let writer = CheckInWriter(context: context)
        XCTAssertTrue(writer.answer(tracker: t, level: 3, note: String(repeating: "a", count: 400), now: at(17), calendar: calendar))
        XCTAssertEqual(try logs().first?.note?.count, 300)
    }

    /// Verhalten: Zahlen ausserhalb 1 bis 5 werden abgelehnt, es entsteht kein Eintrag.
    func testInvalidLevelIsRejected() throws {
        let t = try makeCheckIn()
        let writer = CheckInWriter(context: context)
        XCTAssertFalse(writer.answer(tracker: t, level: 0, note: nil, now: at(17), calendar: calendar))
        XCTAssertFalse(writer.answer(tracker: t, level: 6, note: nil, now: at(17), calendar: calendar))
        XCTAssertEqual(try logs().count, 0)
    }

    // MARK: - AC-6

    /// Verhalten: Eine zweite Antwort am selben Tag ersetzt die erste (ein Eintrag, neue Zahl, neue Notiz).
    func testSecondAnswerSameDayReplacesFirst() throws {
        let t = try makeCheckIn()
        let writer = CheckInWriter(context: context)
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
        let t = try makeCheckIn()
        addLog(t, at: at(16, 20), value: 5, note: "gestern")
        let writer = CheckInWriter(context: context)
        XCTAssertTrue(writer.answer(tracker: t, level: 3, note: nil, now: at(17), calendar: calendar))
        let all = try logs().sorted { $0.timestamp < $1.timestamp }
        XCTAssertEqual(all.count, 2)
        XCTAssertEqual(all.first?.value, 5)
        XCTAssertEqual(all.last?.value, 3)
    }

    /// Verhalten: 23:50 und 00:10 des Folgetags sind zwei Tage, zwei Eintraege (Kalendertag, keine Tagesgrenze).
    func testAnswersAcrossMidnightAreSeparateDays() throws {
        let t = try makeCheckIn()
        let writer = CheckInWriter(context: context)
        XCTAssertTrue(writer.answer(tracker: t, level: 4, note: nil, now: at(17, 23, 50), calendar: calendar))
        XCTAssertTrue(writer.answer(tracker: t, level: 2, note: nil, now: at(18, 0, 10), calendar: calendar))
        XCTAssertEqual(try logs().count, 2)
    }

    // MARK: - AC-7

    /// Verhalten: Scheitert das Speichern, bleibt die bisherige Antwort des Tages erhalten und es wird false gemeldet.
    func testWriteFailureKeepsPreviousAnswer() throws {
        let t = try makeCheckIn()
        let ok = CheckInWriter(context: context)
        XCTAssertTrue(ok.answer(tracker: t, level: 4, note: "alt", now: at(17, 8), calendar: calendar))

        let failing = CheckInWriter(context: context, save: { _ in throw SaveFailure() })
        XCTAssertFalse(failing.answer(tracker: t, level: 1, note: "neu", now: at(17, 18), calendar: calendar))

        let all = try logs()
        XCTAssertEqual(all.count, 1, "Die alte Antwort darf nicht verloren gehen")
        XCTAssertEqual(all.first?.value, 4)
        XCTAssertEqual(all.first?.note, "alt")
    }

    /// Verhalten: Eine Antwort schaltet weder Health noch Widget ein.
    func testAnswerDoesNotEnableHealthKit() throws {
        let t = try makeCheckIn()
        XCTAssertTrue(CheckInWriter(context: context).answer(tracker: t, level: 4, note: nil, now: at(17), calendar: calendar))
        XCTAssertFalse(t.saveToHealthKit)
        XCTAssertFalse(t.showInWidget)
        XCTAssertNil(t.healthKitType)
    }

    // MARK: - AC-8

    /// Verhalten: Die Gewohnheiten-Liste enthaelt keine Check-ins, die Reihenfolge der anderen bleibt.
    func testListTrackersExcludeCheckIns() throws {
        let a = Tracker(name: "A", icon: "⭐️", type: .good, trackingMode: .yesNo, displayOrder: 0)
        let c = try makeCheckIn(order: 1)
        let b = Tracker(name: "B", icon: "⭐️", type: .good, trackingMode: .yesNo, displayOrder: 2)
        context.insert(a)
        context.insert(b)
        let list = ChallengeTodayState.listTrackers(from: [a, c, b])
        XCTAssertEqual(list.map(\.name), ["A", "B"])
    }
}
