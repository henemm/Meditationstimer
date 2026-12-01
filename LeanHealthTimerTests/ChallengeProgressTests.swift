//
//  ChallengeProgressTests.swift
//  LeanHealthTimerTests
//
//  TDD RED fuer #63 Runde 63-3 (AC-1 bis AC-12): Rechenkern der Impuls-Challenge.
//  Spec: DOCS/specs/features/feature-63-3-challenge-fortschritt.md
//
//  VERBINDLICHER API-VERTRAG (Tech Lead). Der Developer setzt genau diese Namen um.
//  Die Tests in dieser Datei, ChallengeProgressWriteTests und ChallengeTrackerFilterTests benutzen sie.
//
//  // Services/ChallengeProgress.swift — Kern nur Foundation
//  struct ChallengeProgress: Equatable {
//      enum DayStatus: String, Equatable { case done, madeUp = "made_up", skipped, open }
//      struct Day: Equatable { let date: Date; let status: DayStatus }   // date = startOfDay im uebergebenen Kalender
//      struct Decisions: Equatable {
//          var extendedBy: Int = 0
//          var madeUp: Set<Date> = []          // Kalendertage (startOfDay)
//          init(extendedBy: Int = 0, madeUp: Set<Date> = [])
//      }
//      let day: Int                // 0 vor Start, sonst min(Tage seit Start + 1, totalDays)
//      let totalDays: Int          // days + extendedBy
//      let startDay: Date          // startOfDay
//      let lastDay: Date           // startDay + totalDays - 1 (startOfDay)
//      let isFinished: Bool
//      let impulseIndex: Int?      // 0-basierter Index des Impulses von heute (Impuls 1 = 0), nil vor Start/nach Ende/Verlaengerungstag/ausserhalb der Impulsliste
//      let dayList: [Day]          // Start bis min(heute, lastDay), aufsteigend
//
//      /// nil bei ungueltigem startDate ("2026-02-30", "abc", "") oder days < 1
//      static func compute(startDate: String, days: Int, impulseCount: Int,
//                          decisions: Decisions = Decisions(), entryDays: Set<Date>,
//                          today: Date, calendar: Calendar) -> ChallengeProgress?
//
//      /// trimmt, ersetzt Zeilenumbrueche (\n, \r\n, \r) durch je ein Leerzeichen, kuerzt auf 300 Zeichen (Character, nicht UTF-16), leer -> nil
//      static func normalizedNote(_ note: String?) -> String?
//  }
//
//  enum ChallengeTrackerFilter {
//      /// isActive && challengeItemId == nil — dasselbe Predicate nutzen TrackerTab und SmartRemindersView in @Query
//      static var visible: Predicate<Tracker> { get }
//  }
//
//  @MainActor
//  struct ChallengeEntryWriter {
//      init(context: ModelContext, save: @escaping (ModelContext) throws -> Void = { try $0.save() })
//      /// Schliesst den Impuls von `day` ab. false (ohne Aenderung) bei Tag in der Zukunft (> today), vor Start, nach lastDay,
//      /// ungueltigem Rahmen oder Speicherfehler (dann context.rollback()). Legt beim ersten Mal den Tracker an
//      /// (Name=title, icon=symbol, type .good, Ja/Nein, saveToHealthKit=false, showInCalendar=false, dayAssignmentRaw=nil,
//      /// isActive=true, challengeItemId=itemId), zieht sonst Name/Symbol nach. Ein TrackerLog je Kalendertag,
//      /// timestamp = 12:00 des Tags im Kalender; zweites Abschliessen ersetzt nur die Notiz (normalisiert).
//      @discardableResult
//      func complete(itemId: String, title: String, symbol: String, startDate: String, days: Int,
//                    decisions: ChallengeProgress.Decisions = ChallengeProgress.Decisions(),
//                    day: Date, note: String?, today: Date, calendar: Calendar) -> Bool
//      /// Der Challenge-Tracker zu itemId oder nil
//      func tracker(itemId: String) -> Tracker?
//  }
//
//  AC-11 "Eintraege bleiben im Speicher": Der Kern ist rein (liest nur eine Menge von Tagen, schreibt nichts);
//  die Eintraege liegen unveraendert in der uebergebenen Menge. Das wird hier ueber die Gleichheit der
//  Eingabemenge vor und nach compute und ueber ein Wiederaufleben bei laengerem Rahmen belegt.
//

import XCTest
@testable import Lean_Health_Timer

final class ChallengeProgressTests: XCTestCase {

    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Berlin")!
        calendar = cal
    }

    override func tearDown() {
        calendar = nil
        super.tearDown()
    }

    // MARK: - Helfer

    private let start = "2026-11-14"

    /// Kalendertag im November 2026 (startOfDay)
    private func day(_ d: Int, month: Int = 11) -> Date {
        calendar.startOfDay(for: calendar.date(from: DateComponents(year: 2026, month: month, day: d))!)
    }

    private func at(_ d: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: d, hour: hour, minute: minute))!
    }

    private func compute(today: Date, entries: Set<Date> = [], days: Int = 7, stageDays: [Int]? = nil,
                         decisions: ChallengeProgress.Decisions = ChallengeProgress.Decisions(),
                         startDate: String? = nil) -> ChallengeProgress? {
        ChallengeProgress.compute(startDate: startDate ?? start, stageDays: stageDays ?? [days],
                                  decisions: decisions, entryDays: entries, today: today, calendar: calendar)
    }

    private func status(_ p: ChallengeProgress, _ d: Int) -> ChallengeProgress.DayStatus? {
        p.dayList.first { $0.date == day(d) }?.status
    }

    // MARK: - AC-1 bis AC-7

    /// Verhalten: Vor dem Start zeigt die Challenge Tag 0, keinen Impuls und keine Tage.
    func testBeforeStartDayZeroNoImpulse() throws {
        let p = try XCTUnwrap(compute(today: at(13, 10)))
        XCTAssertEqual(p.day, 0)
        XCTAssertNil(p.stage)
        XCTAssertTrue(p.dayList.isEmpty)
        XCTAssertFalse(p.isFinished)
        XCTAssertEqual(p.lastDay, day(20))
    }

    /// Verhalten: Am ersten Tag ist Tag 1, Impuls 1 ist dran und der Tag ist offen.
    func testFirstDayOpenWithImpulseOne() throws {
        let p = try XCTUnwrap(compute(today: at(14, 8)))
        XCTAssertEqual(p.day, 1)
        XCTAssertEqual(p.stage?.dayInStage, 1)
        XCTAssertEqual(p.stage?.index, 0)
        XCTAssertEqual(p.stage?.count, 1)
        XCTAssertEqual(p.dayList, [.init(date: day(14), status: .open)])
    }

    /// Verhalten: Mitten in der Challenge stehen erledigte, ausgelassene und der offene Tag richtig in der Liste.
    func testMiddleDayStatusList() throws {
        let p = try XCTUnwrap(compute(today: at(17, 9), entries: [day(14), day(16)]))
        XCTAssertEqual(p.day, 4)
        XCTAssertEqual(p.stage?.dayInStage, 4)
        XCTAssertEqual(p.dayList, [
            .init(date: day(14), status: .done),
            .init(date: day(15), status: .skipped),
            .init(date: day(16), status: .done),
            .init(date: day(17), status: .open),
        ])
    }

    /// Verhalten: Ist der heutige Impuls abgeschlossen, gilt heute als erledigt und nicht als offen.
    func testTodayWithEntryIsDone() throws {
        let p = try XCTUnwrap(compute(today: at(17, 21), entries: [day(17)]))
        XCTAssertEqual(status(p, 17), .done)
    }

    /// Verhalten: Am letzten Tag laeuft die Challenge noch, Impuls 7 ist dran.
    func testLastDayStillRunning() throws {
        let p = try XCTUnwrap(compute(today: at(20, 23, 30)))
        XCTAssertEqual(p.day, 7)
        XCTAssertEqual(p.stage?.dayInStage, 7)
        XCTAssertFalse(p.isFinished)
        XCTAssertEqual(p.dayList.count, 7)
    }

    /// Verhalten: Nach dem letzten Tag ist die Challenge beendet, es gibt keinen Impuls, die Liste endet am letzten Tag.
    func testAfterEndIsFinishedNoImpulse() throws {
        for d in [21, 25, 30] {
            let p = try XCTUnwrap(compute(today: at(d, 10)))
            XCTAssertTrue(p.isFinished, "Tag \(d)")
            XCTAssertNil(p.stage, "Tag \(d)")
            XCTAssertEqual(p.day, 7, "Tag \(d)")
            XCTAssertEqual(p.dayList.count, 7, "Tag \(d)")
            XCTAssertEqual(p.dayList.last?.date, day(20), "Tag \(d)")
        }
    }

    /// Verhalten: Verlaengerungstage haben keinen Impuls; das Ende rueckt um die Verlaengerung nach hinten.
    func testExtensionDayHasNoImpulse() throws {
        let dec = ChallengeProgress.Decisions(extendedBy: 2)
        let p = try XCTUnwrap(compute(today: at(22, 12), decisions: dec))
        XCTAssertEqual(p.totalDays, 9)
        XCTAssertEqual(p.lastDay, day(22))
        XCTAssertEqual(p.day, 9)
        XCTAssertNil(p.stage)
        XCTAssertFalse(p.isFinished)

        let after = try XCTUnwrap(compute(today: at(23, 12), decisions: dec))
        XCTAssertTrue(after.isFinished)
    }

    // MARK: - AC-8 bis AC-11

    /// Verhalten: Ein nachgeholter Tag zaehlt nur mit Eintrag als nachgeholt; ohne Eintrag bleibt er ausgelassen.
    func testMadeUpDayNeedsEntry() throws {
        let dec = ChallengeProgress.Decisions(madeUp: [day(15)])
        let withEntry = try XCTUnwrap(compute(today: at(17, 9), entries: [day(15)], decisions: dec))
        XCTAssertEqual(status(withEntry, 15), .madeUp)

        let without = try XCTUnwrap(compute(today: at(17, 9), entries: [], decisions: dec))
        XCTAssertEqual(status(without, 15), .skipped)
    }

    /// Verhalten: Nachgeholte Tage ausserhalb des Challenge-Zeitraums aendern nichts.
    func testMadeUpOutsideRangeIgnored() throws {
        let plain = try XCTUnwrap(compute(today: at(17, 9), entries: [day(14)]))
        let dec = ChallengeProgress.Decisions(madeUp: [day(10), day(25)])
        let withMadeUp = try XCTUnwrap(compute(today: at(17, 9), entries: [day(14)], decisions: dec))
        XCTAssertEqual(withMadeUp, plain)

        let afterEnd = try XCTUnwrap(compute(today: at(27, 9), entries: [day(14)], decisions: dec))
        let afterEndPlain = try XCTUnwrap(compute(today: at(27, 9), entries: [day(14)]))
        XCTAssertEqual(afterEnd, afterEndPlain)
    }

    /// Verhalten: Eintraege vor dem Start oder nach dem letzten Tag zaehlen nicht.
    func testEntriesOutsideRangeDoNotCount() throws {
        let entries: Set<Date> = [day(12), day(22)]
        let p = try XCTUnwrap(compute(today: at(23, 9), entries: entries))
        let plain = try XCTUnwrap(compute(today: at(23, 9)))
        XCTAssertEqual(p, plain)
        XCTAssertEqual(p.day, 7)
        XCTAssertTrue(p.isFinished)
        XCTAssertFalse(p.dayList.contains { $0.date == day(12) || $0.date == day(22) })
        XCTAssertTrue(p.dayList.allSatisfy { $0.status == .skipped })
    }

    /// Verhalten: Sinkt die Laenge der Challenge in einer neuen Fassung, rechnet alles aus dem aktuellen Rahmen neu;
    /// Eintraege bleiben unveraendert und leben bei laengerem Rahmen wieder auf.
    func testShorterRevisionRecomputesFromCurrentFrame() throws {
        let entries: Set<Date> = [day(14), day(15), day(16), day(17), day(18)]
        let snapshot = entries
        let today = at(18, 10)

        let long = try XCTUnwrap(compute(today: today, entries: entries, days: 7))
        XCTAssertFalse(long.isFinished)
        XCTAssertEqual(status(long, 18), .done)

        let short = try XCTUnwrap(compute(today: today, entries: entries, days: 3))
        XCTAssertEqual(short.lastDay, day(16))
        XCTAssertTrue(short.isFinished)
        XCTAssertEqual(short.dayList.map(\.date), [day(14), day(15), day(16)])
        XCTAssertNil(status(short, 17))
        XCTAssertNil(status(short, 18))
        XCTAssertTrue(short.dayList.allSatisfy { $0.status == .done })

        XCTAssertEqual(entries, snapshot, "Eintraege bleiben unveraendert")
        let longAgain = try XCTUnwrap(compute(today: today, entries: entries, days: 7))
        XCTAssertEqual(longAgain, long, "bei laengerem Rahmen zaehlen Tag 4 und 5 wieder")
    }

    // MARK: - AC-12

    /// Verhalten: Der Starttag ist ein lokaler Kalendertag, nicht UTC; ungueltige Startdaten fuehren nicht zum Absturz.
    func testStartDateIsLocalCalendarDay() throws {
        for zone in ["Pacific/Auckland", "America/Los_Angeles"] {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = TimeZone(identifier: zone)!
            let startOfFirst = cal.startOfDay(for: cal.date(from: DateComponents(year: 2026, month: 11, day: 14))!)
            for (h, m) in [(0, 30), (23, 30)] {
                let now = cal.date(from: DateComponents(year: 2026, month: 11, day: 14, hour: h, minute: m))!
                let p = try XCTUnwrap(ChallengeProgress.compute(startDate: "2026-11-14", stageDays: [7],
                                                                entryDays: [], today: now, calendar: cal),
                                      "\(zone) \(h):\(m)")
                XCTAssertEqual(p.day, 1, "\(zone) \(h):\(m)")
                XCTAssertEqual(p.dayList, [.init(date: startOfFirst, status: .open)], "\(zone) \(h):\(m)")
            }
        }

        for bad in ["2026-02-30", "abc", ""] {
            XCTAssertNil(compute(today: at(14, 10), startDate: bad), "Startdatum \"\(bad)\"")
        }
        XCTAssertNil(compute(today: at(14, 10), days: 0), "days < 1")
    }

    // MARK: - 63-4a AC-12 bis AC-15 (Kern ueber Stufen)

    private func stagePos(_ p: ChallengeProgress) -> [Int?] { [p.stage?.index, p.stage?.count, p.stage?.dayInStage] }

    /// Verhalten: Bei drei Stufen steht jeder Tag in der richtigen Stufe mit dem richtigen Tag in der Stufe.
    func testStagePositionAcrossThreeStages() throws {
        let expected: [(day: Int, pos: [Int?])] = [
            (1, [0, 3, 1]), (3, [0, 3, 3]), (4, [1, 3, 1]), (7, [1, 3, 4]), (8, [2, 3, 1]), (9, [2, 3, 2]),
        ]
        for (n, pos) in expected {
            let p = try XCTUnwrap(compute(today: at(13 + n, 10), stageDays: [3, 4, 2]), "Tag \(n)")
            XCTAssertEqual(p.totalDays, 9, "Tag \(n)")
            XCTAssertEqual(p.lastDay, day(22), "Tag \(n)")
            XCTAssertEqual(p.day, n, "Tag \(n)")
            XCTAssertEqual(stagePos(p), pos, "Tag \(n)")
        }
    }

    /// Verhalten: Verlaengerungstage gehoeren zu keiner Stufe, die Challenge laeuft aber noch.
    func testExtensionDaysHaveNoStage() throws {
        let dec = ChallengeProgress.Decisions(extendedBy: 2)
        for d in [21, 22] {
            let p = try XCTUnwrap(compute(today: at(d, 10), stageDays: [3, 4], decisions: dec), "Tag \(d)")
            XCTAssertEqual(p.totalDays, 9)
            XCTAssertNil(p.stage, "Tag \(d)")
            XCTAssertFalse(p.isFinished, "Tag \(d)")
        }
        let last = try XCTUnwrap(compute(today: at(20, 10), stageDays: [3, 4], decisions: dec))
        XCTAssertEqual(last.stage?.dayInStage, 4)
        let after = try XCTUnwrap(compute(today: at(23, 10), stageDays: [3, 4], decisions: dec))
        XCTAssertTrue(after.isFinished)
    }

    /// Verhalten: Vor dem Start und nach dem Ende gibt es keine Stufe.
    func testNoStageBeforeStartAndAfterEnd() throws {
        let before = try XCTUnwrap(compute(today: at(13, 10), stageDays: [3, 4]))
        XCTAssertEqual(before.day, 0)
        XCTAssertNil(before.stage)
        let after = try XCTUnwrap(compute(today: at(25, 10), stageDays: [3, 4]))
        XCTAssertTrue(after.isFinished)
        XCTAssertNil(after.stage)
    }

    /// Verhalten: Leere, null lange oder negative Stufenlaengen ergeben keinen Fortschritt und keinen Absturz.
    func testInvalidStageDaysReturnNil() {
        XCTAssertNil(compute(today: at(14, 10), stageDays: []))
        XCTAssertNil(compute(today: at(14, 10), stageDays: [3, 0]))
        XCTAssertNil(compute(today: at(14, 10), stageDays: [0]))
        XCTAssertNil(compute(today: at(14, 10), stageDays: [3, -1]))
    }
}
