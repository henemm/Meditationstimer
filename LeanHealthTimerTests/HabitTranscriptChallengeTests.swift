//
//  HabitTranscriptChallengeTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #267 (S13e, Epic #160), Durchgang D3: Die Abschrift der App traegt Stufenplaene (`challenges`) und den Vermerk bei
//  Kuerzung (`shortened`). Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-1, AC-2, AC-10 bis AC-12, AC-16,
//  AC-18, AC-19). Schnittstelle: DOCS/context/feat-267-schnittstelle-d3.md (festgelegt, noch nicht im App-Code):
//    HabitTranscript.challenges(_:trackers:minutes:now:calendar:) -> [[String: Any]]
//    HabitTranscript.reportable(_:now:calendar:) -> [ClaudeStoredChallenge]
//    HabitTranscript.items(_:plans:now:calendar:window:)
//    TranscriptBuilder.build(... trackers:challenges:minutes:withoutHabits:calendar:now:)
//
//  Feste Uhr, Kalender Europe/Berlin (Wochenbeginn Montag). Die Beispieldateien habits-stufenplaene.json und habits-gekuerzt.json
//  sind von Hand geschrieben (nicht aus der App erzeugt) und werden hier als JSON verglichen.
//  Die Paare impulse, question und goal liest HabitTranscriptTests.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class HabitTranscriptChallengeTests: XCTestCase {

    private typealias S = TranscriptTestSupport
    private typealias Json = PlanJson

    private let jetzt = "2026-12-09T20:00:00+01:00"
    private let keineSerien = TranscriptStreaks(meditation: .init(current: 0, longest: 0), workout: .init(current: 0, longest: 0))

    private var container: ModelContainer!
    private var context: ModelContext!
    private var defaults: UserDefaults!
    private var gateway: ClaudeTrackerGateway!
    private var zaehler = 0

    override func setUp() async throws {
        try await super.setUp()
        try neueUmgebung()
    }

    private func neueUmgebung() throws {
        container = try CardTestSupport.makeContainer()
        context = ModelContext(container)
        let suite = "HabitTranscriptChallengeTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }
        gateway = ClaudeTrackerGateway(context: context)
    }

    // MARK: - Helfer

    private func date(_ text: String) -> Date { S.date(text) }
    private func alleTracker() -> [Tracker] { (try? context.fetch(FetchDescriptor<Tracker>())) ?? [] }
    private func wurzel(_ d: Data) throws -> Json { try XCTUnwrap(try JSONSerialization.jsonObject(with: d) as? Json) }
    private func gut(_ id: String = "claude.gut", start: String = "2026-12-05") -> ClaudeStoredChallenge {
        S.plan(id, title: "Gute \(id)", start: start, stages: [.impulses(["Eins", "Zwei", "Drei"])])
    }

    @discardableResult
    private func eigener(_ name: String, icon: String = "💧", mode: TrackingMode = .yesNo, id: UUID = UUID(), order: Int = 0) -> Tracker {
        let t = Tracker(id: id, name: name, icon: icon, type: .good, trackingMode: mode, displayOrder: order)
        context.insert(t)
        return t
    }

    private func logge(_ t: Tracker, _ at: String, value: Int? = nil) {
        _ = TrackerManager.shared.logEntry(for: t, value: value, note: nil, trigger: nil, location: nil, timestamp: date(at), in: context)
    }

    private func roh(_ t: Tracker, _ at: Date, value: Int?, note: String?) {
        let log = TrackerLog(timestamp: at, value: value, note: note, tracker: t)
        context.insert(log)
        t.logs.append(log)
    }

    private func nimmAn(_ items: [Json]) throws {
        zaehler += 1
        let raw: Json = ["format": "hhhaven.delivery/2", "deliveryId": String(format: "00000000-0000-4000-8000-%012d", 9000 + zaehler),
                         "source": "claude", "createdAt": "2026-12-05T09:00:00Z", "why": "Plan-Probe", "items": items]
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        let result = ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: date("2026-12-05T10:00:00Z"),
                                       center: NotificationCenter(), trackerGateway: gateway)
        XCTAssertTrue(result == .applied || result == .noEffect, "Lieferung wird nicht angenommen: \(result)")
    }

    private func karte(_ id: String, _ name: String) -> Json {
        ["kind": "tracker", "itemId": id, "revision": 1, "name": name, "symbol": "😴", "type": "good",
         "text": "Wie erholt bist du aufgewacht?", "answer": ["type": "scale", "note": true] as Json,
         "fulfilled": ["rule": "entered"] as Json]
    }

    private func tracker(_ itemId: String) throws -> Tracker {
        try XCTUnwrap(alleTracker().first { $0.claudeOrigin?.itemId == itemId }, "Gewohnheit \(itemId) fehlt")
    }

    private func challenges(_ plaene: [ClaudeStoredChallenge], minutes: HabitSourceLoader.Minutes? = nil, trackers: [Tracker]? = nil,
                            now: String? = nil, calendar: Calendar = S.berlin) -> [Json] {
        HabitTranscript.challenges(plaene, trackers: trackers ?? alleTracker(), minutes: minutes, now: date(now ?? jetzt), calendar: calendar)
    }

    private func baue(trackers: [Tracker]?, plaene: [ClaudeStoredChallenge]?, minutes: HabitSourceLoader.Minutes? = nil,
                      withoutHabits: Bool = false, diary: [SessionDiaryEntry] = [], now: String? = nil, calendar: Calendar = S.berlin,
                      sets: [WorkoutSet] = []) -> Data {
        TranscriptBuilder.build(sets: sets, presets: [], claudeExercises: [], log: [], diary: diary, streaks: keineSerien,
                                trackers: trackers, challenges: plaene, minutes: minutes, withoutHabits: withoutHabits,
                                calendar: calendar, now: date(now ?? jetzt))
    }

    private func ids(_ liste: [Json]) -> [String] { liste.compactMap { $0["id"] as? String } }
    private func tage(_ e: Json) -> [Json] { ((e["progress"] as? Json)?["days"] as? [Json]) ?? [] }
    private func summen(_ e: Json) -> [Json]? { (e["progress"] as? Json)?["goals"] as? [Json] }

    private func eintrag(_ liste: [Json], _ id: String, file: StaticString = #filePath, line: UInt = #line) -> Json {
        guard let e = liste.first(where: { $0["id"] as? String == id }) else {
            XCTFail("Plan \(id) fehlt, vorhanden: \(ids(liste))", file: file, line: line)
            return [:]
        }
        return e
    }

    // MARK: - AC-1, AC-2: Tage, Status, Notizen

    /// Verhalten (AC-1): Ein Plan mit einer Stufe zeigt je vergangenem Tag Status und Notiz: erledigt mit Notiz, ausgelassen ohne
    /// Notiz, heute erledigt mit Notiz; Aufbau Feld fuer Feld wie im Vertrag (ohne `why`, `extendedBy` 0, nie `made_up`).
    func testTageStatusUndNotizenAusDenAntworten() throws {
        let impulse: [ClaudeChallenge.Impulse] = [
            S.impulse("Tag 1: Spuer deine Fuesse."), S.impulse("Tag 2: Zaehle Schritte."),
            S.impulse("Tag 3: Geh langsamer.", question: "Was hat dich ueberrascht?"), S.impulse("Tag 4: Such Baeume."),
            S.impulse("Tag 5: Bleib stehen.")]
        let plan = S.plan("claude.gehen", title: "Achtsam gehen", symbol: "🚶", description: "Fuenf Tage.", start: "2026-12-07",
                          stages: [S.Stage(impulses: impulse)])
        S.antworte(plan, at: date("2026-12-07T18:00:00+01:00"), note: "Auf dem Weg zum Baecker.", context: context)
        S.antworte(plan, at: date("2026-12-09T19:00:00+01:00"), note: "Die Fuesse waren kalt.", context: context)
        let impulsSoll: [Json] = [
            ["text": "Tag 1: Spuer deine Fuesse.", "moment": "day"], ["text": "Tag 2: Zaehle Schritte.", "moment": "day"],
            ["text": "Tag 3: Geh langsamer.", "moment": "day", "question": "Was hat dich ueberrascht?"],
            ["text": "Tag 4: Such Baeume.", "moment": "day"], ["text": "Tag 5: Bleib stehen.", "moment": "day"]]
        let content: Json = ["type": "impulses", "impulses": impulsSoll]
        let stufenSoll: [Json] = [["days": 5, "content": content]]
        let tageSoll: [Json] = [["date": "2026-12-07", "status": "done", "note": "Auf dem Weg zum Baecker."],
                                ["date": "2026-12-08", "status": "skipped"],
                                ["date": "2026-12-09", "status": "done", "note": "Die Fuesse waren kalt."]]
        let fortschritt: Json = ["days": tageSoll, "extendedBy": 0]
        var soll: Json = ["id": "claude.gehen", "title": "Achtsam gehen", "symbol": "🚶", "description": "Fuenf Tage.", "startDate": "2026-12-07"]
        soll["stages"] = stufenSoll
        soll["progress"] = fortschritt
        soll["origin"] = "claude"; soll["revision"] = 1; soll["state"] = "active"; soll["deliveredAt"] = "2026-12-04T09:00:00Z"
        let liste = challenges([plan])
        XCTAssertEqual(liste.count, 1)
        XCTAssertEqual(S.unterschiede(S.normal(liste.first ?? [:]), S.normal(soll)), [], "Plan weicht vom Vertrag ab")
    }

    /// Verhalten (AC-1): Heute ohne Antwort ist `open` und traegt keine Notiz; bei mehreren Eintraegen am Tag zaehlt der spaeteste.
    func testHeuteOffenUndSpaetesterEintragZaehlt() throws {
        let plan = S.plan("claude.offen", start: "2026-12-08", stages: [.questions(["Frage 1?", "Frage 2?", "Frage 3?"])])
        S.antworte(plan, at: date("2026-12-08T12:00:00+01:00"), note: "mittags", context: context)
        let versteckt = try XCTUnwrap(alleTracker().first { $0.challengeItemId == "claude.offen" }, "versteckter Eintrag fehlt")
        roh(versteckt, date("2026-12-08T07:00:00+01:00"), value: nil, note: "frueh")
        roh(versteckt, date("2026-12-08T21:30:00+01:00"), value: nil, note: "spaet")
        let e = eintrag(challenges([plan]), "claude.offen")
        XCTAssertEqual(tage(e).compactMap { $0["date"] as? String }, ["2026-12-08", "2026-12-09"])
        XCTAssertEqual(tage(e).compactMap { $0["status"] as? String }, ["done", "open"])
        XCTAssertEqual(tage(e).first?["note"] as? String, "spaet", "bei mehreren Eintraegen am Tag zaehlt der spaeteste")
        XCTAssertNil(tage(e).last?["note"], "ein offener Tag traegt keine Notiz")
    }

    /// Verhalten (AC-1): Ein noch nicht begonnener Plan steht mit leerer Tageliste da, ohne `goals`.
    func testNochNichtBegonnenerPlanHatLeereTage() {
        let e = eintrag(challenges([S.plan("claude.spaeter", start: "2026-12-20", stages: [.impulses(["A", "B"]), .meditation(days: 2, minutes: 5)])],
                                   minutes: [:]), "claude.spaeter")
        XCTAssertEqual(tage(e).count, 0)
        XCTAssertNotNil((e["progress"] as? Json)?["days"] as? [Any], "days steht als leere Liste da, nicht als fehlender Schluessel")
        XCTAssertNil(summen(e), "nichts begonnen: keine Summen")
        XCTAssertEqual((e["progress"] as? Json)?["extendedBy"] as? Int, 0)
    }

    /// Verhalten (AC-1, AC-10): Ein Plan traegt nur die vereinbarten Felder: nie `why`, nie einen Ziel-Namen, nie `kind` an einem Impuls
    /// ausser bei Fragen; die Frage steht dann im Text und nicht zusaetzlich in `question`.
    func testFelderEinesPlansNurDieVereinbarten() throws {
        let plan = S.plan("claude.felder", title: "Felder", stages: [
            S.Stage(impulses: [S.impulse("Ein Impuls"), S.impulse("Was geht heute?", moment: .evening, question: "doppelt", kind: .question)]),
            .tracker(days: 2, "builtin.noalc", name: "Geheimer-Name-XYZ"), .meditation(days: 1, minutes: 7)], packageId: "claude.paket", packageName: "Paket")
        let e = eintrag(challenges([plan]), "claude.felder")
        let erlaubt: Set<String> = ["id", "title", "symbol", "description", "startDate", "stages", "origin", "revision", "state", "packageId",
                                    "packageName", "deliveredAt", "progress"]
        XCTAssertTrue(Set(e.keys).isSubset(of: erlaubt), "Felder ausserhalb des Vertrags: \(Set(e.keys).subtracting(erlaubt))")
        XCTAssertEqual(e["packageId"] as? String, "claude.paket")
        XCTAssertEqual(e["packageName"] as? String, "Paket")
        XCTAssertNil(e["description"], "ohne Beschreibung kein Schluessel")
        let stufen = try XCTUnwrap(e["stages"] as? [Json])
        let imp = try XCTUnwrap(((stufen[0]["content"] as? Json)?["impulses"]) as? [Json])
        XCTAssertNil(imp[0]["kind"], "kind steht nur bei Fragen")
        XCTAssertEqual(imp[1]["kind"] as? String, "question")
        XCTAssertNil(imp[1]["question"], "bei kind question entfaellt das Feld question")
        let ziel = try XCTUnwrap((((stufen[1]["content"] as? Json)?["goal"]) as? Json))
        XCTAssertEqual(Set(ziel.keys), ["type", "trackerId"], "Ziel traegt nie den Namen der Gewohnheit")
        let minuten = try XCTUnwrap((((stufen[2]["content"] as? Json)?["goal"]) as? Json))
        XCTAssertEqual(minuten["minutes"] as? Int, 7)
        XCTAssertFalse(String(decoding: try JSONSerialization.data(withJSONObject: e), as: UTF8.self).contains("Geheimer-Name-XYZ"))
    }

    // MARK: - AC-16: Summen der Ziel-Stufen

    private let a2 = "own.00000000-0000-4000-8000-0000000000a2"

    private func dehnen() -> Tracker {
        let t = eigener("Dehnen", icon: "🤸", mode: .yesNo, id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A2")!)
        logge(t, "2026-12-07T08:00:00+01:00")
        logge(t, "2026-12-09T08:00:00+01:00")
        return t
    }

    private var ziellos: ClaudeStoredChallenge {
        S.plan("claude.ziele", start: "2026-12-05", stages: [.impulses(["A", "B"]), .tracker(days: 3, a2), .meditation(days: 2, minutes: 10)])
    }

    private var nurMinuten: ClaudeStoredChallenge {
        S.plan("claude.minuten", start: "2026-12-07", stages: [.meditation(days: 3, minutes: 10)])
    }

    private func minuten(_ med: [String: Int]) -> HabitSourceLoader.Minutes {
        Dictionary(uniqueKeysWithValues: med.map { (S.tagesbeginn($0.key), ChallengeSource.DayMinutes(meditation: $0.value, workout: 0)) })
    }

    /// Verhalten (AC-16): Ziel-Stufen melden nur Summen: Stufe 1 (Gewohnheit) 2 von 3, die noch nicht begonnene Stufe 2 hat keinen
    /// Eintrag; ein Plan nur aus Minuten-Zielen traegt keine Tage, nur seine Summe (Stufe 0: 2 von 3).
    func testZielStufenMeldenNurSummen() {
        _ = dehnen()
        let m = minuten(["2026-12-07": 10, "2026-12-08": 9, "2026-12-09": 25])
        let liste = challenges([ziellos, nurMinuten], minutes: m)
        XCTAssertEqual(S.unterschiede(S.normal(summen(eintrag(liste, "claude.ziele")) ?? []), S.normal([["stage": 1, "met": 2, "of": 3]])), [])
        XCTAssertEqual(tage(eintrag(liste, "claude.ziele")).compactMap { $0["date"] as? String }, ["2026-12-05", "2026-12-06"],
                       "Tage nur aus der Impuls-Stufe, nie aus Ziel-Tagen")
        XCTAssertEqual(S.unterschiede(S.normal(summen(eintrag(liste, "claude.minuten")) ?? []), S.normal([["stage": 0, "met": 2, "of": 3]])), [])
        XCTAssertEqual(tage(eintrag(liste, "claude.minuten")).count, 0, "ein Plan nur aus Zielen hat keine Tage")
    }

    /// Verhalten (AC-16): Minuten nicht lesbar (nil) = kein Eintrag fuer Minuten-Stufen, aber Stufen auf eine Gewohnheit kommen an;
    /// lesbar und leer (0 Tage) = 0 von 3, nicht fehlend.
    func testNichtLesbareMinutenLassenNurDieMinutenStufenWeg() {
        _ = dehnen()
        let ohne = challenges([ziellos, nurMinuten], minutes: nil)
        XCTAssertEqual(S.unterschiede(S.normal(summen(eintrag(ohne, "claude.ziele")) ?? []), S.normal([["stage": 1, "met": 2, "of": 3]])), [],
                       "Gewohnheits-Ziel kommt trotzdem an")
        XCTAssertNil(summen(eintrag(ohne, "claude.minuten")), "nicht lesbar: kein Eintrag statt 0")
        let leer = challenges([nurMinuten], minutes: [:])
        XCTAssertEqual(S.unterschiede(S.normal(summen(eintrag(leer, "claude.minuten")) ?? []), S.normal([["stage": 0, "met": 0, "of": 3]])), [],
                       "lesbar und leer: 0 von 3")
    }

    /// Verhalten (AC-16): Ist die Ziel-Gewohnheit geloescht, fehlt der Eintrag dieser Stufe; der Plan bleibt gueltig.
    func testGeloeschtesZielLaesstNurDieSummeWeg() {
        _ = dehnen()
        let liste = challenges([ziellos], minutes: [:], trackers: [])   // die Gewohnheit gibt es nicht mehr
        XCTAssertEqual(ids(liste), ["claude.ziele"], "der Plan bleibt")
        XCTAssertNil(summen(eintrag(liste, "claude.ziele")), "Ziel geloescht: kein Eintrag")
    }

    // MARK: - AC-11: ungueltige Plaene entfallen einzeln

    /// Verhalten (AC-11): Jede Regel der Schnittstelle: Summe der Stufentage passt nicht, Tage der einzigen Stufe passen nicht, gemischte
    /// Stufe, uneinheitliches oder fehlendes Ziel, leerer Text, leerer Titel, ungueltige Kennung, ungueltiges Startdatum, mehr als
    /// 6 Stufen. Jeweils entfaellt nur dieser Plan; der gesunde Plan und die Meditation bleiben.
    func testUngueltigePlaeneEntfallenEinzeln() throws {
        let gemischt = S.plan("claude.gemischt", stages: [.impulses(["a", "b", "c"])],
                              impulses: [S.impulse("a"), ClaudeChallenge.Impulse(text: "Ziel", moment: .day, question: nil, kind: .goal,
                                                                                  goal: .init(source: .meditation, minutes: 5)), S.impulse("c")])
        let ziele: [ClaudeChallenge.Impulse] = [
            .init(text: "Z", moment: .day, question: nil, kind: .goal, goal: .init(source: .meditation, minutes: 10)),
            .init(text: "Z", moment: .day, question: nil, kind: .goal, goal: .init(source: .meditation, minutes: 15)),
            .init(text: "Z", moment: .day, question: nil, kind: .goal, goal: .init(source: .meditation, minutes: 10))]
        let ohneZiel = ClaudeChallenge.Impulse(text: "Z", moment: .day, question: nil, kind: .goal, goal: nil)
        let faelle: [(String, ClaudeStoredChallenge)] = [
            ("Summe der Stufentage passt nicht", S.plan("claude.summe", stages: [.impulses(["a", "b", "c"]), .impulses(["d", "e"])], stageDays: [3, 3])),
            ("Tage der einzigen Stufe passen nicht", S.plan("claude.tage", stages: [.impulses(["a", "b", "c"])], days: 4)),
            ("gemischte Stufe", gemischt),
            ("uneinheitliches Ziel", S.plan("claude.uneins", stages: [S.Stage(impulses: ziele)])),
            ("fehlendes Ziel", S.plan("claude.ohneziel", stages: [S.Stage(impulses: [ohneZiel, ohneZiel])])),
            ("leerer Text", S.plan("claude.leer", stages: [.impulses(["a", "   ", "c"])])),
            ("leerer Titel", S.plan("claude.titel", title: "   ", stages: [.impulses(["a"])])),
            ("ungueltige Kennung", S.plan("claude.UNGUELTIG!", stages: [.impulses(["a"])])),
            ("Datum gibt es nicht", S.plan("claude.datum", start: "2026-02-30", stages: [.impulses(["a"])])),
            ("Datum nicht ISO", S.plan("claude.datum2", start: "2026/12/05", stages: [.impulses(["a"])])),
            ("sieben Stufen", S.plan("claude.sieben", stages: (0..<7).map { _ in S.Stage.impulses(["x"]) })),
        ]
        for (name, kaputt) in faelle {
            XCTContext.runActivity(named: name) { _ in
                XCTAssertEqual(ids(challenges([kaputt, gut()])), ["claude.gut"], "\(name): nur dieser Plan entfaellt")
            }
        }
        let sitzung = SessionDiaryEntry(id: UUID(), startedAt: date("2026-12-07T08:00:00+01:00"), kind: .meditation, programId: nil,
                                        durationSeconds: 600, completed: true, rating: nil, note: nil)
        let alle = faelle.map { $0.1 } + [gut()]
        let root = try wurzel(baue(trackers: [], plaene: alle, diary: [sitzung]))
        XCTAssertEqual(ids((root["challenges"] as? [Json]) ?? []), ["claude.gut"])
        XCTAssertEqual(((root["history"] as? Json)?["sessions"] as? [Json])?.count, 1, "Meditation kommt trotz kaputter Plaene an")
        let nurKaputt = try wurzel(baue(trackers: [], plaene: faelle.map { $0.1 }))
        XCTAssertNil(nurKaputt["challenges"], "ohne gemeldeten Plan fehlt der Schluessel challenges")
    }

    /// Verhalten (AC-11): Ein unzulaessiges Symbol wird zu `⭐️`; zu lange Titel, Beschreibungen, Impulstexte und Fragen werden
    /// gekuerzt (40, 500, 300, 120); leere Nebentexte entfallen.
    func testSymbolUndLaengenWerdenBereinigt() throws {
        let lang = S.plan("claude.lang", title: String(repeating: "T", count: 60), symbol: "star.fill",
                          description: String(repeating: "B", count: 600),
                          stages: [S.Stage(impulses: [S.impulse(String(repeating: "x", count: 400), question: String(repeating: "q", count: 200))])])
        let leer = S.plan("claude.leernebentext", symbol: "7", description: "   ",
                          stages: [S.Stage(impulses: [S.impulse("Text", question: "   ")])])
        let liste = challenges([lang, leer])
        let l = eintrag(liste, "claude.lang")
        XCTAssertEqual(l["symbol"] as? String, "⭐️")
        XCTAssertEqual((l["title"] as? String)?.count, 40)
        XCTAssertEqual((l["description"] as? String)?.count, 500)
        let imp = try XCTUnwrap(((((l["stages"] as? [Json])?.first?["content"]) as? Json)?["impulses"] as? [Json])?.first)
        XCTAssertEqual((imp["text"] as? String)?.count, 300)
        XCTAssertEqual((imp["question"] as? String)?.count, 120)
        let e = eintrag(liste, "claude.leernebentext")
        XCTAssertEqual(e["symbol"] as? String, "⭐️", "Ziffer ist kein zulaessiges Symbol")
        XCTAssertNil(e["description"], "leere Beschreibung entfaellt")
        let imp2 = try XCTUnwrap(((((e["stages"] as? [Json])?.first?["content"]) as? Json)?["impulses"] as? [Json])?.first)
        XCTAssertNil(imp2["question"], "leere Frage entfaellt")
    }

    // MARK: - Auswahl und Reihenfolge

    /// Verhalten: Plaene stehen nach Starttag aufsteigend, dann nach Kennung; jede Kennung hoechstens einmal.
    func testReihenfolgeNachStarttagDannKennungUndJedeKennungEinmal() {
        let plaene = [gut("claude.zz", start: "2026-12-08"), gut("claude.aa", start: "2026-12-08"), gut("claude.frueh", start: "2026-12-01"),
                      gut("claude.aa", start: "2026-12-08")]
        XCTAssertEqual(ids(challenges(plaene)), ["claude.frueh", "claude.aa", "claude.zz"])
    }

    /// Verhalten: Gemeldet werden Plaene, deren letzter Tag hoechstens 90 Tage her ist; vom letzten Tag 2026-09-10 an (genau 90 Tage)
    /// ja, einen Tag frueher nein; auch mehrtaegige Plaene zaehlen vom letzten Tag.
    func testGemeldetWerdenPlaeneBisNeunzigTageNachDemLetztenTag() {
        let plaene = [
            gut("claude.genau", start: "2026-09-08"),    // 3 Tage: letzter Tag 10.09.
            gut("claude.zufrueh", start: "2026-09-07"),  // letzter Tag 09.09.: 91 Tage her
            S.plan("claude.lang", stages: [.impulses((0..<30).map { "T\($0)" })]).withStart("2026-08-12"),   // letzter Tag 10.09.
            S.plan("claude.lang2", stages: [.impulses((0..<30).map { "T\($0)" })]).withStart("2026-08-11")]   // letzter Tag 09.09.
        let gemeldet = HabitTranscript.reportable(plaene, now: date(jetzt), calendar: S.berlin).map(\.claude.itemId)
        XCTAssertEqual(Set(gemeldet), ["claude.genau", "claude.lang"])
        XCTAssertEqual(Set(ids(challenges(plaene))), ["claude.genau", "claude.lang"], "auch die Abschrift meldet nur diese")
    }

    /// Verhalten: Von mehr als 20 Plaenen bleiben die 20 mit dem spaetesten Starttag, in der Abschrift nach Starttag aufsteigend.
    func testHoechstensZwanzigPlaeneMitDemSpaetestenStarttag() {
        let plaene = (0..<25).map { gut(String(format: "claude.p%02d", $0), start: S.tag("2026-11-10", plus: $0)) }
        let gemeldet = Set(HabitTranscript.reportable(plaene, now: date(jetzt), calendar: S.berlin).map(\.claude.itemId))
        XCTAssertEqual(gemeldet, Set((5..<25).map { String(format: "claude.p%02d", $0) }))
        XCTAssertEqual(ids(challenges(plaene)), (5..<25).map { String(format: "claude.p%02d", $0) })
    }

    /// Verhalten (Auswahl ueber 50): Von Claude, dann Ziel-Gewohnheiten der Plaene, dann NoAlc, dann der Rest nach Anzeigereihenfolge;
    /// genau 50 gehen hinaus. Die Ziel-Gewohnheit (eigene, weit hinten einsortiert) steht vor NoAlc.
    func testAuswahlUeberFuenfzigStelltZielGewohnheitVorNoAlc() throws {
        try nimmAn([karte("claude.auswahl-a", "Claude A"), karte("claude.auswahl-b", "Claude B")])
        try tracker("claude.auswahl-a").displayOrder = 91
        try tracker("claude.auswahl-b").displayOrder = 92
        let noAlc = try XCTUnwrap(TrackerPreset.all.first { $0.name == "NoAlc" }).createTracker()
        noAlc.displayOrder = 50
        context.insert(noAlc)
        eigener("Ziel-Eigene", icon: "🤸", id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A2")!, order: 99)
        for i in 0..<56 {
            eigener(String(format: "Eigene %02d", i), id: UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", 100 + i))!, order: i)
        }
        let plan = S.plan("claude.ziel-plan", stages: [.impulses(["a"]), .tracker(days: 2, a2)])
        let liste = HabitTranscript.items(alleTracker(), plans: [plan], now: date(jetzt), calendar: S.berlin, window: 90)
        XCTAssertEqual(liste.count, 50)
        let kennungen = ids(liste)
        XCTAssertEqual(Array(kennungen.prefix(4)), ["claude.auswahl-a", "claude.auswahl-b", a2, "builtin.noalc"])
        XCTAssertEqual(liste.dropFirst(4).compactMap { $0["name"] as? String }, (0..<46).map { String(format: "Eigene %02d", $0) })
    }

    // MARK: - AC-10: Datenschutz

    /// Verhalten (AC-10): Minuten aus Health, der Name der Ziel-Gewohnheit und die Uhrzeit eines Eintrags kommen in der Abschrift nie
    /// vor; die Notiz einer Antwort schon (Gegenprobe, damit die Pruefung nicht leer laeuft).
    func testKeineMinutenKeinGewohnheitsnameKeineUhrzeitInDerAbschrift() throws {
        _ = dehnen()
        let plan = S.plan("claude.privat", start: "2026-12-05",
                          stages: [.impulses(["Ein Impuls", "Noch einer"]), .tracker(days: 3, a2, name: "Dehnen-Name-ZZZ"), .meditation(days: 2, minutes: 10)])
        S.antworte(plan, at: date("2026-12-05T20:15:42+01:00"), note: "Notiz-der-Antwort-ABC", context: context)
        let m: HabitSourceLoader.Minutes = [S.tagesbeginn("2026-12-07"): .init(meditation: 4711, workout: 8153),
                                            S.tagesbeginn("2026-12-08"): .init(meditation: 4711, workout: 8153)]
        let text = String(decoding: baue(trackers: alleTracker(), plaene: [plan], minutes: m), as: UTF8.self)
        XCTAssertTrue(text.contains("Notiz-der-Antwort-ABC"), "die Notiz der Antwort gehoert zur Abschrift")
        for verboten in ["4711", "8153", "Dehnen-Name-ZZZ", ":15:42", "\"trackerName\"", "\"timestamp\""] {
            XCTAssertFalse(text.contains(verboten), "'\(verboten)' steht in der Abschrift")
        }
    }

    // MARK: - Zeitumstellung

    /// Verhalten: Ueber die Zeitumstellung in Berlin (25. Oktober, 25-Stunden-Tag) stehen alle Tage lueckenlos, eindeutig und mit ihrer
    /// Notiz; die Summe der Ziel-Stufe danach zaehlt den Tag nach der Umstellung mit.
    func testZeitumstellungBerlinTageLueckenlos() throws {
        let plan = S.plan("claude.umstellung", start: "2026-10-23",
                          stages: [.impulses(["a", "b", "c", "d", "e"]), .tracker(days: 3, a2)])
        for (tag, notiz) in [("2026-10-23", "frei"), ("2026-10-25", "lang"), ("2026-10-26", "danach")] {
            let abends = S.berlin.date(bySettingHour: 19, minute: 0, second: 0, of: S.tagesbeginn(tag))!   // 25.10.: 25-Stunden-Tag
            S.antworte(plan, at: abends, note: notiz, context: context)
        }
        let t = eigener("Dehnen", icon: "🤸", id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A2")!)
        logge(t, "2026-10-28T08:00:00+01:00")
        let liste = challenges([plan], minutes: [:], now: "2026-10-28T20:00:00+01:00")
        let e = eintrag(liste, "claude.umstellung")
        XCTAssertEqual(tage(e).compactMap { $0["date"] as? String }, ["2026-10-23", "2026-10-24", "2026-10-25", "2026-10-26", "2026-10-27"])
        XCTAssertEqual(tage(e).compactMap { $0["status"] as? String }, ["done", "skipped", "done", "done", "skipped"])
        XCTAssertEqual(tage(e).compactMap { $0["note"] as? String }, ["frei", "lang", "danach"])
        XCTAssertEqual(S.unterschiede(S.normal(summen(e) ?? []), S.normal([["stage": 1, "met": 1, "of": 1]])), [])
    }

    /// Verhalten: Auf den Azoren faellt die Mitternacht des 29.03. in die Sommerzeit-Luecke; ein Plan, der davor beginnt, hat jeden
    /// Tag genau einmal, auch den 29.03.
    func testZeitumstellungAzorenSprungtagStehtGenauEinmal() throws {
        var azoren = Calendar(identifier: .gregorian)
        azoren.timeZone = TimeZone(identifier: "Atlantic/Azores")!
        azoren.firstWeekday = 2
        let plan = S.plan("claude.azoren", start: "2026-03-27", stages: [.impulses(["a", "b", "c", "d", "e"])])
        for tag in ["2026-03-27", "2026-03-28", "2026-03-29", "2026-03-30"] {
            S.antworte(plan, at: date("\(tag)T12:00:00Z"), note: nil, context: context, calendar: azoren)
        }
        let e = eintrag(challenges([plan], now: "2026-03-31T20:00:00Z", calendar: azoren), "claude.azoren")
        let daten = tage(e).compactMap { $0["date"] as? String }
        XCTAssertEqual(daten, ["2026-03-27", "2026-03-28", "2026-03-29", "2026-03-30", "2026-03-31"], "lueckenlos, eindeutig")
        XCTAssertEqual(tage(e).compactMap { $0["status"] as? String }, ["done", "done", "done", "done", "open"])
    }

    // MARK: - Schluessel `challenges` in der Abschrift

    /// Verhalten (AC-1, AC-7): Ohne Zugang zu den Gewohnheiten (trackers nil) werden auch keine Plaene gemeldet, ohne Vermerk; mit leerer
    /// Liste und Plan steht der Plan da; ohne Plaene (nil oder leer) fehlt der Schluessel (alte Goldendateien bleiben gleich).
    func testPlaeneNurMitZugangZuDenAntworten() throws {
        let plan = gut()
        let ohneZugang = try wurzel(baue(trackers: nil, plaene: [plan]))
        XCTAssertNil(ohneZugang["challenges"], "ohne Antworten waeren alle Tage fälschlich ausgelassen")
        XCTAssertNil(ohneZugang["trackers"])
        XCTAssertNil(ohneZugang["shortened"], "es wurde nichts gekuerzt, nur nicht gemeldet")
        let mit = try wurzel(baue(trackers: [], plaene: [plan]))
        XCTAssertEqual(ids((mit["challenges"] as? [Json]) ?? []), ["claude.gut"])
        XCTAssertEqual((mit["trackers"] as? [Any])?.count, 0)
        XCTAssertNil(mit["shortened"], "ungekuerzt traegt keinen Vermerk")
        for keine in [nil, []] as [[ClaudeStoredChallenge]?] {
            XCTAssertNil(try wurzel(baue(trackers: [], plaene: keine))["challenges"], "ohne Plaene kein Schluessel")
        }
    }

    // MARK: - Nachsenden nach 400 (AC-18, AC-19)

    /// Verhalten (AC-18, AC-19): `withoutHabits` gibt dieselbe Abschrift ohne `trackers` und ohne `challenges`, alles andere gleich, und
    /// nennt genau das Fehlende: beides, nur Gewohnheiten, nur Plaene; eine Abschrift ohne beides bleibt unveraendert ohne Vermerk.
    func testNachsendenOhneGewohnheitenNenntDasFehlende() throws {
        let lieferung = karte("claude.nachsenden", "Nachsende-Karte")
        try nimmAn([lieferung])
        let sitzung = SessionDiaryEntry(id: UUID(), startedAt: date("2026-12-07T08:00:00+01:00"), kind: .workout, programId: nil,
                                        durationSeconds: 900, completed: true, rating: nil, note: nil)
        let plan = gut()
        func vermerk(_ d: Data) throws -> Json? { try wurzel(d)["shortened"] as? Json }
        func ohneGewohnheiten(_ root: Json) -> Json { root.filter { !["trackers", "challenges", "shortened"].contains($0.key) } }

        let beides = baue(trackers: alleTracker(), plaene: [plan], diary: [sitzung])
        let nachgesendet = baue(trackers: alleTracker(), plaene: [plan], withoutHabits: true, diary: [sitzung])
        let root = try wurzel(nachgesendet)
        XCTAssertNil(root["trackers"]); XCTAssertNil(root["challenges"])
        XCTAssertEqual(S.unterschiede(S.normal(try vermerk(nachgesendet) ?? [:]), S.normal(["omitted": ["trackers", "challenges"]])), [])
        XCTAssertEqual(S.unterschiede(S.normal(ohneGewohnheiten(root)), S.normal(ohneGewohnheiten(try wurzel(beides)))), [],
                       "alles andere bleibt gleich (Sitzungen, Programme, Zeitpunkt)")
        XCTAssertNil(try vermerk(beides), "die ungekuerzte Abschrift hat keinen Vermerk")

        let nurGewohnheiten = baue(trackers: alleTracker(), plaene: nil, withoutHabits: true, diary: [sitzung])
        XCTAssertEqual(try vermerk(nurGewohnheiten)?["omitted"] as? [String], ["trackers"])
        let nurPlaene = baue(trackers: [], plaene: [plan], withoutHabits: true, diary: [sitzung])
        XCTAssertEqual(try vermerk(nurPlaene)?["omitted"] as? [String], ["challenges"], "leere Liste = nichts fehlt")
        XCTAssertNil(try wurzel(nurPlaene)["trackers"])
        let nichts = baue(trackers: nil, plaene: nil, withoutHabits: true, diary: [sitzung])
        XCTAssertNil(try vermerk(nichts), "ohne Gewohnheiten und Plaene fehlt nichts")
        XCTAssertEqual(S.unterschiede(S.normal(try wurzel(nichts)), S.normal(try wurzel(baue(trackers: nil, plaene: nil, diary: [sitzung])))), [])
    }

    // MARK: - Verkleinern (AC-12, AC-19)

    private let grenze = 262_144

    private func fuenfzigKarten(anzahl: Int = 50, note: Int, mitWerten: Bool = true) throws {
        let blocks = (anzahl + 9) / 10
        for block in 0..<blocks {
            try nimmAn((0..<10).map { karte(String(format: "claude.bulk-%02d", block * 10 + $0), String(format: "Check %02d", block * 10 + $0)) }
                .prefix(max(0, min(10, anzahl - block * 10))).map { $0 })
        }
        let heute = date("2026-12-09T12:00:00+01:00")
        for t in alleTracker() {
            for tag in 0..<90 {
                roh(t, S.berlin.date(byAdding: .day, value: -tag, to: heute)!, value: 1 + tag % 5,
                    note: note > 0 ? String(repeating: "n", count: note) : nil)
            }
        }
    }

    private func kleinePlaene() -> [ClaudeStoredChallenge] {
        let a = S.plan("claude.klein-a", start: "2026-12-05", stages: [.impulses(["A1", "A2", "A3"])])
        let b = S.plan("claude.klein-b", start: "2026-12-07", stages: [.questions(["B1?", "B2?"]), .tracker(days: 2, "builtin.noalc")])
        S.antworte(a, at: date("2026-12-05T18:00:00+01:00"), note: "ok", context: context)
        return [a, b]
    }

    private func grossePlaene() -> [ClaudeStoredChallenge] {
        (0..<20).map { i in
            S.plan(String(format: "claude.gross-%02d", i), title: "Gross \(i)", start: S.tag("2026-12-01", plus: i % 5),
                   stages: [.impulses((0..<90).map { j in "\(i)-\(j) " + String(repeating: "t", count: 290) })])
        }
    }

    /// Mit `programId` sind es Workout-Einheiten mit Bewertung: nur sie tragen eine Notiz (bis 200 Zeichen) in die Abschrift.
    private func sitzungen(_ n: Int, notiz: Int = 0, programId: String? = nil) -> [SessionDiaryEntry] {
        (0..<n).map { i in
            SessionDiaryEntry(id: UUID(), startedAt: date("2026-12-09T10:00:00+01:00").addingTimeInterval(-600 - Double(i) * 900),
                              kind: programId == nil ? .meditation : .workout,
                              programId: programId, durationSeconds: 600, completed: true, rating: programId == nil ? nil : .right,
                              note: notiz > 0 ? String(repeating: "s", count: notiz) : nil)
        }
    }

    private func groesse(_ liste: [Json]) -> Int {
        ((try? JSONSerialization.data(withJSONObject: liste, options: [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes])) ?? Data()).count
    }

    private func fenster(_ root: Json) -> Set<Int> {
        Set(((root["trackers"] as? [Json]) ?? []).map { tage($0).count })
    }

    private func vermerk(_ root: Json) -> Json? { root["shortened"] as? Json }

    private func pruefeVermerk(_ root: Json, _ soll: Json?, _ meldung: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(S.unterschiede(S.normal(vermerk(root) ?? [:]), S.normal(soll ?? [:])), [], meldung, file: file, line: line)
        if soll == nil { XCTAssertNil(root["shortened"], "\(meldung): kein Vermerk erwartet", file: file, line: line) }
    }

    /// Verhalten (AC-12, AC-19): Passt alles, bleiben die vollen 90 Tage samt Plaenen ohne Vermerk; passt es erst bei 30, 7 oder 0 Tagen,
    /// bleiben die Plaene stehen, und der Vermerk nennt den ersten vollstaendigen Tag (heute minus 29 bzw. minus 6) bzw. `trackerDays`.
    func testVerkleinernMitPlaenenNenntFensterImVermerk() throws {
        // 90 Tage: wenige Gewohnheiten
        try fuenfzigKarten(anzahl: 5, note: 20)
        let plaene = kleinePlaene()
        let voll = try wurzel(baue(trackers: alleTracker(), plaene: plaene))
        XCTAssertEqual(fenster(voll), [90])
        XCTAssertEqual(ids((voll["challenges"] as? [Json]) ?? []), ["claude.klein-a", "claude.klein-b"])
        pruefeVermerk(voll, nil, "ungekuerzt")

        // 30 Tage: 30 Gewohnheiten ohne Notiz (Voraussetzung: bei 90 zu gross, bei 30 klein genug)
        try neueUmgebung()
        try fuenfzigKarten(anzahl: 30, note: 0)
        var p = kleinePlaene()
        let basis = baue(trackers: [], plaene: p).count
        let t90 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 90))
        let t30 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 30))
        XCTAssertGreaterThan(basis + t90, Int(Double(grenze) * 1.1), "Voraussetzung: 90 Tage passen nicht")
        XCTAssertLessThan(basis + t30, Int(Double(grenze) * 0.9), "Voraussetzung: 30 Tage passen")
        var root = try wurzel(baue(trackers: alleTracker(), plaene: p))
        XCTAssertEqual(fenster(root), [30])
        XCTAssertEqual(ids((root["challenges"] as? [Json]) ?? []), ["claude.klein-a", "claude.klein-b"], "Plaene bleiben")
        pruefeVermerk(root, ["trackersFrom": "2026-11-10"], "30 Tage: heute minus 29")

        // 7 Tage: 50 Gewohnheiten mit Notiz
        try neueUmgebung()
        try fuenfzigKarten(note: 100)
        p = kleinePlaene()
        let b7 = baue(trackers: [], plaene: p).count
        let s30 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 30))
        let s7 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 7))
        XCTAssertGreaterThan(b7 + s30, Int(Double(grenze) * 1.1), "Voraussetzung: 30 Tage passen nicht")
        XCTAssertLessThan(b7 + s7, Int(Double(grenze) * 0.9), "Voraussetzung: 7 Tage passen")
        root = try wurzel(baue(trackers: alleTracker(), plaene: p))
        XCTAssertEqual(fenster(root), [7])
        XCTAssertEqual(ids((root["challenges"] as? [Json]) ?? []), ["claude.klein-a", "claude.klein-b"])
        pruefeVermerk(root, ["trackersFrom": "2026-12-03"], "7 Tage: heute minus 6")
    }

    /// Findet Sitzungen, bei denen die Abschrift ohne Gewohnheiten knapp unter der Grenze bleibt (mit `passtMit` Bytes zusaetzlich noch
    /// darunter) und mit `zuvielMit` Bytes zusaetzlich deutlich darueber liegt; sucht ueber Zahl und Notizlaenge der Sitzungen.
    private func fuelleMitSitzungen(zuvielMit: Int, passtMit: Int, workout: WorkoutSet? = nil, file: StaticString = #filePath, line: UInt = #line) -> [SessionDiaryEntry]? {
        for notiz in [0, 60, 150, 200] {
            for n in stride(from: 100, through: 1000, by: 20) {
                let diary = sitzungen(n, notiz: notiz, programId: workout.map { "own." + $0.id.uuidString.lowercased() })
                let b = baue(trackers: [], plaene: nil, diary: diary, sets: workout.map { [$0] } ?? []).count
                if b + zuvielMit > Int(Double(grenze) * 1.08), b + passtMit < Int(Double(grenze) * 0.92) { return diary }
            }
        }
        XCTFail("Voraussetzung: keine Zahl Sitzungen trennt zu viel (\(zuvielMit)) von passt (\(passtMit))", file: file, line: line)
        return nil
    }

    /// Verhalten (AC-12, AC-19): Reichen auch 7 Tage nicht, steht die Abschrift mit 0 Tagen da (Plaene bleiben); der Vermerk nennt
    /// `trackerDays`. Alle Sitzungen bleiben.
    func testNullTageNennenTrackerDaysImVermerk() throws {
        try fuenfzigKarten(note: 150)
        let plaene = kleinePlaene()
        let i7 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 7))
        let i0 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 0))
        guard let diary = fuelleMitSitzungen(zuvielMit: i7, passtMit: i0) else { return }
        let root = try wurzel(baue(trackers: alleTracker(), plaene: plaene, diary: diary))
        XCTAssertEqual(fenster(root), [0])
        XCTAssertEqual(((root["trackers"] as? [Json]) ?? []).count, 50)
        XCTAssertEqual(ids((root["challenges"] as? [Json]) ?? []), ["claude.klein-a", "claude.klein-b"], "Plaene bleiben")
        XCTAssertEqual(((root["history"] as? Json)?["sessions"] as? [Json])?.count, diary.count, "Sitzungen werden nie gekuerzt")
        pruefeVermerk(root, ["omitted": ["trackerDays"]], "0 Tage")
    }

    /// Verhalten (AC-12, AC-19): Sind die Plaene allein zu gross, fehlen sie zuerst und das Tagefenster beginnt wieder bei 90: Vermerk
    /// `challenges` ohne `trackersFrom`; reicht 90 dann nicht, kommen 30 (`trackersFrom` und `challenges`) bzw. 0 Tage (`trackerDays`
    /// vor `challenges`).
    func testZuGrossePlaeneFehlenZuerstUndDasFensterBeginntNeuBeiNeunzig() throws {
        let gross = grossePlaene()
        XCTAssertGreaterThan(groesse(challenges(gross, minutes: nil, trackers: [])), grenze, "Voraussetzung: die Plaene allein sind zu gross")

        try fuenfzigKarten(anzahl: 5, note: 20)
        var root = try wurzel(baue(trackers: alleTracker(), plaene: gross))
        XCTAssertNil(root["challenges"])
        XCTAssertEqual(fenster(root), [90], "das Fenster beginnt wieder bei 90")
        pruefeVermerk(root, ["omitted": ["challenges"]], "nur die Plaene fehlen")

        try neueUmgebung()
        try fuenfzigKarten(anzahl: 30, note: 0)
        root = try wurzel(baue(trackers: alleTracker(), plaene: gross))
        XCTAssertNil(root["challenges"])
        XCTAssertEqual(fenster(root), [30])
        pruefeVermerk(root, ["trackersFrom": "2026-11-10", "omitted": ["challenges"]], "30 Tage ohne Plaene")

        try neueUmgebung()
        try fuenfzigKarten(note: 150)
        let i7 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 7))
        let i0 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 0))
        guard let diary = fuelleMitSitzungen(zuvielMit: i7, passtMit: i0) else { return }
        root = try wurzel(baue(trackers: alleTracker(), plaene: gross, diary: diary))
        XCTAssertNil(root["challenges"])
        XCTAssertEqual(fenster(root), [0])
        pruefeVermerk(root, ["omitted": ["trackerDays", "challenges"]], "0 Tage ohne Plaene, Reihenfolge trackerDays, challenges")
    }

    /// Verhalten (AC-12, AC-19): Reicht auch das nicht, fehlen `trackers` und `challenges` ganz, der Vermerk nennt beides (in dieser
    /// Reihenfolge), und Meditation und Workout kommen an (alle Sitzungen).
    func testZuGrossAuchOhnePlaeneLaesstGewohnheitenUndPlaeneWeg() throws {
        try nimmAn((0..<10).map { karte(String(format: "claude.riesig-%02d", $0), String(repeating: "🙂", count: 36) + String(format: "%04d", $0)) })
        for block in 1..<5 {
            try nimmAn((0..<10).map { karte(String(format: "claude.riesig-%02d", block * 10 + $0), String(repeating: "🙂", count: 36) + String(format: "%04d", block * 10 + $0)) })
        }
        for t in alleTracker() {
            var herkunft = try XCTUnwrap(t.claudeOrigin)
            herkunft.card?.text = String(repeating: "🙂", count: 300)
            t.claudeOrigin = herkunft
            t.icon = String(repeating: "🙂", count: 16)
        }
        let i0 = groesse(HabitTranscript.items(alleTracker(), now: date(jetzt), calendar: S.berlin, window: 0))
        // Meditationssitzungen tragen keine Notiz in die Abschrift und kommen so nie ueber die Grenze: Workout-Einheiten mit Notiz fuellen auf.
        let programm = WorkoutSet(name: "Fuellprogramm", emoji: "💪",
                                  phases: [WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10, exerciseId: "builtin.planke")], repetitions: 2)
        guard let diary = fuelleMitSitzungen(zuvielMit: i0, passtMit: 0, workout: programm) else { return }
        let root = try wurzel(baue(trackers: alleTracker(), plaene: grossePlaene(), diary: diary, sets: [programm]))
        XCTAssertNil(root["trackers"]); XCTAssertNil(root["challenges"])
        XCTAssertEqual(((root["history"] as? Json)?["sessions"] as? [Json])?.count, diary.count, "Sitzungen bleiben alle")
        pruefeVermerk(root, ["omitted": ["trackers", "challenges"]], "beides fehlt")
        XCTAssertLessThan(baue(trackers: alleTracker(), plaene: grossePlaene(), diary: diary, sets: [programm]).count, grenze)
    }

    /// Verhalten (AC-19): Gab es keine Plaene, nennt der Vermerk keine; er nennt nur das Tagefenster (`trackersFrom`).
    func testOhnePlaeneNenntDerVermerkNurDasFenster() throws {
        try fuenfzigKarten(anzahl: 30, note: 0)
        for keine in [nil, []] as [[ClaudeStoredChallenge]?] {
            let root = try wurzel(baue(trackers: alleTracker(), plaene: keine))
            XCTAssertEqual(fenster(root), [30])
            pruefeVermerk(root, ["trackersFrom": "2026-11-10"], "ohne Plaene")
        }
    }

    // MARK: - Beispieldateien (von Hand geschrieben)

    /// Fester Bestand der Beispieldateien: eine eigene Gewohnheit als Ziel, zwei Plaene (der erste mit Paket, Minuten- und Gewohnheits-Ziel).
    private func goldenBestand() throws -> (plaene: [ClaudeStoredChallenge], minutes: HabitSourceLoader.Minutes) {
        try neueUmgebung()
        let dehnen = eigener("Dehnen", icon: "🤸", mode: .yesNo, id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A2")!, order: 1)
        logge(dehnen, "2026-12-09T08:00:00+01:00")
        let a = S.plan("claude.plan-gold-a", title: "Wind und Wege", symbol: "🌿", description: "Zwei Tage Impuls, dann Ziele.",
                       start: "2026-12-05",
                       stages: [S.Stage(impulses: [S.impulse("Spüre den Wind im Gesicht.", question: "Wo spürst du ihn?"),
                                                  S.impulse("Was hat dich heute zum Lächeln gebracht?", moment: .evening, kind: .question)]),
                                .meditation(days: 2, minutes: 10), .tracker(days: 3, a2, name: "Geheimer Name")],
                       packageId: "claude.wind-paket", packageName: "Wind-Paket")
        let b = S.plan("claude.plan-gold-b", title: "Abendfragen", symbol: "🌙", start: "2026-12-08",
                       stages: [.questions(["Was war heute ruhig?", "Wem hast du zugehört?", "Was nimmst du mit?"])],
                       deliveredAt: date("2026-12-05T10:00:00Z"))
        S.antworte(a, at: date("2026-12-05T18:00:00+01:00"), note: "Auf dem Dach", context: context)
        S.antworte(a, at: date("2026-12-06T21:00:00+01:00"), note: "Der Nachbarshund", context: context)
        S.antworte(b, at: date("2026-12-08T21:00:00+01:00"), note: "Ruhig.", context: context)
        let m: HabitSourceLoader.Minutes = [S.tagesbeginn("2026-12-07"): .init(meditation: 10, workout: 0),
                                            S.tagesbeginn("2026-12-08"): .init(meditation: 9, workout: 0),
                                            S.tagesbeginn("2026-12-09"): .init(meditation: 4711, workout: 0)]
        return ([b, a], m)   // absichtlich vertauscht: die Reihenfolge der Abschrift kommt vom Starttag
    }

    /// Verhalten (AC-1): Aus dem festen Bestand entsteht Feld fuer Feld die von Hand geschriebene Datei habits-stufenplaene.json
    /// (JSON-Vergleich, Reihenfolge der Schluessel frei).
    func testFesterBestandGleichGoldendateiStufenplaene() throws {
        let (plaene, m) = try goldenBestand()
        let ist = try wurzel(baue(trackers: alleTracker(), plaene: plaene, minutes: m))
        let golden = try S.datei("transcript/app-generated/habits-stufenplaene.json")
        XCTAssertEqual(S.unterschiede(S.normal(ist), S.normal(golden)), [], "Abschrift weicht von habits-stufenplaene.json ab")
        XCTAssertEqual(ist["generatedAt"] as? String, "2026-12-09T19:00:00Z")
    }

    /// Verhalten (AC-18, AC-19): Dasselbe als Nachsendung nach 400 (`withoutHabits`) entspricht habits-gekuerzt.json: ohne `trackers`
    /// und `challenges`, mit Vermerk, der beides nennt.
    func testNachsendungGleichGoldendateiGekuerzt() throws {
        let (plaene, m) = try goldenBestand()
        let ist = try wurzel(baue(trackers: alleTracker(), plaene: plaene, minutes: m, withoutHabits: true))
        let golden = try S.datei("transcript/app-generated/habits-gekuerzt.json")
        XCTAssertEqual(S.unterschiede(S.normal(ist), S.normal(golden)), [], "Abschrift weicht von habits-gekuerzt.json ab")
    }

    /// Verhalten (AC-9): Der Vergleich ist nicht blind: eine falsche Summe, eine fehlende Notiz und ein zusaetzlicher Vermerk in der
    /// Beispieldatei werden gemeldet.
    func testGegenprobeVergleichMeldetAbweichungInDenBeispieldateien() throws {
        let golden = try S.datei("transcript/app-generated/habits-stufenplaene.json")
        XCTAssertEqual(S.unterschiede(S.normal(golden), S.normal(golden)), [])
        var falsch = golden
        var liste = try XCTUnwrap(falsch["challenges"] as? [Json])
        var erster = liste[0]
        var fortschritt = try XCTUnwrap(erster["progress"] as? Json)
        var summenListe = try XCTUnwrap(fortschritt["goals"] as? [Json], "Beispieldatei: der erste Plan traegt goals")
        summenListe[0]["met"] = 2
        fortschritt["goals"] = summenListe
        erster["progress"] = fortschritt
        liste[0] = erster
        falsch["challenges"] = liste
        XCTAssertFalse(S.unterschiede(S.normal(golden), S.normal(falsch)).isEmpty, "falsche Summe bleibt unbemerkt")
        var mitVermerk = golden
        mitVermerk["shortened"] = ["omitted": ["challenges"]]
        XCTAssertFalse(S.unterschiede(S.normal(golden), S.normal(mitVermerk)).isEmpty, "zusaetzlicher Vermerk bleibt unbemerkt")
        var zuWenig = golden
        zuWenig["challenges"] = Array(liste.dropLast())
        XCTAssertFalse(S.unterschiede(S.normal(golden), S.normal(zuWenig)).isEmpty, "fehlender Plan bleibt unbemerkt")
    }
}

private extension ClaudeStoredChallenge {
    func withStart(_ start: String) -> ClaudeStoredChallenge {
        var c = self
        c.startDate = start
        return c
    }
}
