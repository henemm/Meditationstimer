//
//  DailyTaskTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #63 Runde 63-4a (AC-18 bis AC-26): Modell "Tagesaufgabe" und Uebersetzung der Impuls-Stufe.
//  Spec: DOCS/specs/features/feature-63-4a-tagesaufgabe.md
//
//  VERTRAG (vom QA-Writer festgelegt, soweit die Spec es offen laesst), Datei Meditationstimer iOS/Models/DailyTask.swift:
//    struct DailyTask: Equatable {
//        struct Position: Equatable { day, totalDays, stageIndex, stageCount: Int }   // Memberwise-Init in dieser Reihenfolge
//        enum Content: Equatable { case impulse(text: String, moment: ClaudeChallenge.Impulse.Moment, question: String?)
//                                  case goal(text: String) }
//        enum Completion: Equatable { case manual, automatic }
//        enum State: Equatable { case upcoming(startsOn: Date), open, done(note: String?), over }
//        let id: String; name: String; symbol: String; description: String?
//        position: Position; content: Content?; completion: Completion; state: State
//        /// `entryDays`: Kalendertage (startOfDay) mit Eintrag; `todayNote`: Notiz des Eintrags von heute.
//        /// nil bei Verlaengerungstag, fehlendem Impuls, ungueltigem Rahmen.
//        static func impulseTask(from challenge: ClaudeStoredChallenge, decisions: ChallengeProgress.Decisions = .init(),
//                                entryDays: Set<Date>, todayNote: String? = nil, today: Date, calendar: Calendar) -> DailyTask?
//    }
//    `startsOn` = startOfDay des Starttags im uebergebenen Kalender.
//

import XCTest
@testable import Lean_Health_Timer

final class DailyTaskTests: XCTestCase {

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

    // MARK: - Hilfen

    private func at(_ d: Int, _ hour: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: d, hour: hour))!
    }

    private func dayStart(_ d: Int) -> Date { calendar.startOfDay(for: at(d)) }

    private func imp(_ n: Int, _ moment: ClaudeChallenge.Impulse.Moment = .day, _ q: String? = nil) -> ClaudeChallenge.Impulse {
        ClaudeChallenge.Impulse(text: "Impuls \(n)", moment: moment, question: q)
    }

    private func origin() -> ClaudeOrigin {
        ClaudeOrigin(itemId: "claude.essen-aaaaaa", revision: 1, why: "Weil es passt.", packageId: nil, packageName: nil,
                     deliveredAt: Date(timeIntervalSince1970: 1_800_000_000))
    }

    /// Einstufige Challenge, Start 14.11., `days` Tage, Impuls n = "Impuls n"; Tag 4 ist abends mit Nachfrage.
    private func challenge(days: Int = 7, impulseCount: Int? = nil) -> ClaudeStoredChallenge {
        let list = (1...(impulseCount ?? days)).map { n in
            n == 4 ? imp(n, .evening, "Was hast du bemerkt?") : imp(n)
        }
        return ClaudeStoredChallenge(title: "Bewusst essen", symbol: "🍎", description: "Sieben Tage achtsam.",
                                     startDate: "2026-11-14",
                                     stages: [ClaudeStoredStage(days: days, content: .impulses(list))],
                                     claude: origin())
    }

    private func task(_ c: ClaudeStoredChallenge, today: Int, entries: Set<Date> = [], note: String? = nil,
                      extendedBy: Int = 0) -> DailyTask? {
        DailyTask.impulseTask(from: c, decisions: ChallengeProgress.Decisions(extendedBy: extendedBy),
                              entryDays: entries, todayNote: note, today: at(today), calendar: calendar)
    }

    // MARK: - AC-18

    /// Verhalten: Eine offene Tagesaufgabe traegt Name, Symbol, Stelle im Zeitraum, Impuls und Erledigungsart.
    func testOpenImpulseTaskHasFullForm() throws {
        let t = try XCTUnwrap(task(challenge(), today: 17))
        XCTAssertEqual(t.id, "claude.essen-aaaaaa")
        XCTAssertEqual(t.name, "Bewusst essen")
        XCTAssertEqual(t.symbol, "🍎")
        XCTAssertEqual(t.position, DailyTask.Position(day: 4, totalDays: 7, stageIndex: 0, stageCount: 1))
        XCTAssertEqual(t.content, .impulse(text: "Impuls 4", moment: .evening, question: "Was hast du bemerkt?"))
        XCTAssertEqual(t.completion, .manual)
        XCTAssertEqual(t.state, .open)
    }

    // MARK: - AC-19

    /// Verhalten: Moment und Nachfrage kommen unveraendert an; ohne Nachfrage bleibt sie leer.
    func testEveningMomentAndQuestionCarriedOver() throws {
        let c = challenge()
        let evening = try XCTUnwrap(task(c, today: 17))
        XCTAssertEqual(evening.content, .impulse(text: "Impuls 4", moment: .evening, question: "Was hast du bemerkt?"))
        let plain = try XCTUnwrap(task(c, today: 15))
        XCTAssertEqual(plain.content, .impulse(text: "Impuls 2", moment: .day, question: nil))
    }

    // MARK: - AC-20

    /// Verhalten: Vor dem Start zeigt die Aufgabe das Startdatum, keinen Inhalt, aber die Beschreibung.
    func testUpcomingTaskHasStartDateNoContent() throws {
        let t = try XCTUnwrap(task(challenge(), today: 13))
        XCTAssertEqual(t.state, .upcoming(startsOn: dayStart(14)))
        XCTAssertEqual(t.position.day, 0)
        XCTAssertNil(t.content)
        XCTAssertEqual(t.description, "Sieben Tage achtsam.")
        XCTAssertEqual(t.completion, .manual)
    }

    // MARK: - AC-21

    /// Verhalten: Mit Eintrag heute ist die Aufgabe erledigt, mit Notiz oder ohne; der Impuls bleibt sichtbar.
    func testDoneTaskCarriesNoteOrNil() throws {
        let c = challenge()
        let withNote = try XCTUnwrap(task(c, today: 17, entries: [dayStart(17)], note: "Heute achtsam"))
        XCTAssertEqual(withNote.state, .done(note: "Heute achtsam"))
        XCTAssertEqual(withNote.content, .impulse(text: "Impuls 4", moment: .evening, question: "Was hast du bemerkt?"))

        let noNote = try XCTUnwrap(task(c, today: 17, entries: [dayStart(17)]))
        XCTAssertEqual(noNote.state, .done(note: nil))

        let otherDay = try XCTUnwrap(task(c, today: 17, entries: [dayStart(16)]))
        XCTAssertEqual(otherDay.state, .open, "Eintrag von gestern erledigt heute nicht")
    }

    // MARK: - AC-22

    /// Verhalten: Nach dem Ende ist die Aufgabe vorbei; an einem Verlaengerungstag gibt es keine.
    func testFinishedTaskIsOverAndExtensionDayHasNoTask() throws {
        let over = try XCTUnwrap(task(challenge(), today: 25))
        XCTAssertEqual(over.state, .over)
        XCTAssertNil(over.content)
        XCTAssertEqual(over.position.day, over.position.totalDays)
        XCTAssertEqual(over.position.totalDays, 7)
        XCTAssertEqual(over.completion, .manual)

        XCTAssertNil(task(challenge(), today: 22, extendedBy: 2), "Verlaengerungstag")
        XCTAssertNil(task(challenge(), today: 21, extendedBy: 2), "Verlaengerungstag")
        XCTAssertNotNil(task(challenge(), today: 20, extendedBy: 2), "letzter Stufentag")
    }

    // MARK: - AC-23

    /// Verhalten: Fehlt ein Impuls (Daten von Hand verkuerzt), gibt es keine Aufgabe und keinen Absturz.
    func testMissingImpulseYieldsNoTask() {
        let c = challenge(days: 7, impulseCount: 3)
        XCTAssertNil(task(c, today: 18))
        XCTAssertNotNil(task(c, today: 16), "Tag 3 hat noch einen Impuls")
    }

    // MARK: - AC-24

    /// Verhalten: Bei zwei Stufen kommt der Impuls der aktuellen Stufe; die Rechnung ist generisch.
    func testTwoImpulseStagesPickImpulseOfCurrentStage() throws {
        let c = ClaudeStoredChallenge(
            title: "Zwei Stufen", symbol: "🪜", description: nil, startDate: "2026-11-14",
            stages: [ClaudeStoredStage(days: 3, content: .impulses((1...3).map {
                         ClaudeChallenge.Impulse(text: "AImpuls \($0)", moment: .day, question: nil) })),
                     ClaudeStoredStage(days: 2, content: .impulses([ClaudeChallenge.Impulse(text: "B1", moment: .day, question: nil),
                                                                    ClaudeChallenge.Impulse(text: "B2", moment: .evening, question: nil)]))],
            claude: origin())

        let day4 = try XCTUnwrap(task(c, today: 17))
        XCTAssertEqual(day4.position, DailyTask.Position(day: 4, totalDays: 5, stageIndex: 1, stageCount: 2))
        XCTAssertEqual(day4.content, .impulse(text: "B1", moment: .day, question: nil))

        let day3 = try XCTUnwrap(task(c, today: 16))
        XCTAssertEqual(day3.position, DailyTask.Position(day: 3, totalDays: 5, stageIndex: 0, stageCount: 2))
        XCTAssertEqual(day3.content, .impulse(text: "AImpuls 3", moment: .day, question: nil))
    }

    // MARK: - AC-25

    /// Verhalten: Ziel und "von selbst" sind im Typ vorgesehen, die Impuls-Uebersetzung erzeugt sie nie.
    func testGoalAndAutomaticAreDeclaredButNeverProduced() throws {
        let goal = DailyTask.Content.goal(text: "10 Minuten Meditation")
        XCTAssertEqual(goal, DailyTask.Content.goal(text: "10 Minuten Meditation"))
        XCTAssertNotEqual(goal, DailyTask.Content.impulse(text: "x", moment: .day, question: nil))
        XCTAssertNotEqual(DailyTask.Completion.automatic, DailyTask.Completion.manual)

        let c = challenge()
        let all = [task(c, today: 13), task(c, today: 17), task(c, today: 17, entries: [dayStart(17)], note: "n"),
                   task(c, today: 25)]
        XCTAssertEqual(all.compactMap { $0 }.count, 4)
        for t in all.compactMap({ $0 }) {
            XCTAssertEqual(t.completion, .manual)
            if case .goal = t.content { XCTFail("Ziel darf nie erzeugt werden") }
        }
    }

    // MARK: - AC-26

    /// Verhalten: Die Tagesaufgabe enthaelt keine eigenen Saetze, nur Texte aus der gespeicherten Challenge.
    func testDailyTaskCarriesOnlyDeliveryStrings() throws {
        let c = challenge()
        var allowed: Set<String> = [c.title, c.symbol, c.description ?? "", c.claude.itemId, "Heute achtsam"]
        if case .impulses(let list) = c.stages[0].content {
            for i in list { allowed.insert(i.text); if let q = i.question { allowed.insert(q) } }
        }
        func strings(_ value: Any) -> [String] {
            if let s = value as? String { return [s] }
            return Mirror(reflecting: value).children.flatMap { strings($0.value) }
        }
        let tasks = [task(c, today: 13), task(c, today: 17),
                     task(c, today: 17, entries: [dayStart(17)], note: "Heute achtsam"), task(c, today: 25)]
        XCTAssertEqual(tasks.compactMap { $0 }.count, 4)
        for t in tasks.compactMap({ $0 }) {
            let found = strings(t)
            XCTAssertFalse(found.isEmpty)
            for s in found { XCTAssertTrue(allowed.contains(s), "Fremder Text in der Tagesaufgabe: \"\(s)\"") }
        }
    }
}
