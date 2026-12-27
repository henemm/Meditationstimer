//
//  ChallengeTodayStateTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #155 (= #63 Runde 63-4): Anzeigelogik der Karte "Heute" im Tracker-Reiter.
//  Spec: DOCS/specs/features/feature-155-heute-karte.md (AC-1 bis AC-11).
//
//  Test-Schnittstelle (Spec, Changelog 2026-12-01): ChallengeTodayState.items(frames:entryDaysByItemId:notesByItemId:
//  today:calendar:locale:), ChallengeTodayState.startsOnText(startDay:calendar:locale:), ChallengeTodayItem.
//

import XCTest
@testable import Lean_Health_Timer

final class ChallengeTodayStateTests: XCTestCase {

    // MARK: - Rahmen

    private func makeCalendar(_ tz: String = "Europe/Berlin") -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: tz)!
        c.locale = Locale(identifier: "de_DE")
        return c
    }

    private let de = Locale(identifier: "de_DE")
    private let en = Locale(identifier: "en_US")

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0, tz: String = "Europe/Berlin") -> Date {
        let cal = makeCalendar(tz)
        return cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func impulses(_ count: Int = 7) -> [ClaudeChallenge.Impulse] {
        (1...count).map { n in
            ClaudeChallenge.Impulse(text: "Impuls \(n)", moment: n == 1 ? .day : .evening, question: nil)
        }
    }

    private func frame(id: String = "c1", title: String = "Testchallenge", start: String = "2026-11-14", days: Int = 7,
                       description: String? = nil, impulseList: [ClaudeChallenge.Impulse]? = nil,
                       stageDays: [Int]? = nil) -> ClaudeStoredChallenge {
        ClaudeStoredChallenge(title: title, symbol: "🌿", description: description, startDate: start, days: days,
                              impulses: impulseList ?? impulses(days),
                              claude: ClaudeOrigin(itemId: id, revision: 1, why: "", packageId: nil, packageName: nil,
                                                   deliveredAt: Date()),
                              stageDays: stageDays)
    }

    private func run(_ frames: [ClaudeStoredChallenge], entries: [String: Set<Date>] = [:],
                     notes: [String: [Date: String]] = [:], today: Date, tz: String = "Europe/Berlin",
                     locale: Locale? = nil) -> [ChallengeTodayItem] {
        ChallengeTodayState.items(frames: frames, entryDaysByItemId: entries, notesByItemId: notes, today: today,
                                  calendar: makeCalendar(tz), locale: locale ?? de)
    }

    private func hasButton(_ item: ChallengeTodayItem) -> Bool { item.phase == .running && !item.isDone }

    // MARK: - AC-1

    /// Verhalten: Vor dem Start zeigt die Karte "7 Tage", keinen Knopf, keinen Impuls, keine Punkte, aber die Beschreibung.
    func testBeforeStartIsUpcomingWithoutButton() throws {
        let items = run([frame(description: "Eine Woche.")], today: date(2026, 11, 13))
        let item = try XCTUnwrap(items.first)
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(item.phase, .upcoming)
        XCTAssertEqual(item.totalDays, 7)
        XCTAssertFalse(hasButton(item))
        XCTAssertNil(item.impulse)
        XCTAssertTrue(item.dots.isEmpty)
        XCTAssertEqual(item.description, "Eine Woche.")
        XCTAssertNotNil(item.startsOnText)
    }

    // MARK: - AC-2

    /// Verhalten: Laufend und heute offen zeigt Tag 4 von 7, Impuls 4 (Abend) und den Knopf.
    func testRunningOpenShowsDayImpulseAndButton() throws {
        let entries = ["c1": Set([date(2026, 11, 14), date(2026, 11, 16)])]
        let item = try XCTUnwrap(run([frame()], entries: entries, today: date(2026, 11, 17)).first)
        XCTAssertEqual(item.phase, .running)
        XCTAssertEqual(item.day, 4)
        XCTAssertEqual(item.totalDays, 7)
        XCTAssertEqual(item.impulse?.text, "Impuls 4")
        XCTAssertEqual(item.impulse?.moment, .evening)
        XCTAssertFalse(item.isDone)
        XCTAssertTrue(hasButton(item))
        XCTAssertNil(item.todayNote)
    }

    // MARK: - AC-3

    /// Verhalten: Heute erledigt mit Notiz zeigt die Notiz und keinen Knopf.
    func testRunningDoneShowsNote() throws {
        let today = date(2026, 11, 17)
        let note = "Vor allem beim Warten auf den Bus."
        let item = try XCTUnwrap(run([frame()], entries: ["c1": [date(2026, 11, 17)]],
                                     notes: ["c1": [date(2026, 11, 17): note]], today: today).first)
        XCTAssertTrue(item.isDone)
        XCTAssertFalse(hasButton(item))
        XCTAssertEqual(item.todayNote, note)
    }

    /// Verhalten: Heute erledigt ohne Notiz ist erledigt, die Notiz ist leer.
    func testRunningDoneWithoutNote() throws {
        let item = try XCTUnwrap(run([frame()], entries: ["c1": [date(2026, 11, 17)]], today: date(2026, 11, 17)).first)
        XCTAssertTrue(item.isDone)
        XCTAssertNil(item.todayNote)
    }

    /// Verhalten: Die Notiz eines anderen Tages erscheint heute nicht.
    func testNoteOfOtherDayIsNotShownToday() throws {
        let item = try XCTUnwrap(run([frame()], entries: ["c1": [date(2026, 11, 16)]],
                                     notes: ["c1": [date(2026, 11, 16): "Gestern"]], today: date(2026, 11, 17)).first)
        XCTAssertFalse(item.isDone)
        XCTAssertNil(item.todayNote)
    }

    // MARK: - AC-4

    /// Verhalten: Am letzten Tag läuft die Challenge noch (Tag 7 von 7).
    func testLastDayIsStillRunning() throws {
        let item = try XCTUnwrap(run([frame()], today: date(2026, 11, 20)).first)
        XCTAssertEqual(item.phase, .running)
        XCTAssertEqual(item.day, 7)
        XCTAssertEqual(item.totalDays, 7)
    }

    /// Verhalten: Am Tag nach dem letzten Tag steht der ruhige Abschluss ohne Knopf.
    func testDayAfterLastDayIsClosing() throws {
        let item = try XCTUnwrap(run([frame()], today: date(2026, 11, 21)).first)
        XCTAssertEqual(item.phase, .closing)
        XCTAssertEqual(item.totalDays, 7)
        XCTAssertFalse(hasButton(item))
        XCTAssertNil(item.impulse)
        XCTAssertTrue(item.dots.isEmpty)
    }

    // MARK: - #379 ruhiger Abschluss am letzten Tag

    private func days(_ list: [Int]) -> Set<Date> { Set(list.map { date(2026, 11, 13 + $0) }) }

    /// Verhalten (AC-1, AC-4): Letzter Tag erledigt, alle 7 Tage: Abschluss mit 7 von 7, ohne Knopf.
    func testLastDayDoneIsClosingWithAllDays() throws {
        let item = try XCTUnwrap(run([frame()], entries: ["c1": days([1, 2, 3, 4, 5, 6, 7])], today: date(2026, 11, 20)).first)
        XCTAssertEqual(item.phase, .closing)
        XCTAssertEqual(item.doneDays, 7)
        XCTAssertEqual(item.totalDays, 7)
        XCTAssertFalse(hasButton(item))
    }

    /// Verhalten (AC-2): Letzter Tag noch offen: weiter laufende Karte mit Knopf, kein Abschluss.
    func testLastDayOpenStaysRunningWithButton() throws {
        let item = try XCTUnwrap(run([frame()], entries: ["c1": days([1, 2, 3, 4, 5, 6])], today: date(2026, 11, 20)).first)
        XCTAssertEqual(item.phase, .running)
        XCTAssertTrue(hasButton(item))
    }

    /// Verhalten (AC-1, AC-5): Lücken: Abschluss zählt nur erledigte Tage (5 von 7).
    func testLastDayDoneWithGapsCountsOnlyDoneDays() throws {
        let item = try XCTUnwrap(run([frame()], entries: ["c1": days([1, 3, 4, 6, 7])], today: date(2026, 11, 20)).first)
        XCTAssertEqual(item.phase, .closing)
        XCTAssertEqual(item.doneDays, 5)
        XCTAssertEqual(item.totalDays, 7)
    }

    /// Verhalten (AC-3): Am Folgetag bleibt der Abschluss mit derselben Zahl.
    func testDayAfterLastDayKeepsDoneDays() throws {
        let item = try XCTUnwrap(run([frame()], entries: ["c1": days([1, 2, 3, 4, 5, 6, 7])], today: date(2026, 11, 21)).first)
        XCTAssertEqual(item.phase, .closing)
        XCTAssertEqual(item.doneDays, 7)
    }

    /// Verhalten (AC-3): Am zweiten Tag danach keine Karte, auch bei erledigtem Ende.
    func testSecondDayAfterEndHiddenEvenWhenAllDone() {
        XCTAssertTrue(run([frame()], entries: ["c1": days([1, 2, 3, 4, 5, 6, 7])], today: date(2026, 11, 22)).isEmpty)
    }

    /// Verhalten (AC-6): Ein laufender Tag mitten in der Challenge zeigt keinen Abschluss.
    func testMiddleDayDoneIsNotClosing() throws {
        let item = try XCTUnwrap(run([frame()], entries: ["c1": days([1, 2, 3])], today: date(2026, 11, 16)).first)
        XCTAssertEqual(item.phase, .running)
    }

    /// Verhalten: Ab dem zweiten Tag nach dem Ende gibt es keine Karte mehr.
    func testSecondDayAfterEndIsHidden() {
        XCTAssertTrue(run([frame()], today: date(2026, 11, 22)).isEmpty)
        XCTAssertTrue(run([frame()], today: date(2026, 12, 30)).isEmpty)
    }

    // MARK: - AC-5

    /// Verhalten: "Startet am Montag, 7. Dezember." auf Deutsch, auch für einen zweiten Starttag.
    func testStartsOnTextGerman() {
        let cal = makeCalendar()
        XCTAssertEqual(ChallengeTodayState.startsOnText(startDay: cal.startOfDay(for: date(2026, 12, 7)),
                                                        calendar: cal, locale: de), "Startet am Montag, 7. Dezember.")
        XCTAssertEqual(ChallengeTodayState.startsOnText(startDay: cal.startOfDay(for: date(2026, 12, 24)),
                                                        calendar: cal, locale: de), "Startet am Donnerstag, 24. Dezember.")
    }

    /// Verhalten: "Starts on Monday, December 7." auf Englisch.
    func testStartsOnTextEnglish() {
        let cal = makeCalendar()
        XCTAssertEqual(ChallengeTodayState.startsOnText(startDay: cal.startOfDay(for: date(2026, 12, 7)),
                                                        calendar: cal, locale: en), "Starts on Monday, December 7.")
    }

    // MARK: - AC-6

    /// Verhalten: Mehrere Challenges behalten die gespeicherte Reihenfolge.
    func testTwoChallengesKeepStoredOrder() {
        let items = run([frame(id: "a", title: "Erste"), frame(id: "b", title: "Zweite", start: "2026-11-20")],
                        today: date(2026, 11, 17))
        XCTAssertEqual(items.map(\.itemId), ["a", "b"])
        XCTAssertEqual(items.map(\.phase), [.running, .upcoming])
    }

    /// Verhalten: Beendete Challenges verschwinden, laufende bleiben.
    func testHiddenChallengesAreDropped() {
        let items = run([frame(id: "old", start: "2026-10-01"), frame(id: "now")], today: date(2026, 11, 17))
        XCTAssertEqual(items.map(\.itemId), ["now"])
    }

    /// Verhalten: Ohne Challenges oder nur beendete gibt es nichts anzuzeigen.
    func testNoChallengesGivesEmptyList() {
        XCTAssertTrue(run([], today: date(2026, 11, 17)).isEmpty)
        XCTAssertTrue(run([frame(start: "2026-10-01")], today: date(2026, 11, 17)).isEmpty)
    }

    // MARK: - AC-7

    /// Verhalten: Punkte grün, grau, grün, blau, grau, grau, grau bei offenem Heute.
    func testDotsColorsOpenToday() throws {
        let entries = ["c1": Set([date(2026, 11, 14), date(2026, 11, 16)])]
        let item = try XCTUnwrap(run([frame()], entries: entries, today: date(2026, 11, 17)).first)
        XCTAssertEqual(item.dots, [.done, .neutral, .done, .today, .neutral, .neutral, .neutral])
    }

    /// Verhalten: Nach dem Abschließen wird der heutige Punkt grün.
    func testDotsTodayDoneIsGreen() throws {
        let entries = ["c1": Set([date(2026, 11, 14), date(2026, 11, 16), date(2026, 11, 17)])]
        let item = try XCTUnwrap(run([frame()], entries: entries, today: date(2026, 11, 17)).first)
        XCTAssertEqual(item.dots, [.done, .neutral, .done, .done, .neutral, .neutral, .neutral])
    }

    /// Verhalten: Ein ausgelassener Tag ist grau wie ein künftiger, ohne eigene Markierung.
    func testSkippedDayIsNeutralGrey() throws {
        let entries = ["c1": Set([date(2026, 11, 14), date(2026, 11, 16)])]
        let item = try XCTUnwrap(run([frame()], entries: entries, today: date(2026, 11, 17)).first)
        XCTAssertEqual(item.dots[1], .neutral)
        XCTAssertEqual(item.dots[1], item.dots[5])
    }

    // MARK: - AC-8

    /// Verhalten: Ungültiges Startdatum ergibt keine Karte und keinen Absturz.
    func testInvalidStartDateIsHiddenNotCrash() {
        XCTAssertTrue(run([frame(start: "2026-02-30")], today: date(2026, 11, 17)).isEmpty)
        XCTAssertTrue(run([frame(start: "abc")], today: date(2026, 11, 17)).isEmpty)
    }

    /// Verhalten: Fehlt der Impuls eines Tages, bleiben Moment und Text weg, der Knopf bleibt.
    func testMissingImpulseKeepsButton() throws {
        let f = frame(impulseList: impulses(2))   // nur Impuls 1 und 2, Tag 4 hat keinen
        let item = try XCTUnwrap(run([f], today: date(2026, 11, 17)).first)
        XCTAssertEqual(item.phase, .running)
        XCTAssertNil(item.impulse)
        XCTAssertTrue(hasButton(item))
    }

    // MARK: - AC-9

    /// Verhalten: Der Tag wechselt um Mitternacht, nicht zur Tageszeit-Grenze (cutoffHour 18).
    func testDayChangesAtMidnightNotCutoffHour() throws {
        let entries = ["c1": Set([date(2026, 11, 16)])]
        let early = try XCTUnwrap(run([frame()], entries: entries, today: date(2026, 11, 17, 2, 0)).first)
        XCTAssertEqual(early.day, 4)
        let before = try XCTUnwrap(run([frame()], today: date(2026, 11, 16, 23, 59)).first)
        XCTAssertEqual(before.day, 3)
        let after = try XCTUnwrap(run([frame()], today: date(2026, 11, 17, 0, 1)).first)
        XCTAssertEqual(after.day, 4)
    }

    /// Verhalten: In anderen Zeitzonen bleibt der Starttag derselbe Kalendertag.
    func testStartDayStableInOtherTimeZones() throws {
        for tz in ["Pacific/Auckland", "America/Los_Angeles"] {
            let startNoon = date(2026, 11, 14, 12, 0, tz: tz)
            let first = try XCTUnwrap(run([frame()], today: startNoon, tz: tz).first, tz)
            XCTAssertEqual(first.phase, .running, tz)
            XCTAssertEqual(first.day, 1, tz)
            let dayBefore = try XCTUnwrap(run([frame()], today: date(2026, 11, 13, 23, 59, tz: tz), tz: tz).first, tz)
            XCTAssertEqual(dayBefore.phase, .upcoming, tz)
            XCTAssertEqual(dayBefore.startsOnText, "Startet am Samstag, 14. November.", tz)
        }
    }

    // MARK: - #175 S7 Stufen (AC-2, AC-6, AC-9)

    /// Dehnen einfuehren: 3, 4 und 7 Tage, Start 14.11.2026.
    private func dehnenFrame(kinds: [Int: ClaudeChallenge.Impulse.Kind] = [:]) -> ClaudeStoredChallenge {
        let list = (1...14).map { n in
            ClaudeChallenge.Impulse(text: "Impuls \(n)", moment: .day, question: nil, kind: kinds[n] ?? .impulse)
        }
        return frame(days: 14, impulseList: list, stageDays: [3, 4, 7])
    }

    /// Verhalten (AC-2): Am 5. Tag steht die Karte in Stufe 2 von 3, Tag 2 von 4.
    func testItemInStageTwoHasStagePosition() throws {
        let item = try XCTUnwrap(run([dehnenFrame()], today: date(2026, 11, 18)).first)
        XCTAssertEqual(item.phase, .running)
        XCTAssertEqual(item.day, 5)
        XCTAssertEqual(item.totalDays, 14)
        let p = try XCTUnwrap(item.stagePosition)
        XCTAssertEqual([p.stage, p.count, p.dayInStage, p.stageLength], [2, 3, 2, 4])
        XCTAssertEqual(item.impulse?.text, "Impuls 5")
    }

    /// Verhalten (AC-2): Nach dem letzten Tag der dritten Stufe schliesst die Karte wie bei einer Stufe
    /// (Abschluss am Tag danach, ohne Knopf und Stufe; danach keine Karte mehr).
    func testCardEndedAfterLastDayOfStageThree() throws {
        let lastDay = try XCTUnwrap(run([dehnenFrame()], today: date(2026, 11, 27)).first)
        XCTAssertEqual(lastDay.phase, .running)
        XCTAssertEqual(try XCTUnwrap(lastDay.stagePosition).stage, 3)
        let closing = try XCTUnwrap(run([dehnenFrame()], today: date(2026, 11, 28)).first)   // Start vor 14 Tagen
        XCTAssertEqual(closing.phase, .closing)
        XCTAssertEqual(closing.totalDays, 14)
        XCTAssertFalse(hasButton(closing))
        XCTAssertNil(closing.stagePosition)
        XCTAssertTrue(run([dehnenFrame()], today: date(2026, 11, 29)).isEmpty)
    }

    /// Verhalten (Entscheidung 6): Die Punkte zeigen nur die Tage der laufenden Stufe (Stufe 2: vier Punkte, zweiter ist heute).
    func testItemsDotsOnlyOfRunningStage() throws {
        let entries = ["c1": Set([date(2026, 11, 14), date(2026, 11, 17)])]   // Tag 1 (Stufe 1), Tag 4 (Stufe 2, Tag 1)
        let item = try XCTUnwrap(run([dehnenFrame()], entries: entries, today: date(2026, 11, 18)).first)
        XCTAssertEqual(item.dots, [.done, .today, .neutral, .neutral])
        let stageThree = try XCTUnwrap(run([dehnenFrame()], today: date(2026, 11, 25)).first)   // Tag 12
        XCTAssertEqual(stageThree.dots.count, 7)
    }

    /// Verhalten (Entscheidung 7): Vor dem Start zeigt die Karte die Gesamtdauer (14 Tage), keine Stufe.
    func testUpcomingShowsTotalDaysOfAllStages() throws {
        let item = try XCTUnwrap(run([dehnenFrame()], today: date(2026, 11, 13)).first)
        XCTAssertEqual(item.phase, .upcoming)
        XCTAssertEqual(item.totalDays, 14)
        XCTAssertNil(item.stagePosition)
    }

    /// Verhalten (AC-6): Eine einstufige Challenge hat keine Stufenposition und alle Punkte (Karte wie vorher).
    func testSingleStageItemHasNoStagePosition() throws {
        let item = try XCTUnwrap(run([frame()], today: date(2026, 11, 17)).first)
        XCTAssertNil(item.stagePosition)
        XCTAssertEqual(item.dots.count, 7)
    }

    /// Verhalten (AC-9): Ein Frage-Tag in Stufe 2 behaelt Frage, Notiz und Stufenposition.
    func testQuestionDayInLaterStageKeepsNoteAndStagePosition() throws {
        let note = "Der Spaziergang ohne Kopfhörer."
        let f = dehnenFrame(kinds: [5: .question])
        let today = date(2026, 11, 18)   // Tag 5
        let item = try XCTUnwrap(run([f], entries: ["c1": [today]], notes: ["c1": [today: note]], today: today).first)
        XCTAssertEqual(item.impulse?.kind, .question)
        let p = try XCTUnwrap(item.stagePosition)
        XCTAssertEqual([p.stage, p.count, p.dayInStage, p.stageLength], [2, 3, 2, 4])
        XCTAssertTrue(item.isDone)
        XCTAssertEqual(item.todayNote, note)
    }

    // MARK: - AC-10

    private static let newKeys: [String] = [
        "Heute", "Tag %lld von %lld", "%lld Tage", "Tagsüber", "Abends", "Abschließen", "Erledigt", "Tag %lld",
        "Notiz (freiwillig)", "Startet am %@.",
        "Die %lld Tage sind vorbei. Deine Notizen findest du an den einzelnen Tagen im Kalender."
    ]

    /// Verhalten: Alle neuen Texte haben Deutsch und Englisch, beide als translated.
    func testNewKeysHaveGermanAndEnglish() throws {
        let file = #filePath
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Localizable.xcstrings").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let strings = try XCTUnwrap(root["strings"] as? [String: Any])
        for key in Self.newKeys {
            guard let entry = strings[key] as? [String: Any],
                  let loc = entry["localizations"] as? [String: Any] else {
                XCTFail("Schlüssel fehlt oder ohne Übersetzungen: \(key)"); continue
            }
            for lang in ["de", "en"] {
                let unit = ((loc[lang] as? [String: Any])?["stringUnit"]) as? [String: Any]
                XCTAssertEqual(unit?["state"] as? String, "translated", "\(key) [\(lang)] nicht translated")
                XCTAssertFalse((unit?["value"] as? String ?? "").isEmpty, "\(key) [\(lang)] ohne Wert")
            }
        }
    }

    // MARK: - AC-11

    /// Verhalten: Die Karte kennt kein Thema und kein "Claude" als sichtbaren Text.
    func testCardSourcesAreGenericAndHaveNoOriginLabel() throws {
        let file = #filePath
        let base = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
        for name in ["ChallengeTodayCard.swift", "ChallengeCompleteSheet.swift"] {
            let url = base.appendingPathComponent("../Meditationstimer iOS/Tracker/\(name)").standardized
            guard let text = try? String(contentsOf: url, encoding: .utf8) else {
                XCTFail("Quelltext fehlt: Meditationstimer iOS/Tracker/\(name)"); continue
            }
            let literals = text.components(separatedBy: "\n").flatMap { line -> [String] in
                guard !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") else { return [] }
                let parts = line.components(separatedBy: "\"")
                return stride(from: 1, to: parts.count, by: 2).map { parts[$0] }
            }
            for banned in ["Handy", "Bewusst essen", "NoAlc", "Claude"] {
                XCTAssertFalse(literals.contains { $0.contains(banned) }, "\(name): Text-Literal mit \"\(banned)\"")
            }
        }
    }

    // MARK: - #213 S8 Ziel-Tage

    /// Verhalten (S8 AC-1): Ein Ziel-Tag liefert ein Item, das sich selbst fuellt (`answer == .auto`), mit Ziel und ohne Knopf-Zustand.
    func testGoalDayItemFillsItselfWithGoal() throws {
        let goal = ClaudeChallenge.Impulse.Goal(source: .meditation, minutes: 10, trackerId: nil, trackerName: nil)
        let list = (1...7).map { _ in
            ClaudeChallenge.Impulse(text: "", moment: .day, question: nil, kind: .goal, goal: goal)
        }
        let item = try XCTUnwrap(run([frame(impulseList: list)], today: date(2026, 11, 17)).first)
        XCTAssertEqual(item.phase, .running)
        XCTAssertEqual(item.answer, .auto)
        XCTAssertEqual(item.goal?.source, .meditation)
        XCTAssertEqual(item.goal?.minutes, 10)
        XCTAssertFalse(item.isDone, "ohne Quelle offen")
    }

    /// Verhalten (S8): Ein Impuls-Tag bleibt unveraendert ohne Ziel und ohne `.auto`.
    func testImpulseDayItemHasNoGoalAndIsNotAuto() throws {
        let item = try XCTUnwrap(run([frame()], today: date(2026, 11, 17)).first)
        XCTAssertNil(item.goal)
        XCTAssertNotEqual(item.answer, .auto)
    }
}
