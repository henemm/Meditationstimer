//
//  HabitSourceLoaderTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #267 (S13e, Epic #160), Durchgang D3: Der gemeinsame Lader fuer Minuten und Ziel-Gewohnheiten (Reiter und Rueckweg).
//  Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-16, AC-22). Schnittstelle: DOCS/context/feat-267-schnittstelle-d3.md:
//    HabitSourceLoader(fetch:) / init(), firstMinuteDay, minutes(from:today:calendar:), goalTracker, fulfilledDays, stageSums.
//
//  Feste Uhr, Kalender Europe/Berlin. Die Abfrage ist ersetzt; es gibt nie einen Zugriff auf Health.
//  Die Pruefung gegen den Reiter (AC-22) vergleicht `fulfilledDays` mit der bisherigen Rechnung des Reiters ueber
//  `ChallengeSource.fulfilledDays` und `Tracker.successDays` (hier nachgebildet, Zeile fuer Zeile wie `reloadSources`).
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class HabitSourceLoaderTests: XCTestCase {

    private typealias S = TranscriptTestSupport
    private typealias Minutes = HabitSourceLoader.Minutes

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        container = try CardTestSupport.makeContainer()
        context = ModelContext(container)
    }

    private let heute = S.date("2026-12-09T20:00:00+01:00")
    private let a2 = "own.00000000-0000-4000-8000-0000000000a2"

    private func tag(_ text: String) -> Date { S.tagesbeginn(text) }

    private func minuten(_ med: [String: Int] = [:], workout: [String: Int] = [:]) -> Minutes {
        var m = Minutes()
        for (k, v) in med { m[tag(k), default: .init()].meditation = v }
        for (k, v) in workout { m[tag(k), default: .init()].workout = v }
        return m
    }

    @discardableResult
    private func yesNo(_ name: String = "Dehnen", id: String = "00000000-0000-4000-8000-0000000000A2", erfolge: [String] = []) -> Tracker {
        let t = Tracker(id: UUID(uuidString: id)!, name: name, icon: "🤸", type: .good, trackingMode: .yesNo, displayOrder: 1)
        context.insert(t)
        for e in erfolge {
            _ = TrackerManager.shared.logEntry(for: t, value: nil, note: nil, trigger: nil, location: nil,
                                               timestamp: S.date("\(e)T08:00:00+01:00"), in: context)
        }
        return t
    }

    private func noAlc() throws -> Tracker {
        let t = try XCTUnwrap(TrackerPreset.all.first { $0.name == "NoAlc" }).createTracker()
        context.insert(t)
        return t
    }

    private func alle() -> [Tracker] { (try? context.fetch(FetchDescriptor<Tracker>())) ?? [] }

    /// Pruefstand fuer die Abfrage: zeichnet jeden Aufruf auf und antwortet mit `antwort` oder wirft.
    private final class Abfrage: @unchecked Sendable {
        var aufrufe: [(from: Date, to: Date)] = []
        var antwort: Result<HabitSourceLoader.Minutes, Error> = .success([:])
        struct Lesefehler: Error {}
        func lader() -> HabitSourceLoader {
            HabitSourceLoader(fetch: { [self] von, bis in
                aufrufe.append((von, bis))
                return try antwort.get()
            })
        }
    }

    // MARK: - Bedarf

    /// Verhalten (AC-22): Der Bedarf an Minuten beginnt am Starttag des fruehesten schon begonnenen Plans mit Minuten-Ziel; Plaene nur
    /// mit Gewohnheits-Zielen oder Impulsen, und noch nicht begonnene zaehlen nicht; ohne solchen Plan keine Abfrage (nil).
    func testBedarfBeginntBeimFruehestenBegonnenenMinutenPlan() {
        let cal = S.berlin
        let tracker = S.plan("claude.tr", start: "2026-12-01", stages: [.impulses(["a"]), .tracker(days: 2, a2)])
        let spaet = S.plan("claude.spaet", start: "2026-12-08", stages: [.workout(days: 3, minutes: 15)])
        let frueh = S.plan("claude.frueh", start: "2026-12-05", stages: [.impulses(["a", "b"]), .meditation(days: 3, minutes: 10)])
        let zukunft = S.plan("claude.zukunft", start: "2026-12-20", stages: [.meditation(days: 3, minutes: 10)])
        let spaeteStufe = S.plan("claude.spaeterziel", start: "2026-12-03", stages: [.impulses(["a", "b", "c", "d", "e", "f", "g", "h"]),
                                                                                       .meditation(days: 3, minutes: 10)])

        XCTAssertEqual(HabitSourceLoader.firstMinuteDay([tracker, spaet, frueh, zukunft], today: heute, calendar: cal), tag("2026-12-05"))
        XCTAssertEqual(HabitSourceLoader.firstMinuteDay([spaet], today: heute, calendar: cal), tag("2026-12-08"))
        XCTAssertEqual(HabitSourceLoader.firstMinuteDay([spaeteStufe], today: heute, calendar: cal), tag("2026-12-03"),
                       "der Plan hat begonnen, auch wenn die Minuten-Stufe erst spaeter kommt: Bedarf ab seinem Starttag")
        XCTAssertNil(HabitSourceLoader.firstMinuteDay([tracker], today: heute, calendar: cal), "nur Gewohnheits-Ziel: keine Abfrage")
        XCTAssertNil(HabitSourceLoader.firstMinuteDay([zukunft], today: heute, calendar: cal), "noch nicht begonnen: keine Abfrage")
        XCTAssertNil(HabitSourceLoader.firstMinuteDay([], today: heute, calendar: cal))
        XCTAssertNil(HabitSourceLoader.firstMinuteDay([S.plan("claude.nurimpuls", stages: [.impulses(["a", "b"])])], today: heute, calendar: cal))
    }

    // MARK: - Minuten laden

    /// Verhalten (AC-16): Die Abfrage deckt [from, Beginn des Folgetags) ab, `from` ist der Tagesbeginn des Starttags; lesbar mit Werten
    /// gibt die Tage zurueck, lesbar und leer gibt eine leere Tabelle (nicht nil), nicht lesbar gibt nil.
    func testMinutenLesbarLeerUndNichtLesbar() async {
        let abfrage = Abfrage()
        abfrage.antwort = .success(minuten(["2026-12-07": 12], workout: ["2026-12-08": 30]))
        let da = await abfrage.lader().minutes(from: tag("2026-12-05"), today: heute, calendar: S.berlin)
        XCTAssertEqual(da, minuten(["2026-12-07": 12], workout: ["2026-12-08": 30]))
        XCTAssertEqual(abfrage.aufrufe.count, 1)
        XCTAssertEqual(abfrage.aufrufe.first?.from, tag("2026-12-05"))
        XCTAssertEqual(abfrage.aufrufe.first?.to, tag("2026-12-10"), "Ende = Beginn des Folgetags von heute (halboffen)")

        abfrage.antwort = .success([:])
        let leer = await abfrage.lader().minutes(from: tag("2026-12-05"), today: heute, calendar: S.berlin)
        XCTAssertNotNil(leer, "lesbar und leer ist nicht nil")
        XCTAssertEqual(leer?.count, 0)

        abfrage.antwort = .failure(Abfrage.Lesefehler())
        let weg = await abfrage.lader().minutes(from: tag("2026-12-05"), today: heute, calendar: S.berlin)
        XCTAssertNil(weg, "nicht lesbar = nil, kein Absturz")
    }

    /// Verhalten: Am Tag der Zeitumstellung (25. Oktober, 25 Stunden) reicht die Abfrage bis zum naechsten Tagesbeginn, nicht 24 Stunden weit.
    func testAbfrageEndetAmTagesbeginnDesFolgetagsAuchBeiZeitumstellung() async {
        let abfrage = Abfrage()
        let umstellung = S.date("2026-10-25T20:00:00+01:00")
        _ = await abfrage.lader().minutes(from: tag("2026-10-23"), today: umstellung, calendar: S.berlin)
        XCTAssertEqual(abfrage.aufrufe.first?.to, tag("2026-10-26"))
        XCTAssertEqual(abfrage.aufrufe.first?.to.timeIntervalSince(tag("2026-10-25")), 25 * 3600, "der Tag hat 25 Stunden")
    }

    // MARK: - Ziel-Gewohnheit

    /// Verhalten: Die Ziel-Gewohnheit zur Kennung: `builtin.noalc`, `own.<uuid>` (Gross- und Kleinschreibung egal) und `claude.<id>`;
    /// unbekannte Kennungen und eine geloeschte Gewohnheit ergeben nil.
    func testZielGewohnheitZurKennung() throws {
        let dehnen = yesNo()
        let alc = try noAlc()
        let karte = try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let claudeId = try XCTUnwrap(karte.claudeOrigin?.itemId)
        let trackers = alle()
        XCTAssertTrue(HabitSourceLoader.goalTracker("builtin.noalc", in: trackers) === alc)
        XCTAssertTrue(HabitSourceLoader.goalTracker(a2, in: trackers) === dehnen)
        XCTAssertTrue(HabitSourceLoader.goalTracker(a2.uppercased().replacingOccurrences(of: "OWN.", with: "own."), in: trackers) === dehnen,
                      "Schreibweise der UUID ist egal")
        XCTAssertTrue(HabitSourceLoader.goalTracker(claudeId, in: trackers) === karte)
        XCTAssertNil(HabitSourceLoader.goalTracker("own.00000000-0000-4000-8000-0000000000ff", in: trackers))
        XCTAssertNil(HabitSourceLoader.goalTracker("claude.gibt-es-nicht", in: trackers))
        XCTAssertNil(HabitSourceLoader.goalTracker(a2, in: trackers.filter { $0 !== dehnen }), "geloescht: nil")
    }

    // MARK: - Summen je Ziel-Stufe

    /// Plan fuer die Summen: Stufe 0 zwei Impulstage (5. und 6.12.), Stufe 1 Meditation 10 Minuten (7. bis 9.12.),
    /// Stufe 2 Gewohnheit (10. und 11.12., noch nicht begonnen).
    private var meditationsPlan: ClaudeStoredChallenge {
        S.plan("claude.med", start: "2026-12-05", stages: [.impulses(["a", "b"]), .meditation(days: 3, minutes: 10), .tracker(days: 2, a2)])
    }

    private func summen(_ plan: ClaudeStoredChallenge, _ m: Minutes?, trackers: [Tracker], today: Date? = nil) -> [HabitSourceLoader.StageSum] {
        HabitSourceLoader.stageSums(plan, minutes: m, trackers: trackers, today: today ?? heute, calendar: S.berlin)
    }

    private func summe(_ stage: Int, _ met: Int, _ of: Int) -> HabitSourceLoader.StageSum { .init(stage: stage, met: met, of: of) }

    /// Verhalten (AC-16): lesbar mit Werten: Stufe 1 hat 2 von 3 Tagen (10 und 25 Minuten erreichen das Ziel, 9 nicht); die noch nicht
    /// begonnene Stufe 2 und die Impuls-Stufe haben keinen Eintrag.
    func testSummeEinerMinutenStufeLesbar() {
        let m = minuten(["2026-12-07": 10, "2026-12-08": 9, "2026-12-09": 25])
        XCTAssertEqual(summen(meditationsPlan, m, trackers: []), [summe(1, 2, 3)])
    }

    /// Verhalten (AC-16): lesbar und leer = 0 von 3; nicht lesbar (nil) = kein Eintrag fuer die Minuten-Stufe (nicht 0).
    func testSummeLeerGibtNullNichtLesbarGibtKeinenEintrag() {
        XCTAssertEqual(summen(meditationsPlan, [:], trackers: []), [summe(1, 0, 3)])
        XCTAssertEqual(summen(meditationsPlan, nil, trackers: []), [])
    }

    /// Verhalten (AC-16): Eine Stufe auf eine Gewohnheit zaehlt immer, auch ohne lesbare Minuten; sie zaehlt genau die Erfolgstage der
    /// Gewohnheit innerhalb der Stufe (7. und 9.12. von 7. bis 9.12.).
    func testSummeEinerGewohnheitsStufeAuchOhneMinuten() {
        let dehnen = yesNo(erfolge: ["2026-12-06", "2026-12-07", "2026-12-09"])   // der 6.12. liegt vor der Stufe
        let plan = S.plan("claude.gew", start: "2026-12-05", stages: [.impulses(["a", "b"]), .tracker(days: 4, a2)])
        XCTAssertEqual(summen(plan, nil, trackers: [dehnen]), [summe(1, 2, 3)], "of = vergangene Tage der Stufe einschliesslich heute")
        XCTAssertEqual(summen(plan, [:], trackers: [dehnen]), [summe(1, 2, 3)])
    }

    /// Verhalten (AC-16): Ist die Ziel-Gewohnheit geloescht, gibt es keinen Eintrag fuer diese Stufe; Minuten-Stufen desselben Plans bleiben.
    func testGeloeschtesZielGibtKeinenEintragDerRestBleibt() {
        let plan = S.plan("claude.gemischt", start: "2026-12-05",
                          stages: [.impulses(["a", "b"]), .meditation(days: 2, minutes: 10), .tracker(days: 3, a2)])
        let m = minuten(["2026-12-07": 10, "2026-12-08": 10])
        XCTAssertEqual(summen(plan, m, trackers: []), [summe(1, 2, 2)], "Ziel-Gewohnheit fehlt: nur die Minuten-Stufe")
        let dehnen = yesNo(erfolge: ["2026-12-09"])
        XCTAssertEqual(summen(plan, m, trackers: [dehnen]), [summe(1, 2, 2), summe(2, 1, 1)])
    }

    /// Verhalten (AC-16): Gemischte Plaene mit nicht lesbaren Minuten: die Gewohnheits-Stufe kommt, die Minuten-Stufe fehlt; Summen
    /// stehen nach Stufe (0-basiert) aufsteigend.
    func testGemischtePlaeneNichtLesbarNachStufeAufsteigend() {
        let dehnen = yesNo(erfolge: ["2026-12-09"])
        let plan = S.plan("claude.mix", start: "2026-12-07", stages: [.meditation(days: 2, minutes: 5), .tracker(days: 3, a2), .workout(days: 1, minutes: 20)])
        XCTAssertEqual(summen(plan, nil, trackers: [dehnen]), [summe(1, 1, 1)])
        let m = minuten(["2026-12-07": 5], workout: [:])
        XCTAssertEqual(summen(plan, m, trackers: [dehnen]), [summe(0, 1, 2), summe(1, 1, 1)], "aufsteigend nach Stufe")
    }

    /// Verhalten: Eine Stufe, die heute beginnt, hat `of` 1; eine vollstaendig vergangene Stufe hat ihre ganze Laenge; vor dem Start
    /// gibt es keine Eintraege.
    func testOfZaehltVergangeneTageEinschliesslichHeute() {
        let plan = S.plan("claude.of", start: "2026-12-07", stages: [.meditation(days: 2, minutes: 5), .meditation(days: 2, minutes: 5)])
        let m = minuten(["2026-12-07": 5, "2026-12-08": 5, "2026-12-09": 5])
        XCTAssertEqual(summen(plan, m, trackers: [], today: S.date("2026-12-09T08:00:00+01:00")), [summe(0, 2, 2), summe(1, 1, 1)])
        XCTAssertEqual(summen(plan, m, trackers: [], today: S.date("2026-12-07T23:59:00+01:00")), [summe(0, 1, 1)])
        XCTAssertEqual(summen(plan, m, trackers: [], today: S.date("2026-12-06T12:00:00+01:00")), [], "vor dem Start nichts")
        XCTAssertEqual(summen(plan, m, trackers: [], today: S.date("2026-12-20T12:00:00+01:00")), [summe(0, 2, 2), summe(1, 1, 2)],
                       "lange danach: ganze Stufen")
    }

    // MARK: - AC-22: Reiter unveraendert

    /// Die bisherige Rechnung des Reiters (`reloadSources`): Minuten (nicht lesbar = leer), Ziel-Tage der Minuten-Ziele und je Ziel-Gewohnheit
    /// die Erfolgstage ab dem fruehesten Starttag aller Ziel-Plaene.
    private func reiterRechnung(_ plan: ClaudeStoredChallenge, minutes: Minutes?, trackers: [Tracker], today: Date) -> Set<Date> {
        let cal = S.berlin
        guard let from = ChallengeProgress.startDay(from: plan.startDate, calendar: cal) else { return [] }
        var days = ChallengeSource.fulfilledDays(startDate: plan.startDate, impulses: plan.impulses, minutes: minutes ?? [:],
                                                 trackerSuccessDays: [], today: today, calendar: cal)
        for id in Set(plan.impulses.compactMap(\.goal?.trackerId)) {
            guard let tracker = trackers.first(where: { t in
                id == "builtin.noalc" ? TrackerDayEntries.isNoAlc(t)
                    : id.hasPrefix("own.") ? "own.\(t.id.uuidString)".lowercased() == id.lowercased() : t.claudeOrigin?.itemId == id
            }) else { continue }
            let only = plan.impulses.map { $0.goal?.trackerId == id ? $0 : .init(text: "", moment: .day, question: nil) }
            days.formUnion(ChallengeSource.fulfilledDays(startDate: plan.startDate, impulses: only, minutes: [:],
                                                         trackerSuccessDays: tracker.successDays(from: from, to: today, calendar: cal),
                                                         today: today, calendar: cal))
        }
        return days
    }

    /// Verhalten (AC-22): Fuer eine feste Tabelle aus Plaenen, Minuten (lesbar, leer, nicht lesbar, genau am Ziel, eine unter dem Ziel),
    /// Gewohnheiten (da, geloescht) und Tagen liefert `fulfilledDays` dasselbe wie die bisherige Rechnung des Reiters; nicht Lesbares ist offen.
    func testFulfilledDaysGleichDerBisherigenRechnungDesReiters() throws {
        let dehnen = yesNo(erfolge: ["2026-12-07", "2026-12-09"])
        let alc = try noAlc()
        _ = TrackerManager.shared.logEntry(for: alc, value: 0, note: nil, trigger: nil, location: nil,
                                           timestamp: S.date("2026-12-08T21:00:00+01:00"), in: context)
        let trackers = [dehnen, alc]
        let plaene: [(String, ClaudeStoredChallenge)] = [
            ("Minuten", S.plan("claude.t1", start: "2026-12-05", stages: [.impulses(["a", "b"]), .meditation(days: 3, minutes: 10), .workout(days: 2, minutes: 20)])),
            ("Gewohnheit", S.plan("claude.t2", start: "2026-12-06", stages: [.tracker(days: 5, a2)])),
            ("NoAlc", S.plan("claude.t3", start: "2026-12-07", stages: [.tracker(days: 4, "builtin.noalc")])),
            ("gemischt", S.plan("claude.t4", start: "2026-12-05", stages: [.meditation(days: 2, minutes: 5), .tracker(days: 3, a2), .workout(days: 2, minutes: 15)])),
            ("geloeschtes Ziel", S.plan("claude.t5", start: "2026-12-05", stages: [.tracker(days: 3, "own.00000000-0000-4000-8000-0000000000ee")])),
        ]
        let minutenTabelle: [(String, Minutes?)] = [
            ("lesbar", minuten(["2026-12-05": 5, "2026-12-06": 4, "2026-12-07": 10, "2026-12-08": 9, "2026-12-09": 25],
                               workout: ["2026-12-10": 20, "2026-12-08": 15, "2026-12-09": 15])),
            ("leer", [:]),
            ("nicht lesbar", nil),
        ]
        let tage = ["2026-12-04T12:00:00+01:00", "2026-12-05T08:00:00+01:00", "2026-12-07T23:00:00+01:00", "2026-12-09T20:00:00+01:00",
                    "2026-12-12T12:00:00+01:00"]
        var geprueft = 0
        for (name, plan) in plaene {
            for (minutenName, m) in minutenTabelle {
                for tagText in tage {
                    let today = S.date(tagText)
                    let ist = HabitSourceLoader.fulfilledDays(plan, minutes: m, trackers: trackers, today: today, calendar: S.berlin)
                    let soll = reiterRechnung(plan, minutes: m, trackers: trackers, today: today)
                    XCTAssertEqual(ist, soll, "\(name) / Minuten \(minutenName) / heute \(tagText): anders als die bisherige Rechnung des Reiters")
                    geprueft += 1
                }
            }
        }
        XCTAssertEqual(geprueft, 5 * 3 * 5, "die Tabelle ist nicht leer gelaufen")
        // Gegenprobe: die Rechnung ist nicht blind (Minuten lesbar zaehlen mehr als nicht lesbare)
        let t1 = plaene[0].1
        let lesbar = HabitSourceLoader.fulfilledDays(t1, minutes: minutenTabelle[0].1, trackers: trackers, today: S.date("2026-12-09T20:00:00+01:00"), calendar: S.berlin)
        let offen = HabitSourceLoader.fulfilledDays(t1, minutes: nil, trackers: trackers, today: S.date("2026-12-09T20:00:00+01:00"), calendar: S.berlin)
        XCTAssertEqual(lesbar, [tag("2026-12-07"), tag("2026-12-09")], "7.12. (10 Min) und 9.12. (25 Min) sind erreicht, der 8.12. (9 Min) nicht")
        XCTAssertEqual(offen, [], "nicht lesbare Minuten: offen")
    }

    /// Verhalten (AC-22): Nicht Lesbares ist offen, gleichgueltig ob Minuten-Plan oder Mischplan: die Minuten-Tage fehlen, die Gewohnheits-
    /// Tage stehen.
    func testNichtLesbareMinutenSindImReiterOffen() {
        let dehnen = yesNo(erfolge: ["2026-12-09"])
        let plan = S.plan("claude.offen", start: "2026-12-07", stages: [.meditation(days: 2, minutes: 5), .tracker(days: 3, a2)])
        let tage = HabitSourceLoader.fulfilledDays(plan, minutes: nil, trackers: [dehnen], today: heute, calendar: S.berlin)
        XCTAssertEqual(tage, [tag("2026-12-09")], "nur der Gewohnheits-Tag ist erreicht, die Minuten-Tage sind offen")
    }

    // MARK: - keine Abfrage ohne Minuten-Ziel

    /// Verhalten (AC-22): Ohne Minuten-Ziel bleibt die Abfrage ungenutzt; mit Minuten-Ziel genau eine Abfrage ab dem fruehesten Starttag.
    func testKeineAbfrageOhneMinutenZiel() async {
        let ohne = [S.plan("claude.a", start: "2026-12-05", stages: [.impulses(["a"]), .tracker(days: 2, a2)]),
                    S.plan("claude.b", start: "2026-12-06", stages: [.impulses(["a", "b"])])]
        let abfrage = Abfrage()
        let loader = abfrage.lader()
        if let von = HabitSourceLoader.firstMinuteDay(ohne, today: heute, calendar: S.berlin) {
            _ = await loader.minutes(from: von, today: heute, calendar: S.berlin)
        }
        XCTAssertEqual(abfrage.aufrufe.count, 0, "kein Minuten-Ziel: nie nach Health fragen")
        let mit = ohne + [S.plan("claude.c", start: "2026-12-04", stages: [.meditation(days: 3, minutes: 5)])]
        if let von = HabitSourceLoader.firstMinuteDay(mit, today: heute, calendar: S.berlin) {
            _ = await loader.minutes(from: von, today: heute, calendar: S.berlin)
        }
        XCTAssertEqual(abfrage.aufrufe.count, 1)
        XCTAssertEqual(abfrage.aufrufe.first?.from, tag("2026-12-04"))
    }

    // MARK: - #337: Minuten aus dem App-Tagebuch (AC-5, AC-6)

    private var ersterTag: String { S.tag("2026-12-09", plus: -89) }   // ältester der 90 Tage

    private func tagebuch(_ eintraege: [(SessionDiaryEntry.Kind, String, Int)]) -> UserDefaults {
        let name = "HabitSourceLoaderTests.diary.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        // Roh geschrieben (nicht über record), damit nichts bereinigt wird.
        let liste = eintraege.map { art, zeit, sekunden in
            SessionDiaryEntry(id: UUID(), startedAt: S.date(zeit), kind: art, programId: nil, durationSeconds: sekunden, completed: true)
        }
        d.set(try? JSONEncoder().encode(liste), forKey: SessionDiary.key)
        return d
    }

    private func ausTagebuch(_ d: UserDefaults) async -> Minutes? {
        await HabitSourceLoader.diary(d).minutes(from: tag(ersterTag), today: heute, calendar: S.berlin)
    }

    /// Verhalten (AC-1, AC-7): Meditation und Atemübung zählen als Meditation, Workout als Workout; je Tag wird erst in Sekunden
    /// summiert und dann abgerundet (3 mal 40 s = 2 Minuten, 2 mal 59 s = 1 Minute).
    func testTagebuchSummiertErstUndRundetDann() async {
        let d = tagebuch([(.meditation, "2026-12-07T08:00:00+01:00", 40), (.breath, "2026-12-07T09:00:00+01:00", 40),
                          (.meditation, "2026-12-07T10:00:00+01:00", 40),
                          (.workout, "2026-12-08T08:00:00+01:00", 600), (.meditation, "2026-12-08T09:00:00+01:00", 59),
                          (.breath, "2026-12-08T10:00:00+01:00", 59)])
        let m = await ausTagebuch(d)
        XCTAssertEqual(m?[tag("2026-12-07")]?.meditation, 2, "40+40+40 s = 120 s = 2 Minuten, nicht 3 mal 0")
        XCTAssertEqual(m?[tag("2026-12-07")]?.workout ?? 0, 0)
        XCTAssertEqual(m?[tag("2026-12-08")]?.meditation, 1, "118 s = 1 Minute")
        XCTAssertEqual(m?[tag("2026-12-08")]?.workout, 10)
    }

    /// Verhalten (AC-7): Der Tag ist der Beginn der Einheit: 23:50 Uhr gehört zum Tag davor, auch wenn sie in den nächsten läuft.
    func testTagebuchTagIstDerBeginnDerEinheit() async {
        let d = tagebuch([(.meditation, "2026-12-07T23:50:00+01:00", 1200), (.meditation, "2026-12-08T00:10:00+01:00", 300)])
        let m = await ausTagebuch(d)
        XCTAssertEqual(m?[tag("2026-12-07")]?.meditation, 20)
        XCTAssertEqual(m?[tag("2026-12-08")]?.meditation, 5)
    }

    /// Verhalten (AC-5): Es zählen heute und die 89 Tage davor: der älteste Tag zählt, der Tag davor nicht.
    func testTagebuchGrenzeAmAeltestenTag() async {
        let davor = S.tag("2026-12-09", plus: -90)
        let d = tagebuch([(.meditation, "\(ersterTag)T00:30:00+01:00", 600), (.meditation, "\(davor)T12:00:00+01:00", 900)])
        let m = await ausTagebuch(d)
        XCTAssertEqual(m?[tag(ersterTag)]?.meditation, 10, "der älteste der 90 Tage zählt")
        XCTAssertEqual(m?[tag(davor)]?.meditation ?? 0, 0, "ein Tag davor zählt nicht")
    }

    /// Verhalten (AC-6): Fehlender Schlüssel und leere Liste heißen "nichts getan" (leer, nicht nil); unlesbar heißt unbekannt (nil).
    func testTagebuchLeerUnlesbarUndVoll() async {
        let name = "HabitSourceLoaderTests.diary.leer.\(UUID().uuidString)"
        let leer = UserDefaults(suiteName: name)!
        leer.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        let fehlt = await ausTagebuch(leer)
        XCTAssertNotNil(fehlt, "fehlender Schlüssel: leer, nicht nil")
        XCTAssertEqual(fehlt?.count, 0)

        let liste = await ausTagebuch(tagebuch([]))
        XCTAssertNotNil(liste, "leere Liste: leer, nicht nil")
        XCTAssertEqual(liste?.count, 0)

        let kaputt = tagebuch([])
        kaputt.set(Data("kein json {".utf8), forKey: SessionDiary.key)
        let nichts = await ausTagebuch(kaputt)
        XCTAssertNil(nichts, "unlesbar: unbekannt")

        let tausend = tagebuch((0..<1000).map { (.meditation, "2026-12-08T08:00:00+01:00", 60 + $0) })
        let voll = await ausTagebuch(tausend)
        XCTAssertNil(voll, "volles Tagebuch (1000 Einträge): ältere Tage können fehlen, also unbekannt")

        let fast = tagebuch((0..<999).map { (.meditation, "2026-12-08T08:00:00+01:00", 60 + $0) })
        let ok = await ausTagebuch(fast)
        XCTAssertNotNil(ok, "999 Einträge sind noch lesbar")
    }

    // MARK: - #337: Stufen vor dem ältesten Tag entfallen (AC-5)

    private func summenAb(_ plan: ClaudeStoredChallenge, _ m: Minutes?, trackers: [Tracker] = [], oldest: String?) -> [HabitSourceLoader.StageSum] {
        HabitSourceLoader.stageSums(plan, minutes: m, trackers: trackers, today: heute, calendar: S.berlin, oldest: oldest.map { tag($0) })
    }

    /// Verhalten (AC-5): Beginnt die Minuten-Stufe genau am ältesten Tag, steht ihre Summe da; beginnt sie einen Tag davor, entfällt sie.
    func testMinutenStufeGrenzeGenauAmAeltestenTag() {
        let m = minuten([ersterTag: 10, S.tag(ersterTag, plus: 1): 10])
        let genau = S.plan("claude.grenze", start: ersterTag, stages: [.meditation(days: 5, minutes: 10)])
        XCTAssertEqual(summenAb(genau, m, oldest: ersterTag), [summe(0, 2, 5)])
        let davor = S.plan("claude.davor", start: S.tag(ersterTag, plus: -1), stages: [.meditation(days: 5, minutes: 10)])
        XCTAssertEqual(summenAb(davor, m, oldest: ersterTag), [], "ein Tag vor dem ältesten: keine Summe")
    }

    /// Verhalten (AC-5): Maßgeblich ist der erste Tag der Stufe, nicht des Plans; Ziel-Stufen auf eine Gewohnheit sind nicht betroffen;
    /// ohne `oldest` bleibt alles wie bisher.
    func testStufeZaehltNachIhremErstenTagUndGewohnheitenBleiben() {
        let m = minuten([ersterTag: 10])
        // Plan beginnt 3 Tage vor dem ältesten Tag; Stufe 1 (nach 2 Impuls-Tagen) beginnt einen Tag davor, Stufe 2 genau am ältesten Tag.
        let plan = S.plan("claude.stufen", start: S.tag(ersterTag, plus: -3),
                          stages: [.impulses(["a", "b"]), .meditation(days: 1, minutes: 5), .meditation(days: 2, minutes: 10)])
        XCTAssertEqual(summenAb(plan, m, oldest: ersterTag).map(\.stage), [2], "Stufe 1 beginnt vor dem ältesten Tag und entfällt")
        let dehnen = yesNo()
        let gew = S.plan("claude.gewohnheit-alt", start: S.tag(ersterTag, plus: -3), stages: [.tracker(days: 5, a2)])
        XCTAssertEqual(summenAb(gew, m, trackers: [dehnen], oldest: ersterTag).map(\.stage), [0], "Gewohnheits-Ziel ist nicht betroffen")
        XCTAssertEqual(summenAb(plan, m, oldest: nil).map(\.stage), [1, 2], "ohne oldest wie bisher")
    }

    // MARK: - #337: Rückblick meldet unbekannt statt nicht geschafft (AC-5)

    /// Verhalten (AC-5): Ein beendeter Plan, dessen Minuten-Stufe vor dem ältesten der 90 Tage begann, hat keine Summe in der Abschrift
    /// (unbekannt); beginnt sie genau am ältesten Tag, steht sie da.
    func testRueckblickOhneSummeVorDemAeltestenTag() {
        func ziele(start: String) -> [[String: Any]]? {
            let plan = S.plan("claude.alt", start: start, stages: [.meditation(days: 5, minutes: 10)])
            let ende = ClaudeEndedChallenge(challenge: plan, ended: S.tag(ersterTag, plus: 3))
            let liste = HabitTranscript.challenges([], ended: [ende], trackers: [], minutes: minuten([ersterTag: 10]),
                                                   now: heute, calendar: S.berlin)
            let e = liste.first { $0["id"] as? String == "claude.alt" }
            return (e?["progress"] as? [String: Any])?["goals"] as? [[String: Any]]
        }
        XCTAssertNil(ziele(start: S.tag(ersterTag, plus: -1)), "Stufe begann vor dem ältesten Tag: keine Summe (unknown), nicht 0")
        let da = ziele(start: ersterTag)
        XCTAssertEqual(da?.count, 1, "beginnt die Stufe genau am ältesten Tag, steht die Summe da")
        XCTAssertEqual(da?.first?["met"] as? Int, 1)
    }
}

