//
//  ClaudeTrackerWirkungTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #233 (S12 Schnitt 1, Epic #160), AC-G17 / Entscheidung E6: `joker`, `dayStartHour` und `fulfilled.rule entered`
//  wirken im VERHALTEN (nicht nur im Annehmen). Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md.
//
//  Kein App-Code noetig: Die Lieferung geht ueber den echten Annahme-Weg (ClaudeDelivery.read -> ClaudeStore.apply ->
//  ClaudeTrackerGateway), danach rechnet der Streak-/Tageskern der App. Diese Tests koennen schon gruen starten; das ist
//  dann der Befund ("Wirkung belegt, kein Fehler"), nichts ist kuenstlich rot gemacht.
//
//  Feste Daten (Dezember 2026, Europe/Berlin), keine Uhr, ausser beim Streak: `StreakCalculator` rechnet ab `Date()`,
//  deshalb haengen dort die Eintraege an den letzten Tagen (jeweils 12 Uhr).
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ClaudeTrackerWirkungTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        container = try CardTestSupport.makeContainer()
        context = ModelContext(container)
    }

    override func tearDown() async throws {
        context = nil
        container = nil
        try await super.tearDown()
    }

    // MARK: - Annahme ueber den echten Weg

    /// Paar aus dem Vertrag (Dienst-Eingabe und -Lieferung): `delivery` ist die Grundfassung, `variants[].delivery` die
    /// Lieferungen, die der Dienst fuer die einzelnen Angaben erzeugt (AC-G-17). Gelesen wie in `ReminderItemIdTests`.
    private static let pair = "vertrag/zusatz-s6-bestand-stufen.json"

    /// `delivery` (variant nil) oder `variants[name].delivery` des Paares.
    private func pairDelivery(variant: String?) throws -> [String: Any] {
        let root = try S10.root(Self.pair)
        guard let variant else { return try S10.deliveryJSON(Self.pair) }
        let variants = try XCTUnwrap(root["variants"] as? [[String: Any]], "\(Self.pair): variants fehlt")
        let v = try XCTUnwrap(variants.first { $0["name"] as? String == variant }, "\(Self.pair): Variante \(variant) fehlt")
        return try XCTUnwrap(v["delivery"] as? [String: Any], "\(Self.pair): \(variant).delivery fehlt")
    }

    /// Erster Eintrag der Lieferung (Rohform), um erwartete Werte aus der Datei selbst zu lesen.
    private func pairItem(variant: String?) throws -> [String: Any] {
        try XCTUnwrap((try pairDelivery(variant: variant)["items"] as? [[String: Any]])?.first)
    }

    /// Nimmt die Lieferung des Paares (Grundfassung oder Variante) ueber den echten Weg an; je Aufruf neue deliveryId und
    /// itemId, sonst unveraendert. Liefert den Tracker.
    private func pairTracker(variant: String?, itemId: String) throws -> Tracker {
        var raw = try pairDelivery(variant: variant)
        raw["deliveryId"] = UUID().uuidString.lowercased()
        var items = try XCTUnwrap(raw["items"] as? [[String: Any]])
        items[0]["itemId"] = itemId
        raw["items"] = items
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        let suite = "ClaudeTrackerWirkungTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }
        let result = ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: Date(timeIntervalSince1970: 1_800_000_000),
                                       center: NotificationCenter(), trackerGateway: ClaudeTrackerGateway(context: context))
        XCTAssertEqual(result, .applied, "\(Self.pair) (\(variant ?? "delivery")) muss angenommen werden")
        let all = try context.fetch(FetchDescriptor<Tracker>())
        return try XCTUnwrap(all.first { $0.claudeOrigin?.itemId == itemId }, "Tracker \(itemId) fehlt")
    }

    // MARK: - joker

    /// Verhalten (AC-G17): Gleiche Eintraege, anderer Streak. Lieferungen: Grundfassung und Variante `mit-joker` des Paares
    /// `zusatz-s6-bestand-stufen` (Joker alle 7 Tage, hoechstens 3). Sieben Tage Erfolg, gestern "Gnade" (Unruhig), heute Erfolg:
    /// Ohne `joker` reisst die Serie an der Gnade-Stufe (Streak 1 heute). Mit `joker` heilt der nach sieben Erfolgstagen
    /// verdiente Joker die Gnade-Stufe (Streak 9). Der gelieferte `joker` kommt am Tracker an.
    func testJokerAendertStreakBeiGleichenEintraegen() throws {
        let ohne = try pairTracker(variant: nil, itemId: "claude.wirkung-ohne-joker")
        let mit = try pairTracker(variant: "mit-joker", itemId: "claude.wirkung-mit-joker")
        let joker = try XCTUnwrap(try pairItem(variant: "mit-joker")["joker"] as? [String: Int], "Variante mit-joker ohne joker")
        XCTAssertNil(ohne.rewardConfig, "Ohne gelieferten joker darf der Tracker keinen haben")
        let config = try XCTUnwrap(mit.rewardConfig, "Der gelieferte joker kommt nicht am Tracker an")
        XCTAssertEqual(config.earnEveryDays, joker["earnEveryDays"])
        XCTAssertEqual(config.maxOnHand, joker["maxOnHand"])
        XCTAssertEqual(config.earnEveryDays, 7, "Die Eintraege unten sind auf sieben Tage je Joker gebaut")

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        func noon(_ daysAgo: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: today)!
            return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day)!
        }
        let entries: [(daysAgo: Int, level: Int)] = (2...8).map { ($0, 0) } + [(1, 1), (0, 0)]   // 0 = Erfolg, 1 = Gnade
        func streak(_ t: Tracker) -> Int {
            let logs = entries.map { TrackerLog(timestamp: noon($0.daysAgo), value: $0.level, tracker: t) }
            return StreakCalculator(calendar: calendar).calculate(
                logs: logs, valueType: t.effectiveValueType, successCondition: t.effectiveSuccessCondition,
                dayAssignment: t.effectiveDayAssignment, rewardConfig: t.rewardConfig).currentStreak
        }
        XCTAssertEqual(streak(ohne), 1, "Ohne joker reisst die Serie an der Gnade-Stufe")
        XCTAssertEqual(streak(mit), 9, "Mit joker heilt ein verdienter Joker die Gnade-Stufe")
    }

    // MARK: - Stufenwirkung und Joker-Vorrat (#229 Runde 3, AC-2 und AC-4)

    /// Serie des Trackers aus einer Stufenfolge, aeltester Eintrag zuerst, letzter Eintrag heute, jeweils 12 Uhr.
    private func streak(_ t: Tracker, levels: [Int]) -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let logs = levels.enumerated().map { index, level -> TrackerLog in
            let day = calendar.date(byAdding: .day, value: index - (levels.count - 1), to: today)!
            return TrackerLog(timestamp: calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day)!, value: level, tracker: t)
        }
        return StreakCalculator(calendar: calendar).calculate(
            logs: logs, valueType: t.effectiveValueType, successCondition: t.effectiveSuccessCondition,
            dayAssignment: t.effectiveDayAssignment, rewardConfig: t.rewardConfig).currentStreak
    }

    /// Verhalten (AC-2): Drei Lieferungen, die sich nur in der Wirkung der mittleren Stufe unterscheiden, dieselben Eintraege
    /// (Erfolg, mittlere, siebenmal Erfolg, mittlere), drei verschiedene Serien: "braucht Gnade" 8 (die erste mittlere reisst,
    /// die zweite heilt der Joker), "Erfolg" 10, "bricht" 0.
    func testWirkungDerMittlerenStufeAendertDieSerie() throws {
        let m = 1, s = 0
        let folge = [s, m] + Array(repeating: s, count: 7) + [m]
        let erwartet = [("mit-joker", "needsGrace", 8), ("mit-joker-mittlere-erfolg", "success", 10), ("mit-joker-mittlere-bricht", "breaksStreak", 0)]
        for (variante, wirkung, serie) in erwartet {
            let levels = try XCTUnwrap(try pairItem(variant: variante)["levels"] as? [[String: Any]])
            XCTAssertEqual(levels[m]["effect"] as? String, wirkung, "\(variante): Wirkung der mittleren Stufe in der Lieferung")
            let t = try pairTracker(variant: variante, itemId: "claude.wirkung-stufe-\(variante)")
            XCTAssertEqual(streak(t, levels: folge), serie, "\(variante): Serie")
        }
    }

    /// Verhalten (AC-4): Zwei Lieferungen, die sich nur im Joker-Vorrat unterscheiden (3 gegen 1). Vierzehn Erfolgstage
    /// verdienen zwei Joker; von zwei Gnade-Tagen danach heilt Vorrat 3 beide (Serie 16), Vorrat 1 nur einen (Serie 0).
    func testJokerVorratBegrenztDasHeilen() throws {
        let folge = Array(repeating: 0, count: 14) + [1, 1]
        for (variante, vorrat, serie) in [("mit-joker", 3, 16), ("mit-joker-vorrat-eins", 1, 0)] {
            let joker = try XCTUnwrap(try pairItem(variant: variante)["joker"] as? [String: Int], "\(variante) ohne joker")
            XCTAssertEqual(joker["maxOnHand"], vorrat, "\(variante): Vorrat in der Lieferung")
            let t = try pairTracker(variant: variante, itemId: "claude.wirkung-vorrat-\(variante)")
            XCTAssertEqual(streak(t, levels: folge), serie, "\(variante): Serie")
        }
    }

    /// Verhalten (Runde 7, tracker.joker.earnEveryDays): Gleiche Eintraege wie oben, anderer Streak je nach Abstand, in dem ein Joker
    /// verdient wird. Variante `mit-joker` (alle 7 Tage) heilt die Gnade-Stufe nach sieben Erfolgstagen (Streak 9); die Variante
    /// `joker-alle-14-tage` (Paar `zusatz-s6-bestand-stufen`, `base` mit-joker, change.path joker.earnEveryDays, Wert 14) hat den Joker
    /// nach sieben Tagen noch nicht verdient, die Serie reisst an der Gnade-Stufe (Streak 1). Die Ablehnung von 0 und 31 belegen die
    /// Diensttests in `server/test/abdeckung-runde7.test.ts`.
    func testJokerEarnEveryDaysAendertDenStreakBeiGleichenEintraegen() throws {
        let sieben = try pairTracker(variant: "mit-joker", itemId: "claude.wirkung-joker-sieben")
        let vierzehn = try pairTracker(variant: "joker-alle-14-tage", itemId: "claude.wirkung-joker-vierzehn")
        let joker = try XCTUnwrap(try pairItem(variant: "joker-alle-14-tage")["joker"] as? [String: Int], "Variante ohne joker")
        XCTAssertEqual(joker["earnEveryDays"], 14, "Paar: Variante joker-alle-14-tage ohne earnEveryDays 14")
        XCTAssertEqual(try XCTUnwrap(sieben.rewardConfig).earnEveryDays, 7)
        XCTAssertEqual(try XCTUnwrap(vierzehn.rewardConfig, "Der gelieferte joker kommt nicht am Tracker an").earnEveryDays, 14)
        XCTAssertEqual(try XCTUnwrap(vierzehn.rewardConfig).maxOnHand, try XCTUnwrap(sieben.rewardConfig).maxOnHand,
                       "nur earnEveryDays darf sich unterscheiden")

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        func noon(_ daysAgo: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: today)!
            return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day)!
        }
        let entries: [(daysAgo: Int, level: Int)] = (2...8).map { ($0, 0) } + [(1, 1), (0, 0)]   // 0 = Erfolg, 1 = Gnade
        func streak(_ t: Tracker) -> Int {
            let logs = entries.map { TrackerLog(timestamp: noon($0.daysAgo), value: $0.level, tracker: t) }
            return StreakCalculator(calendar: calendar).calculate(
                logs: logs, valueType: t.effectiveValueType, successCondition: t.effectiveSuccessCondition,
                dayAssignment: t.effectiveDayAssignment, rewardConfig: t.rewardConfig).currentStreak
        }
        XCTAssertEqual(streak(sieben), 9, "alle 7 Tage: der verdiente Joker heilt die Gnade-Stufe")
        XCTAssertEqual(streak(vierzehn), 1, "alle 14 Tage: nach sieben Tagen noch kein Joker, die Serie reisst")
    }

    // MARK: - dayStartHour

    /// Verhalten (AC-G17): Lieferungen: Grundfassung und Variante `tagesstart-vier` des Paares `zusatz-s6-bestand-stufen`.
    /// Derselbe Zeitstempel (3. Dezember 2026, 03:30) gehoert mit `dayStartHour` 4 noch zum Vortag (2.), ohne `dayStartHour`
    /// zum 3.; ein Eintrag um 04:30 gehoert mit `dayStartHour` 4 zum 3.
    func testDayStartHourVerschiebtDenTag() throws {
        let ohne = try pairTracker(variant: nil, itemId: "claude.wirkung-ohne-tagesgrenze")
        let mit = try pairTracker(variant: "tagesstart-vier", itemId: "claude.wirkung-mit-tagesgrenze")
        let hour = try XCTUnwrap(try pairItem(variant: "tagesstart-vier")["dayStartHour"] as? Int, "Variante ohne dayStartHour")
        XCTAssertEqual(hour, 4, "Die Zeitpunkte unten sind auf dayStartHour 4 gebaut")
        XCTAssertNil(try pairItem(variant: nil)["dayStartHour"], "Die Grundfassung hat keinen dayStartHour")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        func at(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
        }
        let second = calendar.startOfDay(for: at(2, 12, 0)), third = calendar.startOfDay(for: at(3, 12, 0))

        XCTAssertEqual(ohne.effectiveDayAssignment.assignedDay(for: at(3, 3, 30), calendar: calendar), third,
                       "Ohne dayStartHour zaehlt 03:30 zum selben Kalendertag")
        XCTAssertEqual(mit.effectiveDayAssignment.assignedDay(for: at(3, 3, 30), calendar: calendar), second,
                       "Mit dayStartHour 4 gehoert 03:30 noch zum Vortag")
        XCTAssertEqual(mit.effectiveDayAssignment.assignedDay(for: at(3, 4, 30), calendar: calendar), third,
                       "Mit dayStartHour 4 beginnt der neue Tag um 4 Uhr")
    }

    // MARK: - fulfilled.rule entered

    /// Verhalten (AC-G17): Die Erfuellt-Regel `entered` wirkt wie eine fehlende Regel (Vorgabe: jeder Eintrag zaehlt). Gleiche
    /// Eintraege (Skalenwert 1 an zwei Tagen, Wochenrhythmus 3) ergeben mit `entered` und ohne `fulfilled` dieselbe Woche.
    func testEnteredGleichFehlendeFulfilledRegel() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        calendar.firstWeekday = 2
        func at(_ day: Int, _ hour: Int = 10) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
        }
        let t = try CardTestSupport.applyExample("tracker-dehnen-zweimal-die-woche.json", context: context)
        for d in [7, 8] { context.insert(TrackerLog(timestamp: at(d), value: 1, note: nil, tracker: t)) }
        try context.save()

        func setFulfilled(_ fulfilled: [String: Any]?) throws {
            let origin = try XCTUnwrap(t.claudeOrigin)
            var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(origin)) as? [String: Any])
            var card = try XCTUnwrap(json["card"] as? [String: Any])
            card["rhythm"] = ["unit": "week", "times": 3]
            if let fulfilled { card["fulfilled"] = fulfilled } else { card.removeValue(forKey: "fulfilled") }
            json["card"] = card
            t.claudeOrigin = try JSONDecoder().decode(ClaudeOrigin.self, from: JSONSerialization.data(withJSONObject: json))
        }
        func week() throws -> WeekRhythm.Progress {
            let item = try XCTUnwrap(ChallengeTodayState.cardItems(trackers: [t], today: at(9, 20), calendar: calendar).first)
            return try XCTUnwrap(item.week)
        }

        try setFulfilled(["rule": "entered"])
        let entered = try week()
        try setFulfilled(nil)
        let fehlend = try week()
        XCTAssertEqual(entered.done, 2, "Zwei Eintraege mit Skalenwert 1 zaehlen mit entered")
        XCTAssertEqual(fehlend.done, entered.done, "entered und fehlende Regel zaehlen gleich viele Tage")
        XCTAssertEqual(fehlend.marks, entered.marks, "entered und fehlende Regel setzen dieselben Tagespunkte")
        XCTAssertEqual(fehlend.reached, entered.reached)
    }

    // MARK: - type

    /// Verhalten (AC-G17): Der Typ kommt aus der Lieferung. Zwei Lieferungen, die sich nur im `type` unterscheiden
    /// (Grundfassung `good` und Variante `typ-saboteur` des Paares `zusatz-s6-bestand-stufen`; Modus `levels` ist fuer beide
    /// Typen erlaubt), ergeben zwei Tracker mit verschiedenem Typ.
    func testTypWirdAusDerLieferungUebernommen() throws {
        XCTAssertEqual(try pairItem(variant: nil)["type"] as? String, "good", "Grundfassung des Paares")
        XCTAssertEqual(try pairItem(variant: "typ-saboteur")["type"] as? String, "saboteur", "Variante typ-saboteur")
        let gut = try pairTracker(variant: nil, itemId: "claude.wirkung-typ-good")
        let saboteur = try pairTracker(variant: "typ-saboteur", itemId: "claude.wirkung-typ-saboteur")
        XCTAssertEqual(gut.type, .good, "Der gelieferte Typ good kommt nicht am Tracker an")
        XCTAssertEqual(saboteur.type, .saboteur, "Der gelieferte Typ saboteur kommt nicht am Tracker an")
        XCTAssertNotEqual(gut.type, saboteur.type, "Zwei Lieferungen, nur der Typ verschieden: die Tracker muessen sich im Typ unterscheiden")
    }

    // MARK: - package

    /// Verhalten (AC-G17, Tabelle `package`): Tracker und Challenge-Karte mit gleichem Paketnamen werden mit einer
    /// Ruecknahme per Paket gemeinsam zurueckgenommen: die Karte (Rahmen) ist weg und die Herkunft des Trackers geloest.
    func testPaketRuecknahmeNimmtKarteUndTrackerZurueck() throws {
        let suite = "ClaudeTrackerWirkungTests.paket.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }
        let gateway = ClaudeTrackerGateway(context: context)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        func deliver(_ id: String, items: [[String: Any]], package: Bool) throws -> ClaudeApplyResult {
            var raw: [String: Any] = ["format": "hhhaven.delivery/1", "deliveryId": id, "source": "claude",
                                      "createdAt": "2026-11-13T10:15:00Z", "why": "Weil es passt.", "items": items]
            if package { raw["package"] = ["packageId": "claude.paket-wirkung", "name": "Wirkung-Paket"] }
            let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
            return ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: now, center: NotificationCenter(),
                                     trackerGateway: gateway)
        }
        let challenge: [String: Any] = [
            "kind": "challenge", "itemId": "claude.paket-karte-aaaaaa", "revision": 1, "title": "Paketkarte", "symbol": "🍎",
            "startDate": "2026-11-14",
            "stages": [["days": 2, "content": ["type": "impulses", "impulses": [
                ["text": "Tag 1", "moment": "day"], ["text": "Tag 2", "moment": "day"]]]]]]
        let tracker: [String: Any] = [
            "kind": "tracker", "itemId": "claude.paket-tracker-aaaaaa", "revision": 1, "name": "Wasser", "symbol": "💧",
            "type": "good", "mode": "counter", "dailyGoal": 6]

        XCTAssertEqual(try deliver("paket-1", items: [challenge, tracker], package: true), .applied)
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).count, 1, "Die Karte des Pakets liegt vor der Ruecknahme vor")
        let before = try XCTUnwrap(try context.fetch(FetchDescriptor<Tracker>()).first)
        XCTAssertEqual(before.claudeOrigin?.packageId, "claude.paket-wirkung")

        let result = try deliver("paket-2", items: [["kind": "withdrawal", "packageId": "claude.paket-wirkung"]], package: false)
        XCTAssertEqual(result, .applied)
        XCTAssertTrue(ClaudeStore.loadChallenges(from: defaults).isEmpty, "Die Karte des Pakets ist nach der Ruecknahme weg")
        let after = try XCTUnwrap(try context.fetch(FetchDescriptor<Tracker>()).first)
        XCTAssertNil(after.claudeOrigin, "Die Herkunft des Trackers ist nach der Ruecknahme per Paket geloest")
    }
}
