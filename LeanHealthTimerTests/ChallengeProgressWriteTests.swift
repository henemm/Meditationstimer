//
//  ChallengeProgressWriteTests.swift
//  LeanHealthTimerTests
//
//  TDD RED fuer #63 Runde 63-3 (AC-13 bis AC-20): Schreib-Bruecke `ChallengeEntryWriter`.
//  API-Vertrag: siehe Kopf von ChallengeProgressTests.swift.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ChallengeProgressWriteTests: XCTestCase {

    private struct SaveFailure: Error {}

    private var container: ModelContainer!
    private var context: ModelContext!
    private var calendar: Calendar!
    private var diskURLs: [URL] = []

    private let itemId = "claude.challenge-abc123"
    private let start = "2026-11-14"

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
        container = nil
        context = nil
        for url in diskURLs {
            for suffix in ["", "-wal", "-shm"] {
                try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
            }
        }
        diskURLs = []
        calendar = nil
        super.tearDown()
    }

    // MARK: - Helfer

    private func at(_ d: Int, _ hour: Int = 10, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: d, hour: hour, minute: minute))!
    }

    private func dayStart(_ d: Int) -> Date { calendar.startOfDay(for: at(d)) }

    @discardableResult
    private func complete(_ writer: ChallengeEntryWriter, day: Int, today: Int, note: String? = nil,
                          title: String = "Achtsamkeit", symbol: String = "🧘", days: Int = 7,
                          decisions: ChallengeProgress.Decisions = ChallengeProgress.Decisions()) -> Bool {
        writer.complete(itemId: itemId, title: title, symbol: symbol, startDate: start, days: days,
                        decisions: decisions, day: at(day, 8), note: note, today: at(today), calendar: calendar)
    }

    private func trackers(_ ctx: ModelContext? = nil) throws -> [Tracker] {
        try (ctx ?? context).fetch(FetchDescriptor<Tracker>())
    }

    private func logs(_ ctx: ModelContext? = nil) throws -> [TrackerLog] {
        try (ctx ?? context).fetch(FetchDescriptor<TrackerLog>(sortBy: [SortDescriptor(\.timestamp)]))
    }

    // MARK: - AC-13

    /// Verhalten: Das erste Abschliessen legt den verknuepften Tracker und genau einen Eintrag mit Notiz an.
    func testFirstWriteCreatesTrackerAndLog() throws {
        let writer = ChallengeEntryWriter(context: context)
        XCTAssertNil(writer.tracker(itemId: itemId))

        XCTAssertTrue(complete(writer, day: 17, today: 17, note: "Heute achtsam"))

        let all = try trackers()
        XCTAssertEqual(all.count, 1)
        let t = try XCTUnwrap(all.first)
        XCTAssertEqual(t.challengeItemId, itemId)
        XCTAssertEqual(t.name, "Achtsamkeit")
        XCTAssertEqual(t.icon, "🧘")
        XCTAssertEqual(t.type, .good)
        if case .boolean = t.effectiveValueType {} else { XCTFail("Ja/Nein erwartet, war \(t.effectiveValueType)") }
        XCTAssertFalse(t.saveToHealthKit)
        XCTAssertFalse(t.showInCalendar)
        XCTAssertNil(t.dayAssignmentRaw)
        XCTAssertTrue(t.isActive)
        XCTAssertTrue(writer.tracker(itemId: itemId) === t || writer.tracker(itemId: itemId)?.id == t.id)

        let l = try logs()
        XCTAssertEqual(l.count, 1)
        XCTAssertEqual(l.first?.note, "Heute achtsam")
        XCTAssertEqual(l.first?.timestamp, at(17, 12, 0))
        XCTAssertEqual(l.first?.tracker?.id, t.id)
    }

    // MARK: - AC-14

    /// Verhalten: Ein vorhandener Challenge-Tracker wird wiederverwendet und bekommt Titel und Symbol nachgezogen;
    /// ein eigener Tracker mit gleichem Namen bleibt unberuehrt.
    func testExistingTrackerReusedAndNameUpdated() throws {
        let own = Tracker(name: "Achtsamkeit", icon: "🌱", type: .good, trackingMode: .yesNo)
        context.insert(own)
        let writer = ChallengeEntryWriter(context: context)

        XCTAssertTrue(complete(writer, day: 15, today: 16, title: "Achtsamkeit", symbol: "🧘"))
        XCTAssertTrue(complete(writer, day: 16, today: 16, title: "Achtsam leben", symbol: "🌿"))

        let all = try trackers()
        XCTAssertEqual(all.count, 2, "eigener Tracker plus ein Challenge-Tracker")
        let challenge = try XCTUnwrap(all.first { $0.challengeItemId == itemId })
        XCTAssertEqual(challenge.name, "Achtsam leben")
        XCTAssertEqual(challenge.icon, "🌿")
        XCTAssertEqual(try logs().count, 2)
        XCTAssertEqual(challenge.logs.count, 2)

        XCTAssertNil(own.challengeItemId)
        XCTAssertEqual(own.name, "Achtsamkeit")
        XCTAssertEqual(own.icon, "🌱")
        XCTAssertTrue(own.logs.isEmpty, "Eintraege gehen nie an den eigenen Tracker")
    }

    // MARK: - AC-15

    /// Verhalten: Abschliessen geht nur fuer heute und vergangene Tage im Zeitraum; Zukunft, vor Start und nach Ende werden abgelehnt.
    func testWriteRejectedOutsideRangeAndFuture() throws {
        let writer = ChallengeEntryWriter(context: context)

        XCTAssertFalse(complete(writer, day: 18, today: 17), "Zukunftstag")
        XCTAssertFalse(complete(writer, day: 13, today: 17), "vor Start")
        XCTAssertFalse(complete(writer, day: 21, today: 25), "nach lastDay")
        XCTAssertEqual(try trackers().count, 0, "kein Tracker bei Ablehnung")
        XCTAssertEqual(try logs().count, 0)

        XCTAssertTrue(complete(writer, day: 17, today: 17), "heute")
        XCTAssertTrue(complete(writer, day: 15, today: 17), "ausgelassener Tag nachtraeglich")
        XCTAssertTrue(complete(writer, day: 20, today: 25), "letzter Tag spaeter")
        XCTAssertEqual(try trackers().count, 1)
        XCTAssertEqual(try logs().count, 3)
    }

    // MARK: - AC-16

    /// Verhalten: Zweites Abschliessen desselben Tags ersetzt nur die Notiz; leere Notiz loescht sie.
    func testSecondCompletionReplacesNoteOnly() throws {
        let writer = ChallengeEntryWriter(context: context)
        XCTAssertTrue(complete(writer, day: 16, today: 17, note: "A"))
        let firstStamp = try XCTUnwrap(try logs().first).timestamp

        XCTAssertTrue(complete(writer, day: 16, today: 17, note: "B"))
        var l = try logs()
        XCTAssertEqual(l.count, 1)
        XCTAssertEqual(l.first?.note, "B")
        XCTAssertEqual(l.first?.timestamp, firstStamp)

        XCTAssertTrue(complete(writer, day: 16, today: 17, note: "   "))
        l = try logs()
        XCTAssertEqual(l.count, 1)
        XCTAssertNil(l.first?.note)
        XCTAssertEqual(l.first?.timestamp, firstStamp)
    }

    // MARK: - AC-17

    /// Verhalten: Notizen werden getrimmt, einzeilig gemacht, auf 300 Zeichen gekuerzt; leere werden nil.
    func testNoteNormalization() {
        XCTAssertEqual(ChallengeProgress.normalizedNote("  Text  "), "Text")
        XCTAssertEqual(ChallengeProgress.normalizedNote("Zeile eins\nZeile zwei"), "Zeile eins Zeile zwei")
        XCTAssertEqual(ChallengeProgress.normalizedNote("a\r\nb"), "a b")
        XCTAssertEqual(ChallengeProgress.normalizedNote("a\rb"), "a b")

        let long = String(repeating: "x", count: 350)
        XCTAssertEqual(ChallengeProgress.normalizedNote(long)?.count, 300)

        let fancy = String(repeating: "ä🧘", count: 200) // 400 Zeichen
        let cut = ChallengeProgress.normalizedNote(fancy)
        XCTAssertEqual(cut?.count, 300)
        XCTAssertEqual(cut, String(fancy.prefix(300)), "Umlaute und Emoji nicht zerrissen")

        XCTAssertNil(ChallengeProgress.normalizedNote("   \n "))
        XCTAssertNil(ChallengeProgress.normalizedNote(nil))
        XCTAssertNil(ChallengeProgress.normalizedNote(""))
    }

    // MARK: - AC-18

    /// Verhalten: Scheitert das Speichern, meldet die Bruecke false und im Kontext bleibt nichts zurueck.
    func testSaveFailureRollsBackAndReturnsFalse() throws {
        let writer = ChallengeEntryWriter(context: context, save: { _ in throw SaveFailure() })
        XCTAssertFalse(complete(writer, day: 17, today: 17, note: "x"))

        XCTAssertEqual(try trackers().count, 0)
        XCTAssertEqual(try logs().count, 0)
        XCTAssertFalse(context.hasChanges, "Rollback ist erfolgt")
    }

    // MARK: - AC-19

    /// Verhalten: Was die Bruecke schreibt, ergibt im Rechenkern erledigte und ausgelassene Tage.
    func testBridgeEntriesFeedProgress() throws {
        let writer = ChallengeEntryWriter(context: context)
        XCTAssertTrue(complete(writer, day: 14, today: 16))
        XCTAssertTrue(complete(writer, day: 16, today: 16))

        let tracker = try XCTUnwrap(writer.tracker(itemId: itemId))
        let entryDays = HabitStrip.entryDays(for: tracker, calendar: calendar)
        let p = try XCTUnwrap(ChallengeProgress.compute(startDate: start, days: 7, impulseCount: 7,
                                                        entryDays: entryDays, today: at(16), calendar: calendar))
        XCTAssertEqual(p.dayList, [
            .init(date: dayStart(14), status: .done),
            .init(date: dayStart(15), status: .skipped),
            .init(date: dayStart(16), status: .done),
        ])
    }

    // MARK: - AC-20

    /// Verhalten: Der Eintrag ueberlebt das Neuoeffnen eines echten Speichers und erscheint nicht in der sichtbaren Tracker-Liste.
    func testWriteSurvivesReopenOnDiskStore() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("challenge-write-\(UUID().uuidString).store")
        diskURLs.append(url)

        do {
            let disk = try TrackerStore.makeContainer(configuration: ModelConfiguration(url: url))
            let ctx = ModelContext(disk)
            let writer = ChallengeEntryWriter(context: ctx)
            XCTAssertTrue(complete(writer, day: 17, today: 17, note: "Bleibt"))
        }

        let reopened = try TrackerStore.makeContainer(configuration: ModelConfiguration(url: url))
        let ctx = ModelContext(reopened)
        let ts = try trackers(ctx)
        XCTAssertEqual(ts.count, 1)
        XCTAssertEqual(ts.first?.challengeItemId, itemId)
        let ls = try logs(ctx)
        XCTAssertEqual(ls.count, 1)
        XCTAssertEqual(ls.first?.note, "Bleibt")
        XCTAssertEqual(ls.first?.timestamp, at(17, 12, 0))

        let visible = try ctx.fetch(FetchDescriptor<Tracker>(predicate: ChallengeTrackerFilter.visible))
        XCTAssertTrue(visible.isEmpty, "Challenge-Tracker ist in der Liste unsichtbar")
    }

    // MARK: - #170 AC-8: Frage-Karte, Fehlerfall behält den Text

    /// Verhalten: Scheitert das Speichern, behält die Karte den getippten Text und bleibt offen;
    /// gelingt es, wird das Feld geleert und der Tag ist erledigt.
    /// Signatur: ChallengeTodayState.submitInlineNote(_ text: String, write: (String) -> Bool) -> (clearField: Bool, done: Bool)
    func testInlineNoteKeptWhenWriteFails() throws {
        let failing = ChallengeEntryWriter(context: context, save: { _ in throw SaveFailure() })
        let failed = ChallengeTodayState.submitInlineNote("Mein Spaziergang") { note in
            failing.complete(itemId: self.itemId, title: "Achtsamkeit", symbol: "🧘", startDate: self.start, days: 7,
                             day: self.at(17, 8), note: note, today: self.at(17), calendar: self.calendar)
        }
        XCTAssertFalse(failed.clearField, "Text muss im Feld bleiben")
        XCTAssertFalse(failed.done, "Karte darf nicht erledigt zeigen")
        XCTAssertEqual(try logs().count, 0)

        let working = ChallengeEntryWriter(context: context)
        let ok = ChallengeTodayState.submitInlineNote("Mein Spaziergang") { note in
            working.complete(itemId: self.itemId, title: "Achtsamkeit", symbol: "🧘", startDate: self.start, days: 7,
                             day: self.at(17, 8), note: note, today: self.at(17), calendar: self.calendar)
        }
        XCTAssertTrue(ok.clearField)
        XCTAssertTrue(ok.done)
        XCTAssertEqual(try logs().first?.note, "Mein Spaziergang")
    }
}
