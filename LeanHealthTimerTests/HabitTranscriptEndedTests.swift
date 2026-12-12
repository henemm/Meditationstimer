//
//  HabitTranscriptEndedTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #267 (S13e, Epic #160), Durchgang D5, AC-23: Ein vor dem letzten Tag beendeter Stufenplan bleibt in der Abschrift.
//  Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-23, Implementation Details 7).
//  Neue Schnittstelle (der Developer baut sie genau so):
//    struct ClaudeEndedChallenge: Codable, Equatable { var challenge: ClaudeStoredChallenge; var ended: String }   // ClaudeStore.swift, ended = JJJJ-MM-TT Ortszeit
//    ClaudeStore.endedChallengesKey = "claudeEndedChallenges"
//    ClaudeStore.loadEndedChallenges(from: UserDefaults) -> [ClaudeEndedChallenge]
//    ClaudeStore.endChallenge(itemId:in:center:now: Date = Date(), calendar: Calendar = .current)   // legt zusaetzlich den beendeten Eintrag ab
//    HabitTranscript.challenges(_ plans:, ended: [ClaudeEndedChallenge] = [], trackers:, minutes:, now:, calendar:)
//    TranscriptBuilder.build(... challenges:, ended: [ClaudeEndedChallenge] = [], minutes:, ...)
//  Feste Uhr, Kalender Europe/Berlin. Die Beispieldatei habits-beendet.json ist von Hand geschrieben und wird hier als JSON verglichen.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class HabitTranscriptEndedTests: XCTestCase {

    private typealias S = TranscriptTestSupport
    private typealias Json = PlanJson

    private let jetzt = "2026-12-09T20:00:00+01:00"
    private let keineSerien = TranscriptStreaks(meditation: .init(current: 0, longest: 0), workout: .init(current: 0, longest: 0))

    private var container: ModelContainer!
    private var context: ModelContext!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        try neueUmgebung()
    }

    private func neueUmgebung() throws {
        container = try CardTestSupport.makeContainer()
        context = ModelContext(container)
        let suite = "HabitTranscriptEndedTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }
    }

    // MARK: - Helfer

    private func date(_ text: String) -> Date { S.date(text) }
    private func alleTracker() -> [Tracker] { (try? context.fetch(FetchDescriptor<Tracker>())) ?? [] }
    private func wurzel(_ d: Data) throws -> Json { try XCTUnwrap(try JSONSerialization.jsonObject(with: d) as? Json) }
    private func ids(_ liste: [Json]) -> [String] { liste.compactMap { $0["id"] as? String } }
    private func tage(_ e: Json) -> [Json] { ((e["progress"] as? Json)?["days"] as? [Json]) ?? [] }
    private func summen(_ e: Json) -> [Json]? { (e["progress"] as? Json)?["goals"] as? [Json] }

    private func plan(_ id: String, title: String? = nil, start: String, tage n: Int = 5) -> ClaudeStoredChallenge {
        S.plan(id, title: title ?? "Plan \(id)", start: start, stages: [.impulses((1...n).map { "Tag \($0)" })])
    }

    private func beendet(_ p: ClaudeStoredChallenge, _ ended: String) -> ClaudeEndedChallenge { ClaudeEndedChallenge(challenge: p, ended: ended) }

    private func liste(_ laufend: [ClaudeStoredChallenge] = [], ended: [ClaudeEndedChallenge], minutes: HabitSourceLoader.Minutes? = nil,
                       now: String? = nil) -> [Json] {
        HabitTranscript.challenges(laufend, ended: ended, trackers: alleTracker(), minutes: minutes, now: date(now ?? jetzt), calendar: S.berlin)
    }

    private func baue(laufend: [ClaudeStoredChallenge], ended: [ClaudeEndedChallenge]) -> Data {
        TranscriptBuilder.build(sets: [], presets: [], claudeExercises: [], log: [], diary: [], streaks: keineSerien, trackers: alleTracker(),
                                challenges: laufend, ended: ended, minutes: nil, calendar: S.berlin, now: date(jetzt))
    }

    private func schreibeBeendete(_ liste: [ClaudeEndedChallenge]) throws {
        defaults.set(try JSONEncoder().encode(liste), forKey: ClaudeStore.endedChallengesKey)
    }

    private func beende(_ id: String, am tag: String, center: NotificationCenter? = NotificationCenter()) {
        ClaudeStore.endChallenge(itemId: id, in: defaults, center: center, now: date("\(tag)T20:00:00+01:00"), calendar: S.berlin)
    }

    // MARK: - Beenden legt den Plan mit Tag ab (AC-23)

    /// Verhalten (AC-23): "Challenge beenden" nimmt den Plan aus dem Reiter (`loadChallenges`) und legt ihn mit dem Tag des Beendens
    /// (JJJJ-MM-TT Ortszeit, auch spaet abends) unter eigenem Schluessel ab; die gemeldete `claudeStoreDidChange` kommt genau einmal.
    func testBeendenLegtPlanMitTagAbUndLaesstReiterUnveraendert() throws {
        let a = plan("claude.a", start: "2026-12-05"), b = plan("claude.b", start: "2026-12-06")
        try S.lege([a, b], in: defaults)
        let zentrale = NotificationCenter()
        var meldungen = 0
        let beobachter = zentrale.addObserver(forName: .claudeStoreDidChange, object: nil, queue: nil) { _ in meldungen += 1 }
        defer { zentrale.removeObserver(beobachter) }
        ClaudeStore.endChallenge(itemId: "claude.a", in: defaults, center: zentrale, now: date("2026-12-07T23:30:00+01:00"), calendar: S.berlin)
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), ["claude.b"], "der Reiter zeigt ihn nicht mehr")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults), [ClaudeEndedChallenge(challenge: a, ended: "2026-12-07")])
        XCTAssertEqual(meldungen, 1, "genau eine Meldung")
        XCTAssertNotNil(defaults.data(forKey: ClaudeStore.endedChallengesKey), "eigener Schluessel")
        XCTAssertNotEqual(ClaudeStore.endedChallengesKey, ClaudeStore.challengesKey)
    }

    /// Verhalten (AC-23): Unbekannte Kennung: nichts abgelegt, nichts gemeldet. Gegenprobe: die Liste ist ohne Beenden leer.
    func testUnbekannteKennungLegtNichtsAb() throws {
        try S.lege([plan("claude.a", start: "2026-12-05")], in: defaults)
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults), [], "Voraussetzung: ohne Beenden ist die Liste leer")
        beende("claude.gibtsnicht", am: "2026-12-07")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults), [])
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).count, 1)
    }

    /// Verhalten (AC-23): Wird derselbe Plan erneut geliefert und erneut beendet, steht nur der neue Eintrag da (erneut beendet ersetzt den alten).
    func testErneutBeendenErsetztDenAltenEintrag() throws {
        let a = plan("claude.a", start: "2026-12-05")
        try S.lege([a], in: defaults)
        beende("claude.a", am: "2026-12-06")
        try S.lege([a], in: defaults)   // erneute Lieferung stellt den Rahmen wieder her (#210)
        beende("claude.a", am: "2026-12-08")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults), [ClaudeEndedChallenge(challenge: a, ended: "2026-12-08")])
    }

    /// Verhalten (AC-23): Beim Schreiben fallen abgelaufene beendete Eintraege weg: letzter Tag + 90 Tage liegt vor heute. Grenze: genau 90 Tage bleibt.
    func testAufraeumenEntferntAbgelaufeneMitGrenze() throws {
        let abgelaufen = plan("claude.alt", start: "2026-09-07", tage: 1)    // letzter Tag 07.09. + 90 = 06.12. < 07.12.
        let grenze = plan("claude.grenze", start: "2026-09-08", tage: 1)      // 08.09. + 90 = 07.12. = heute: bleibt
        try schreibeBeendete([beendet(abgelaufen, "2026-09-07"), beendet(grenze, "2026-09-08")])
        let neu = plan("claude.neu", start: "2026-12-05")
        try S.lege([neu], in: defaults)
        beende("claude.neu", am: "2026-12-07")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults).map(\.challenge.claude.itemId).sorted(), ["claude.grenze", "claude.neu"])
    }

    /// Verhalten (AC-23): Die Liste haelt hoechstens 20; der neu beendete Plan ist dabei.
    func testListeHaeltHoechstensZwanzig() throws {
        let alle = (1...20).map { beendet(plan(String(format: "claude.e%02d", $0), start: "2026-12-01", tage: 9), "2026-12-02") }
        try schreibeBeendete(alle)
        try S.lege([plan("claude.neu", start: "2026-12-05")], in: defaults)
        beende("claude.neu", am: "2026-12-07")
        let ids = ClaudeStore.loadEndedChallenges(from: defaults).map(\.challenge.claude.itemId)
        XCTAssertEqual(ids.count, 20)
        XCTAssertTrue(ids.contains("claude.neu"))
    }

    // MARK: - Abschrift: eingefroren auf den Tag des Beendens (AC-23)

    /// Verhalten (AC-23): Der beendete Plan steht in der Abschrift mit `ended` und seinem Stand bis zu diesem Tag (erledigte Tage mit Notiz,
    /// der Tag des Beendens ohne Antwort offen); Eintraege im versteckten Tracker danach (08.12.) und "heute" (09.12.) aendern nichts.
    func testBeendeterPlanIstAufDenTagDesBeendensEingefroren() throws {
        let p = plan("claude.abende", title: "Fuenf Abende", start: "2026-12-05")
        S.antworte(p, at: date("2026-12-05T18:00:00+01:00"), note: "Erster Abend", context: context)
        S.antworte(p, at: date("2026-12-06T18:00:00+01:00"), note: "Zweiter Abend", context: context)
        S.antworte(p, at: date("2026-12-08T18:00:00+01:00"), note: "Zu spaet", context: context)
        let e = try XCTUnwrap(liste(ended: [beendet(p, "2026-12-07")]).first, "beendeter Plan fehlt in der Abschrift")
        XCTAssertEqual(e["id"] as? String, "claude.abende")
        XCTAssertEqual(e["ended"] as? String, "2026-12-07")
        XCTAssertEqual(tage(e).compactMap { $0["date"] as? String }, ["2026-12-05", "2026-12-06", "2026-12-07"])
        XCTAssertEqual(tage(e).compactMap { $0["status"] as? String }, ["done", "done", "open"])
        XCTAssertEqual(tage(e).compactMap { $0["note"] as? String }, ["Erster Abend", "Zweiter Abend"], "die spaete Notiz zaehlt nicht")
    }

    /// Verhalten (AC-23): Spaetere Antworten aendern den Stand auch Tage spaeter nicht: derselbe Plan, gebaut an zwei verschiedenen Tagen
    /// nach dem Beenden, liefert Zeile fuer Zeile dasselbe.
    func testStandBleibtAnSpaeterenTagenUnveraendert() throws {
        let p = plan("claude.stabil", start: "2026-12-05")
        S.antworte(p, at: date("2026-12-05T18:00:00+01:00"), note: "Eins", context: context)
        let frueh = liste(ended: [beendet(p, "2026-12-06")], now: "2026-12-06T22:00:00+01:00")
        S.antworte(p, at: date("2026-12-09T18:00:00+01:00"), note: "Spaeter", context: context)
        let spaet = liste(ended: [beendet(p, "2026-12-06")], now: "2026-12-12T09:00:00+01:00")
        XCTAssertFalse(frueh.isEmpty)
        XCTAssertEqual(S.unterschiede(S.normal(spaet), S.normal(frueh)), [], "der beendete Plan darf sich nicht mehr aendern")
    }

    /// Verhalten (AC-23): War der Plan am Tag des Beendens schon abgeschlossen (alle drei Tage erledigt), steht er mit allen Tagen und `ended` da.
    func testSchonAbgeschlossenerPlanBehaeltAlleTage() throws {
        let p = plan("claude.fertig", start: "2026-12-05", tage: 3)
        for (i, tag) in ["05", "06", "07"].enumerated() { S.antworte(p, at: date("2026-12-\(tag)T18:00:00+01:00"), note: "N\(i)", context: context) }
        let e = try XCTUnwrap(liste(ended: [beendet(p, "2026-12-07")]).first)
        XCTAssertEqual(e["ended"] as? String, "2026-12-07")
        XCTAssertEqual(tage(e).compactMap { $0["status"] as? String }, ["done", "done", "done"])
    }

    /// Verhalten (AC-23): Summen einer Ziel-Stufe sind ebenfalls auf den Tag des Beendens eingefroren: Stufe 1 laeuft 06. bis 08.12.,
    /// beendet am 06.12.: 1 von 1, nicht 3 von 3, obwohl fuer 07. und 08.12. Minuten da sind.
    func testSummenSindAufDenTagDesBeendensEingefroren() throws {
        let p = S.plan("claude.ziel", start: "2026-12-05", stages: [.impulses(["Eins"]), .meditation(days: 3, minutes: 10)])
        S.antworte(p, at: date("2026-12-05T18:00:00+01:00"), note: "Start", context: context)
        let m: HabitSourceLoader.Minutes = [S.tagesbeginn("2026-12-06"): .init(meditation: 10, workout: 0),
                                            S.tagesbeginn("2026-12-07"): .init(meditation: 10, workout: 0),
                                            S.tagesbeginn("2026-12-08"): .init(meditation: 10, workout: 0)]
        let e = try XCTUnwrap(liste(ended: [beendet(p, "2026-12-06")], minutes: m).first)
        XCTAssertEqual(S.unterschiede(S.normal(summen(e) ?? []), S.normal([["stage": 1, "met": 1, "of": 1] as Json])), [])
        XCTAssertEqual(tage(e).compactMap { $0["date"] as? String }, ["2026-12-05"], "nur Impuls-Tage; das Ziel steht in goals")
    }

    // MARK: - Vorrang, Frist, Zahl (AC-23)

    /// Verhalten (AC-23): Liefert Claude denselben Plan neu (gleiche Kennung laufend und beendet), steht nur der laufende da, ohne `ended`.
    func testLaufenderPlanHatVorrangVorBeendetemGleicherKennung() throws {
        let laufend = plan("claude.same", title: "Neu geliefert", start: "2026-12-08")
        let alt = plan("claude.same", title: "Alt beendet", start: "2026-12-05")
        let l = liste([laufend], ended: [beendet(alt, "2026-12-06")])
        XCTAssertEqual(ids(l), ["claude.same"])
        XCTAssertEqual(l.first?["title"] as? String, "Neu geliefert")
        XCTAssertNil(l.first?["ended"], "der laufende Plan traegt kein ended")
    }

    /// Verhalten (AC-23): Zwei beendete mit gleicher Kennung: der juengste (spaeterer Tag des Beendens), in beiden Reihenfolgen der Liste.
    func testZweiBeendeteGleicherKennungErgebenDenJuengsten() throws {
        let alt = beendet(plan("claude.zwei", title: "Zuerst beendet", start: "2026-12-01"), "2026-12-03")
        let jung = beendet(plan("claude.zwei", title: "Zuletzt beendet", start: "2026-12-01"), "2026-12-05")
        for reihenfolge in [[alt, jung], [jung, alt]] {
            let l = liste(ended: reihenfolge)
            XCTAssertEqual(ids(l), ["claude.zwei"])
            XCTAssertEqual(l.first?["title"] as? String, "Zuletzt beendet")
            XCTAssertEqual(l.first?["ended"] as? String, "2026-12-05")
        }
    }

    /// Verhalten (AC-23): Frist wie bei laufenden Plaenen: letzter Tag + 90 Tage vor heute: nicht gemeldet; genau 90 Tage: gemeldet.
    func testAbgelaufenerBeendeterPlanWirdNichtGemeldet() throws {
        let alt = plan("claude.alt", start: "2026-09-09", tage: 1)       // 09.09. + 90 = 08.12. < 09.12.
        let grenze = plan("claude.grenze", start: "2026-09-10", tage: 1) // 10.09. + 90 = 09.12. = heute
        XCTAssertEqual(ids(liste(ended: [beendet(alt, "2026-09-09"), beendet(grenze, "2026-09-10")])), ["claude.grenze"])
    }

    /// Verhalten (AC-23): Hoechstens 20 zusammen mit den laufenden, es bleiben die mit dem spaetesten Starttag, aufsteigend nach Start.
    func testHoechstensZwanzigZusammenMitLaufenden() throws {
        let laufend = (1...12).map { plan(String(format: "claude.r%02d", $0), start: String(format: "2026-11-%02d", $0)) }
        let beendete = (1...12).map { beendet(plan(String(format: "claude.e%02d", $0), start: String(format: "2026-11-%02d", 12 + $0)), String(format: "2026-11-%02d", 12 + $0)) }
        let l = ids(liste(laufend, ended: beendete))
        XCTAssertEqual(l, (5...12).map { String(format: "claude.r%02d", $0) } + (1...12).map { String(format: "claude.e%02d", $0) })
    }

    /// Verhalten (AC-23): Ein unlesbarer oder fehlender Speicher der beendeten Plaene ist eine leere Liste, ohne Schreiben und ohne Absturz.
    func testFehlenderOderUnlesbarerSpeicherIstLeer() {
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults), [])
        defaults.set(Data("kein json".utf8), forKey: ClaudeStore.endedChallengesKey)
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults), [])
    }

    // MARK: - Beispieldatei (von Hand geschrieben)

    /// Verhalten (AC-23): Aus dem festen Bestand entsteht Feld fuer Feld die Datei habits-beendet.json: ein beendeter Plan (mit spaeter Antwort,
    /// die nicht zaehlt) und ein laufender Plan, zu dem es zusaetzlich einen beendeten Eintrag gleicher Kennung gibt (der nicht erscheint).
    func testFesterBestandGleichGoldendateiBeendet() throws {
        let c = S.plan("claude.plan-gold-c", title: "Fünf Abende", symbol: "🌙", start: "2026-12-05",
                       stages: [.impulses((1...5).map { "Tag \($0): Spüre den Abend." })])
        let d = S.plan("claude.plan-gold-d", title: "Morgenwind", symbol: "🌿", start: "2026-12-08",
                       stages: [.impulses((1...3).map { "Tag \($0): Spüre den Wind." })], deliveredAt: date("2026-12-05T10:00:00Z"))
        let dAlt = S.plan("claude.plan-gold-d", title: "Alt-Morgenwind", symbol: "🌿", start: "2026-12-05",
                          stages: [.impulses(["Alt 1", "Alt 2", "Alt 3"])], deliveredAt: date("2026-12-05T10:00:00Z"))
        S.antworte(c, at: date("2026-12-05T18:00:00+01:00"), note: "Erster Abend", context: context)
        S.antworte(c, at: date("2026-12-06T18:00:00+01:00"), note: "Zweiter Abend", context: context)
        S.antworte(c, at: date("2026-12-08T18:00:00+01:00"), note: "Zu spät", context: context)
        S.antworte(d, at: date("2026-12-08T21:00:00+01:00"), note: "Ruhig.", context: context)
        let ist = try wurzel(baue(laufend: [d], ended: [beendet(dAlt, "2026-12-06"), beendet(c, "2026-12-07")]))
        let golden = try S.datei("transcript/app-generated/habits-beendet.json")
        XCTAssertEqual(S.unterschiede(S.normal(ist), S.normal(golden)), [], "Abschrift weicht von habits-beendet.json ab")
        XCTAssertEqual(ist["generatedAt"] as? String, "2026-12-09T19:00:00Z")
    }

    /// Verhalten (AC-9): Der Vergleich ist nicht blind: ein fehlendes `ended` und ein anderer Tag in der Beispieldatei werden gemeldet.
    func testGegenprobeVergleichMeldetAbweichungInDerBeispieldatei() throws {
        let golden = try S.datei("transcript/app-generated/habits-beendet.json")
        XCTAssertEqual(S.unterschiede(S.normal(golden), S.normal(golden)), [])
        var liste = try XCTUnwrap(golden["challenges"] as? [Json])
        XCTAssertEqual(liste.first?["ended"] as? String, "2026-12-07", "Beispieldatei: der beendete Plan traegt ended")
        var ohne = golden, anders = golden
        var erster = liste[0]
        erster["ended"] = nil
        liste[0] = erster
        ohne["challenges"] = liste
        XCTAssertFalse(S.unterschiede(S.normal(golden), S.normal(ohne)).isEmpty, "fehlendes ended bleibt unbemerkt")
        erster["ended"] = "2026-12-06"
        liste[0] = erster
        anders["challenges"] = liste
        XCTAssertFalse(S.unterschiede(S.normal(golden), S.normal(anders)).isEmpty, "anderer Tag bleibt unbemerkt")
    }

    // MARK: - Unabhaengige Pruefung (Adversary F001 bis F003)

    /// Verhalten (AC-23, Adversary F001): Wird ein Plan beendet, der noch nicht begonnen hat (Tag des Beendens vor dem Starttag), steht er
    /// danach nicht in der Liste der beendeten Plaene (nie begonnen = nichts zu berichten, der Dienst lehnte die Abschrift sonst ab);
    /// der Rahmen ist trotzdem aus den laufenden entfernt. Rot heute: der Eintrag wird abgelegt.
    func testBeendenVorDemStarttagLegtKeinenEintragAb() throws {
        let a = plan("claude.spaet", start: "2026-12-10"), b = plan("claude.bleibt", start: "2026-12-05")
        try S.lege([a, b], in: defaults)
        beende("claude.spaet", am: "2026-12-08")
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), ["claude.bleibt"], "Rahmen ist aus den laufenden entfernt")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults), [], "nie begonnen: kein Eintrag bei den beendeten")
    }

    /// Verhalten (AC-23, Adversary F001): Grenzfall: Beenden am Starttag selbst ist gueltig und legt den Eintrag ab (Gegenprobe zu oben).
    func testBeendenAmStarttagLegtEintragAb() throws {
        let a = plan("claude.starttag", start: "2026-12-08")
        try S.lege([a], in: defaults)
        beende("claude.starttag", am: "2026-12-08")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults), [ClaudeEndedChallenge(challenge: a, ended: "2026-12-08")])
    }

    /// Verhalten (AC-23, Adversary F002): `endChallenge` ohne `now:` nimmt die App-Uhr `AppClock.now`, nicht `Date()`; sonst ginge der
    /// Tag des Beendens in UI-Tests mit fester Uhr falsch. Ein Unit-Test kann die App-Uhr nicht ohne Startargumente verstellen
    /// (sie folgt ohne `uitest-now` der echten Zeit, beide Wege waeren ununterscheidbar); deshalb statische Pruefung des Quelltexts
    /// von ClaudeStore.swift auf den Vorgabewert `now: Date = AppClock.now` in der Signatur von `endChallenge` (Leerraum egal).
    func testEndChallengeNimmtVorgabeUhrAppClock() throws {
        let quelle = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Meditationstimer iOS/Models/ClaudeStore.swift")
        let text = try String(contentsOf: quelle, encoding: .utf8)
        let muster = #"func\s+endChallenge\s*\([^)]*\bnow\s*:\s*Date\s*=\s*AppClock\.now\b"#
        XCTAssertNotNil(text.range(of: muster, options: .regularExpression), "endChallenge braucht den Vorgabewert now: Date = AppClock.now")
    }

    private func nimmZurueck(_ id: String, _ nummer: String) throws {
        let json: Json = ["format": "hhhaven.delivery/1", "deliveryId": nummer, "source": "claude", "createdAt": "2026-12-09T10:15:00Z",
                          "why": "Zurueck.", "items": [["kind": "withdrawal", "itemId": id] as Json]]
        let d = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
        _ = ClaudeStore.apply(d, in: defaults, lastSnapshotAt: nil, now: date(jetzt), center: NotificationCenter())
    }

    /// Verhalten (AC-23, Adversary F003a): Nimmt Claude einen bereits beendeten Plan zurueck, verschwindet sein Eintrag aus der Liste
    /// der beendeten Plaene, und die Abschrift fuehrt ihn nicht mehr. Ein anderer beendeter Plan bleibt. Rot heute: Eintrag bleibt.
    func testRuecknahmeEntferntBeendetenPlanAusListeUndAbschrift() throws {
        let a = plan("claude.weg", start: "2026-12-05"), b = plan("claude.anderer", start: "2026-12-05"), rest = plan("claude.rest", start: "2026-12-05")
        try S.lege([a, b, rest], in: defaults)
        beende("claude.weg", am: "2026-12-07")
        beende("claude.anderer", am: "2026-12-07")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults).count, 2, "Voraussetzung: beide beendet")
        try nimmZurueck("claude.weg", "w-ended-1")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults).map(\.challenge.claude.itemId), ["claude.anderer"])
        let laufend = ClaudeStore.loadChallenges(from: defaults)
        let l = HabitTranscript.challenges(laufend, ended: ClaudeStore.loadEndedChallenges(from: defaults), trackers: alleTracker(), minutes: nil,
                                           now: date(jetzt), calendar: S.berlin)
        XCTAssertFalse(ids(l).contains("claude.weg"), "zurueckgenommener Plan nicht mehr in der Abschrift")
        XCTAssertTrue(ids(l).contains("claude.anderer"))
    }

    /// Verhalten (AC-23, Adversary F003b): Beendet, dann derselbe Plan neu geliefert (laufend), dann zurueckgenommen: weder laufend noch
    /// beendet, die Abschrift fuehrt ihn gar nicht. Rot heute: der alte beendete Eintrag taucht nach der Ruecknahme wieder auf.
    func testRuecknahmeNachNeulieferungLaesstPlanGanzVerschwinden() throws {
        let a = plan("claude.neu", start: "2026-12-05"), rest = plan("claude.rest", start: "2026-12-05")
        try S.lege([a, rest], in: defaults)
        beende("claude.neu", am: "2026-12-07")
        try S.lege([a, rest], in: defaults)   // Neulieferung stellt den laufenden Rahmen wieder her (#210)
        try nimmZurueck("claude.neu", "w-ended-2")
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), ["claude.rest"], "nicht mehr laufend")
        XCTAssertEqual(ClaudeStore.loadEndedChallenges(from: defaults).map(\.challenge.claude.itemId), [], "und nicht beendet")
        let l = HabitTranscript.challenges(ClaudeStore.loadChallenges(from: defaults), ended: ClaudeStore.loadEndedChallenges(from: defaults),
                                           trackers: alleTracker(), minutes: nil, now: date(jetzt), calendar: S.berlin)
        XCTAssertFalse(ids(l).contains("claude.neu"))
    }
}
