//
//  HabitTranscriptTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #267 (S13e, Epic #160), Durchgang D1: Die Abschrift der App traegt Gewohnheiten mit Antworten.
//  Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-1, AC-2, AC-5, AC-6, AC-8, AC-10 bis AC-13).
//  Schnittstelle: DOCS/context/feat-267-schnittstelle-d1.md.
//
//  Getestete API (Festlegung der Schnittstelle, noch nicht im App-Code):
//    HabitTranscript.items(_ trackers:, now:, calendar:, window:) -> [[String: Any]]       (Datei HabitTranscript.swift)
//    TranscriptBuilder.build(sets:presets:claudeExercises:log:diary:streaks:trackers:calendar:now:)
//        trackers nil = Schluessel fehlt (alte Goldendateien bleiben gleich), [] = leere Liste
//
//  Feste Uhr und fester Kalender (Europe/Berlin, Wochenbeginn Montag) ueberall, nie die echte Zeit.
//  Beispielpaare unter Contracts/transcript/rueckweg/<art>.json schreibt der Dienst-Agent; hier werden sie nur gelesen.
//
//  Entscheidungen, wo die Schnittstelle offen laesst (im Bericht genannt):
//   - Levels-Antworten im Paar: `level` (Name der Stufe) oder `value` als nullbasierter Index in `levels` der Lieferung.
//   - Vermeiden: Tage ab dem Kalendertag von `deliveredAt` der Herkunft bis einschliesslich heute.
//   - Reihenfolge bei mehr als 50: Claude, NoAlc, Rest; innerhalb jeder Gruppe nach `displayOrder`.
//   - Gewohnheit von Claude traegt `revision`, `state` (active), `deliveredAt` (kein `why`, wie die Paare), Karte als `card` ohne `mode`.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

private let keineSerien = TranscriptStreaks(meditation: .init(current: 0, longest: 0),
                                            workout: .init(current: 0, longest: 0))

@MainActor
final class HabitTranscriptTests: XCTestCase {

    private typealias Json = [String: Any]

    /// Arten, die der App-Test noch nicht prueft: nur noch selbstfuellende Karten (offen bis D4); Impuls, Frage und Ziel gehoeren seit D3 dazu.
    private static let offenBisD4: Set<String> = ["auto"]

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
        let suite = "HabitTranscriptTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }
        gateway = ClaudeTrackerGateway(context: context)
    }

    // MARK: - Zeit

    private static let berlin: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.locale = Locale(identifier: "de_DE")
        return c
    }()

    private func date(_ text: String, file: StaticString = #filePath, line: UInt = #line) -> Date {
        guard let d = ISO8601DateFormatter().date(from: text) else {
            XCTFail("kein Zeitpunkt: \(text)", file: file, line: line)
            return Date(timeIntervalSince1970: 0)
        }
        return d
    }

    private func utcText(_ d: Date) -> String {
        let f = ISO8601DateFormatter()
        f.timeZone = TimeZone(identifier: "UTC")!
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: d)
    }

    // MARK: - Lieferungen und Eintraege

    private func item(_ id: String, _ name: String, rev: Int = 1, symbol: String = "🙂", type: String = "good",
                      _ extra: Json) -> Json {
        var j: Json = ["kind": "tracker", "itemId": id, "revision": rev, "name": name, "symbol": symbol, "type": type]
        j.merge(extra) { _, new in new }
        return j
    }

    private func skala(_ id: String, _ name: String = "Schlaf-Check", rev: Int = 1, rhythm: Bool = true) -> Json {
        var extra: Json = ["text": "Wie erholt bist du aufgewacht?", "answer": ["type": "scale", "note": true] as Json,
                           "fulfilled": ["rule": "entered"] as Json]
        if rhythm { extra["rhythm"] = ["unit": "week", "times": 3] as Json }
        return item(id, name, rev: rev, symbol: "😴", extra)
    }

    @discardableResult
    private func nimmAn(_ items: [Json], now: String = "2026-12-05T10:00:00Z", file: StaticString = #filePath,
                        line: UInt = #line) throws -> ClaudeApplyResult {
        zaehler += 1
        let raw: Json = ["format": "hhhaven.delivery/2", "deliveryId": String(format: "00000000-0000-4000-8000-%012d", 7000 + zaehler),
                         "source": "claude", "createdAt": "2026-12-05T09:00:00Z", "why": "Golden-Probe", "items": items]
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        let result = ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: date(now), center: NotificationCenter(),
                                       trackerGateway: gateway)
        XCTAssertTrue(result == .applied || result == .noEffect, "Lieferung wird nicht angenommen: \(result)", file: file, line: line)
        return result
    }

    private func alleTracker() -> [Tracker] { (try? context.fetch(FetchDescriptor<Tracker>())) ?? [] }

    private func tracker(_ itemId: String, file: StaticString = #filePath, line: UInt = #line) throws -> Tracker {
        try XCTUnwrap(alleTracker().first { $0.claudeOrigin?.itemId == itemId }, "Gewohnheit \(itemId) fehlt", file: file, line: line)
    }

    @discardableResult
    private func eigener(_ name: String, icon: String = "💧", mode: TrackingMode = .counter, type: TrackerType = .good,
                         id: UUID = UUID(), order: Int = 0) -> Tracker {
        let t = Tracker(id: id, name: name, icon: icon, type: type, trackingMode: mode, displayOrder: order)
        context.insert(t)
        return t
    }

    // MARK: - Antworten

    private func logge(_ t: Tracker, _ at: String, value: Int? = nil, note: String? = nil, trigger: String? = nil,
                       location: String? = nil) {
        _ = TrackerManager.shared.logEntry(for: t, value: value, note: note, trigger: trigger, location: location,
                                           timestamp: date(at), in: context)
    }

    private func antworte(_ t: Tracker, _ at: String, level: Int? = nil, note: String? = nil, calendar: Calendar = berlin,
                          file: StaticString = #filePath, line: UInt = #line) {
        let writer = CardAnswerWriter(context: context)
        let ok = level != nil ? writer.answer(tracker: t, level: level, note: note, now: date(at), calendar: calendar)
                              : writer.answerNote(tracker: t, note: note, now: date(at), calendar: calendar)
        XCTAssertTrue(ok, "Antwort wird nicht gespeichert", file: file, line: line)
    }

    /// Direkter Eintrag ohne Schreibweg der Karte (Massendaten).
    private func roh(_ t: Tracker, _ at: Date, value: Int?, note: String?) {
        let log = TrackerLog(timestamp: at, value: value, note: note, tracker: t)
        context.insert(log)
        t.logs.append(log)
    }

    // MARK: - Aufruf

    private func items(_ trackers: [Tracker]? = nil, now: String, window: Int = 90, calendar: Calendar = berlin) -> [Json] {
        HabitTranscript.items(trackers ?? alleTracker(), now: date(now), calendar: calendar, window: window)
    }

    private func baue(_ trackers: [Tracker]?, now: String, diary: [SessionDiaryEntry] = [], calendar: Calendar = berlin) -> Data {
        TranscriptBuilder.build(sets: [], presets: [], claudeExercises: [], log: [], diary: diary, streaks: keineSerien,
                                trackers: trackers, calendar: calendar, now: date(now))
    }

    private func wurzel(_ d: Data) throws -> Json { try XCTUnwrap(try JSONSerialization.jsonObject(with: d) as? Json) }

    private func eintraege(_ d: Data) throws -> [Json] {
        try XCTUnwrap(try wurzel(d)["trackers"] as? [Json], "Schluessel trackers fehlt in der Abschrift")
    }

    private func eintrag(_ liste: [Json], _ id: String, file: StaticString = #filePath, line: UInt = #line) -> Json {
        guard let e = liste.first(where: { $0["id"] as? String == id }) else {
            XCTFail("Eintrag \(id) fehlt, vorhanden: \(liste.compactMap { $0["id"] as? String })", file: file, line: line)
            return [:]
        }
        return e
    }

    private func tage(_ e: Json) -> [Json] { ((e["progress"] as? Json)?["days"] as? [Json]) ?? [] }

    // MARK: - Vergleich (reine Funktion, liefert die Abweichungen als Text)

    private func normal(_ any: Any) -> Any { TranscriptTestSupport.normal(any) }

    private func unterschiede(_ ist: Any?, _ soll: Any?, _ pfad: String = "") -> [String] {
        TranscriptTestSupport.unterschiede(ist, soll, pfad)
    }

    // MARK: - Dateien

    private static let vertragsordner = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
        .appendingPathComponent("../Contracts").standardized

    private func datei(_ relativ: String) throws -> Json {
        let url = Self.vertragsordner.appendingPathComponent(relativ)
        let data = try Data(contentsOf: url)
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json, "\(relativ): kein JSON-Objekt")
    }

    /// Alle Arten aus dem Liefer-Schema: Antwortarten und Modi der Gewohnheit, Arten des Impulses, Ziel-Stufe.
    private func artenAusSchema() throws -> Set<String> {
        let schema = try datei("schema/delivery-v1.schema.json")
        let defs = try XCTUnwrap(schema["$defs"] as? Json)
        func props(_ name: String) throws -> Json {
            try XCTUnwrap((try XCTUnwrap(defs[name] as? Json))["properties"] as? Json, "Schema: \(name).properties fehlt")
        }
        func aufzaehlung(_ j: Json?, _ pfad: String) throws -> [String] {
            try XCTUnwrap((j?["enum"] as? [String]), "Schema: Aufzaehlung \(pfad) fehlt")
        }
        let tracker = try props("tracker")
        let modi = try aufzaehlung(tracker["mode"] as? Json, "tracker.mode")
        let antworten = try aufzaehlung(((tracker["answer"] as? Json)?["properties"] as? Json)?["type"] as? Json, "tracker.answer.type")
        let impuls = try aufzaehlung(try props("impulse")["kind"] as? Json, "impulse.kind")
        let inhalt = ((try props("stage")["content"] as? Json)?["properties"] as? Json)?["type"] as? Json
        let stufen = try aufzaehlung(inhalt, "stage.content.type").filter { $0 != "impulses" }
        return Set(modi + antworten + impuls + stufen)
    }

    // MARK: - Antworten je Art ins Modell schreiben (Paare)

    private func schreibe(_ art: String, _ t: Tracker, _ a: Json, _ cal: Calendar) throws {
        let at = try XCTUnwrap(a["at"] as? String, "answers[].at fehlt")
        let value = a["value"] as? Int, note = a["note"] as? String
        switch art {
        case "scale": antworte(t, at, level: value, note: note, calendar: cal)
        case "note": antworte(t, at, note: note, calendar: cal)
        case "counter": logge(t, at, value: value ?? 1)
        case "yesNo", "awareness", "avoidance": logge(t, at)
        case "levels":
            let stufen = try XCTUnwrap(t.levels, "Gewohnheit ohne Stufen")
            let byName = (a["level"] as? String).flatMap { n in stufen.first { $0.localizedLabel == n || $0.labelKey == n || $0.key == n } }
            let stufe = try XCTUnwrap(byName ?? value.flatMap { stufen.indices.contains($0) ? stufen[$0] : nil },
                                      "Antwort ohne passende Stufe: \(a)")
            logge(t, at, value: stufe.id)
        default: XCTFail("Art \(art) ist in D1 nicht vorgesehen")
        }
    }

    private func pruefePaar(_ art: String) throws {
        if ["impulse", "question", "goal"].contains(art) { return try pruefeStufenplanPaar(art) }
        try neueUmgebung()
        let p = try datei("transcript/rueckweg/\(art).json")
        XCTAssertEqual(p["art"] as? String, art, "\(art).json: Feld art stimmt nicht mit dem Dateinamen")
        var cal = Self.berlin
        cal.timeZone = try XCTUnwrap(TimeZone(identifier: try XCTUnwrap(p["timeZone"] as? String, "\(art): timeZone fehlt")))
        let now = try XCTUnwrap(p["now"] as? String, "\(art): now fehlt")
        let deliveredAt = try XCTUnwrap(p["deliveredAt"] as? String, "\(art): deliveredAt fehlt")
        let lieferung = try XCTUnwrap(p["delivery"] as? Json, "\(art): delivery fehlt")
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: lieferung))
        let result = ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: date(deliveredAt), center: NotificationCenter(),
                                       trackerGateway: gateway)
        XCTAssertEqual(result, .applied, "\(art): Lieferung wird nicht angenommen")
        let id = try XCTUnwrap(((lieferung["items"] as? [Json])?.first)?["itemId"] as? String, "\(art): itemId fehlt")
        let t = try tracker(id)
        for a in try XCTUnwrap(p["answers"] as? [Json], "\(art): answers fehlt") { try schreibe(art, t, a, cal) }

        let soll = try XCTUnwrap((p["transcript"] as? Json)?["trackers"], "\(art): transcript.trackers fehlt")
        let direkt = HabitTranscript.items(alleTracker(), now: date(now), calendar: cal, window: 90)
        XCTAssertEqual(unterschiede(normal(direkt), normal(soll)), [], "\(art): HabitTranscript.items weicht vom Paar ab")

        let data = TranscriptBuilder.build(sets: [], presets: [], claudeExercises: [], log: [], diary: [], streaks: keineSerien,
                                           trackers: alleTracker(), calendar: cal, now: date(now))
        XCTAssertEqual(unterschiede(try wurzel(data)["trackers"], normal(soll)), [],
                       "\(art): trackers der Abschrift weichen vom Paar ab")
    }

    /// Paar eines Stufenplans (impulse, question, goal): Lieferung ueber den echten Annahme-Weg, Antworten `done` ueber den Schreibweg
    /// der Karte (`ChallengeEntryWriter`), `skipped` bleibt ohne Eintrag, Antworten auf `builtin.noalc` ueber die Stufe des Gewohnheits-Eintrags.
    private func pruefeStufenplanPaar(_ art: String) throws {
        try neueUmgebung()
        let p = try datei("transcript/rueckweg/\(art).json")
        XCTAssertEqual(p["art"] as? String, art, "\(art).json: Feld art stimmt nicht mit dem Dateinamen")
        var cal = Self.berlin
        cal.timeZone = try XCTUnwrap(TimeZone(identifier: try XCTUnwrap(p["timeZone"] as? String, "\(art): timeZone fehlt")))
        let now = try XCTUnwrap(p["now"] as? String, "\(art): now fehlt")
        let deliveredAt = try XCTUnwrap(p["deliveredAt"] as? String, "\(art): deliveredAt fehlt")
        let lieferung = try XCTUnwrap(p["delivery"] as? Json, "\(art): delivery fehlt")
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: lieferung))
        let result = ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: date(deliveredAt), center: NotificationCenter(),
                                       trackerGateway: gateway)
        XCTAssertEqual(result, .applied, "\(art): Lieferung wird nicht angenommen")
        let plaene = ClaudeStore.loadChallenges(from: defaults)
        let plan = try XCTUnwrap(plaene.first, "\(art): kein Stufenplan angenommen")
        var noAlc: Tracker?
        for a in try XCTUnwrap(p["answers"] as? [Json], "\(art): answers fehlt") {
            let at = date(try XCTUnwrap(a["at"] as? String, "\(art): answers[].at fehlt"))
            if let ziel = a["tracker"] as? String {
                XCTAssertEqual(ziel, "builtin.noalc", "\(art): nur NoAlc ist als Ziel vorgesehen")
                let t = try noAlc ?? { () throws -> Tracker in
                    let neu = try XCTUnwrap(TrackerPreset.all.first { $0.name == "NoAlc" }).createTracker()
                    context.insert(neu)
                    return neu
                }()
                noAlc = t
                let name = try XCTUnwrap(a["level"] as? String, "\(art): level fehlt")
                let stufe = try XCTUnwrap(try XCTUnwrap(t.levels).first { $0.localizedLabel == name || $0.labelKey == name || $0.key == name },
                                          "\(art): NoAlc kennt die Stufe \(name) nicht")
                logge(t, a["at"] as? String ?? "", value: stufe.id)
            } else if a["status"] as? String == "done" {
                XCTAssertTrue(ChallengeEntryWriter(context: context).complete(
                    itemId: plan.claude.itemId, title: plan.title, symbol: plan.symbol, startDate: plan.startDate, days: plan.days,
                    day: at, note: a["note"] as? String, today: at, calendar: cal), "\(art): Antwort wird nicht gespeichert")
            } else {
                XCTAssertEqual(a["status"] as? String, "skipped", "\(art): unbekannte Antwort \(a)")
            }
        }
        let soll = try XCTUnwrap((p["transcript"] as? Json)?["challenges"], "\(art): transcript.challenges fehlt")
        let direkt = HabitTranscript.challenges(plaene, trackers: alleTracker(), minutes: nil, now: date(now), calendar: cal)
        XCTAssertEqual(unterschiede(normal(direkt), normal(soll)), [], "\(art): HabitTranscript.challenges weicht vom Paar ab")
        let data = TranscriptBuilder.build(sets: [], presets: [], claudeExercises: [], log: [], diary: [], streaks: keineSerien,
                                           trackers: alleTracker(), challenges: plaene, calendar: cal, now: date(now))
        XCTAssertEqual(unterschiede(try wurzel(data)["challenges"], normal(soll)), [], "\(art): challenges der Abschrift weichen vom Paar ab")
    }

    // MARK: - AC-1, AC-2: Paare und Vollstaendigkeit

    /// Verhalten (AC-2): Je Art, die die App in D1 meldet, gibt es ein Paar aus Lieferung, Antworten und erwarteter Abschrift;
    /// die App baut daraus Feld fuer Feld den erwarteten Eintrag.
    func testPaareJeArtErgebenErwarteteAbschrift() throws {
        let arten = try artenAusSchema().subtracting(Self.offenBisD4)
        XCTAssertFalse(arten.isEmpty, "Keine Arten aus dem Liefer-Schema gelesen")
        for art in arten.sorted() {
            try XCTContext.runActivity(named: "Art \(art)") { _ in try pruefePaar(art) }
        }
    }

    /// Verhalten (AC-2): Die Liste der Arten kommt aus Liefer-Schema und `felder.json`; jede Art hat eine Paardatei, die
    /// ausdrueckliche Liste `offenBisD4` nennt nur Arten, die es gibt; eine neue Art ohne Paar macht die Pruefung rot.
    func testJedeArtDesSchemasHatEinPaar() throws {
        let arten = try artenAusSchema()
        XCTAssertEqual(arten, ["scale", "note", "auto", "counter", "yesNo", "levels", "awareness", "avoidance", "impulse", "question", "goal"],
                       "Arten im Liefer-Schema weichen von der Annahme ab (neue Art braucht ein Paar)")
        XCTAssertTrue(Self.offenBisD4.isSubset(of: arten), "offenBisD4 nennt Arten, die es nicht gibt")
        let felder = try XCTUnwrap(try datei("../DOCS/vertrag/felder.json")["fields"] as? [Json], "felder.json: fields fehlt")
        let namen = Set(felder.compactMap { $0["name"] as? String })
        XCTAssertTrue(namen.isSuperset(of: ["answer", "kind", "rhythm"]), "felder.json kennt die Felder der Arten nicht: \(namen)")
        for art in arten.sorted() {
            let p = try datei("transcript/rueckweg/\(art).json")
            XCTAssertEqual(p["art"] as? String, art, "\(art).json: Feld art fehlt oder weicht ab")
            for schluessel in ["now", "timeZone", "deliveredAt", "delivery", "answers", "transcript", "history"] {
                XCTAssertNotNil(p[schluessel], "\(art).json: \(schluessel) fehlt")
            }
        }
    }

    // MARK: - AC-1: Goldendatei

    private static let goldenNow = "2026-12-08T00:30:00+01:00"   // 2026-12-07T23:30:00Z, kurz nach Mitternacht deutscher Zeit

    /// Fester Bestand der Goldendatei: alle sieben D1-Arten von Claude, zwei eigene Gewohnheiten, NoAlc.
    private func goldenBestand() throws {
        try neueUmgebung()
        try nimmAn([
            skala("claude.golden-skala"),
            item("claude.golden-notiz", "Dankbarkeit", symbol: "🙏",
                 ["text": "Wofür bist du dankbar?", "answer": ["type": "note"] as Json, "fulfilled": ["rule": "entered"] as Json]),
            item("claude.golden-zaehler", "Wasser", symbol: "💧", ["mode": "counter", "dailyGoal": 4]),
            item("claude.golden-janein", "Dehnen", symbol: "🤸", ["mode": "yesNo"]),
            item("claude.golden-stufen", "Einschlafen", symbol: "🌙", [
                "mode": "levels", "dayStartHour": 4,
                "levels": [["name": "Ruhig", "icon": "✅", "effect": "success"], ["name": "Unruhig", "icon": "⚠️", "effect": "needsGrace"],
                           ["name": "Schwer", "icon": "🔥", "effect": "breaksStreak"]] as [Json]]),
            item("claude.golden-wahrnehmen", "Autopilot bemerkt", symbol: "👀", type: "saboteur", ["mode": "awareness"]),
            item("claude.golden-vermeiden", "Handy beim Essen", symbol: "📵", type: "saboteur", ["mode": "avoidance"]),
        ])
        for (i, id) in ["skala", "notiz", "zaehler", "janein", "stufen", "wahrnehmen", "vermeiden"].enumerated() {
            try tracker("claude.golden-\(id)").displayOrder = i + 1
        }
        antworte(try tracker("claude.golden-skala"), "2026-12-07T20:00:00+01:00", level: 4, note: "Ruhig geschlafen")
        antworte(try tracker("claude.golden-skala"), "2026-12-08T00:10:00+01:00", level: 5, note: "Spät, aber gut")
        antworte(try tracker("claude.golden-notiz"), "2026-12-07T21:00:00+01:00", note: "Dankbar für die Sonne")
        let z = try tracker("claude.golden-zaehler")
        logge(z, "2026-12-06T10:00:00+01:00", value: 2)
        logge(z, "2026-12-06T15:00:00+01:00", value: 1)
        logge(z, "2026-12-07T09:00:00+01:00", value: 4)
        logge(try tracker("claude.golden-janein"), "2026-12-07T08:00:00+01:00")
        let s = try tracker("claude.golden-stufen")
        let ids = try XCTUnwrap(s.levels).map(\.id)
        logge(s, "2026-12-06T22:00:00+01:00", value: ids[1])
        logge(s, "2026-12-08T00:10:00+01:00", value: ids[0])     // vor 4 Uhr: gehoert zum 7.12.
        let w = try tracker("claude.golden-wahrnehmen")
        logge(w, "2026-12-07T10:00:00+01:00", note: "nicht senden", trigger: "Langeweile", location: "Büro")
        logge(w, "2026-12-07T18:00:00+01:00")
        logge(try tracker("claude.golden-vermeiden"), "2026-12-06T14:00:00+01:00")

        let wasser = eigener("Wasser", icon: "💧", id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A1")!, order: 10)
        wasser.dailyGoal = 8
        logge(wasser, "2026-12-07T09:00:00+01:00", value: 3, note: "geheim", trigger: "Durst", location: "Küche")
        eigener("Dehnen", icon: "figure.flexibility", mode: .yesNo, id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A2")!, order: 11)
        let noAlc = try XCTUnwrap(TrackerPreset.all.first { $0.name == "NoAlc" }).createTracker()
        noAlc.displayOrder = 5
        context.insert(noAlc)
        logge(noAlc, "2026-12-07T20:00:00+01:00", value: 0)
    }

    /// Entfernt, was von der Sprache des Testlaufs abhaengt (Stufennamen von NoAlc), und belegt, dass es da ist.
    private func ohneSprache(_ root: Json) -> Json {
        var r = root
        r["trackers"] = (root["trackers"] as? [Json])?.map { e -> Json in
            guard e["id"] as? String == "builtin.noalc" else { return e }
            var c = e
            c.removeValue(forKey: "levels")
            return c
        }
        return r
    }

    /// Verhalten (AC-1): Aus dem festen Bestand entsteht Feld fuer Feld die von Hand geschriebene Goldendatei habits.json
    /// (JSON-Vergleich, nicht byteweise); Bytes und Reihenfolge der Schluessel sind frei.
    func testFesterBestandGleichGoldendatei() throws {
        try goldenBestand()
        let data = baue(alleTracker(), now: Self.goldenNow)
        let ist = try wurzel(data)
        let golden = try datei("transcript/app-generated/habits.json")
        XCTAssertEqual(unterschiede(normal(ohneSprache(ist)), normal(ohneSprache(golden))), [], "Abschrift weicht von habits.json ab")
        XCTAssertEqual(ist["generatedAt"] as? String, "2026-12-07T23:30:00Z")
        let noAlc = eintrag(try eintraege(data), "builtin.noalc")
        XCTAssertEqual((noAlc["levels"] as? [Json])?.count, 3, "NoAlc traegt seine drei Stufen")
        XCTAssertEqual(noAlc["dayStartHour"] as? Int, 18)
        XCTAssertEqual(((noAlc["joker"]) as? Json)?["earnEveryDays"] as? Int, 7)
        XCTAssertNil(noAlc["progress"], "NoAlc ist keine Gewohnheit von Claude: keine Antworten")
    }

    /// Verhalten (AC-9): Der Vergleich ist nicht blind: derselbe Vergleich gegen einen absichtlich falschen Wert, eine
    /// fehlende und eine zusaetzliche Stelle meldet nachweislich eine Abweichung.
    func testGegenprobeVergleichMeldetAbweichung() throws {
        let golden = try datei("transcript/app-generated/habits.json")
        XCTAssertEqual(unterschiede(normal(golden), normal(golden)), [], "gleiche Daten duerfen keine Abweichung melden")
        var falsch = golden
        var liste = try XCTUnwrap(falsch["trackers"] as? [Json])
        var erster = liste[0]
        var fortschritt = try XCTUnwrap(erster["progress"] as? Json)
        var tageListe = try XCTUnwrap(fortschritt["days"] as? [Json])
        tageListe[0]["value"] = 3
        fortschritt["days"] = tageListe
        erster["progress"] = fortschritt
        liste[0] = erster
        falsch["trackers"] = liste
        XCTAssertFalse(unterschiede(normal(golden), normal(falsch)).isEmpty, "falscher Wert bleibt unbemerkt")
        var zuViel = golden
        zuViel["trackers"] = Array((golden["trackers"] as? [Json] ?? []).dropLast())
        XCTAssertFalse(unterschiede(normal(golden), normal(zuViel)).isEmpty, "fehlender Eintrag bleibt unbemerkt")
    }

    // MARK: - AC-5: Aendern und Zuruecknehmen

    /// Verhalten (AC-5): Aendert Claude eine beantwortete Gewohnheit, bleiben alle Tage mit Werten und Notizen und der neue Name
    /// steht dabei; nimmt Claude sie zurueck, bleibt die Gewohnheit in der App und geht als eigener Baustein ohne Antworten mit.
    func testAendernBehaeltTageZuruecknehmenEntferntAntworten() throws {
        try nimmAn([skala("claude.verlauf-a")])
        let t = try tracker("claude.verlauf-a")
        antworte(t, "2026-12-07T20:00:00+01:00", level: 4, note: "Montag gut")
        antworte(t, "2026-12-08T20:00:00+01:00", level: 2, note: "Dienstag müde")
        let spaet = "2026-12-09T08:00:00+01:00"
        let vorher = eintrag(items(now: spaet), "claude.verlauf-a")
        XCTAssertEqual(tage(vorher).compactMap { $0["value"] as? Int }, [4, 2])

        try nimmAn([skala("claude.verlauf-a", "Morgen-Check", rev: 2)], now: "2026-12-09T07:00:00Z")
        let geaendert = eintrag(items(now: spaet), "claude.verlauf-a")
        XCTAssertEqual(geaendert["name"] as? String, "Morgen-Check", "neuer Name steht dabei")
        XCTAssertEqual(tage(geaendert).compactMap { $0["date"] as? String }, ["2026-12-07", "2026-12-08"], "alle Tage bleiben")
        XCTAssertEqual(tage(geaendert).compactMap { $0["value"] as? Int }, [4, 2])
        XCTAssertEqual(tage(geaendert).compactMap { $0["note"] as? String }, ["Montag gut", "Dienstag müde"])

        _ = try nimmAn([["kind": "withdrawal", "itemId": "claude.verlauf-a"]], now: "2026-12-09T08:00:00Z")
        XCTAssertEqual(alleTracker().count, 1, "die Gewohnheit bleibt in der App")
        let liste = items(now: spaet)
        XCTAssertEqual(liste.count, 1, "sie geht als eigener Baustein weiter mit")
        let eigen = try XCTUnwrap(liste.first, "Gewohnheit fehlt nach der Ruecknahme")
        XCTAssertTrue((eigen["id"] as? String ?? "").hasPrefix("own."), "Kennung nach der Ruecknahme: \(String(describing: eigen["id"]))")
        XCTAssertEqual(eigen["origin"] as? String, "own")
        XCTAssertNil(eigen["progress"], "keine Antworten nach der Ruecknahme")
        XCTAssertNil(eigen["card"], "keine Karte nach der Ruecknahme")
        let text = String(decoding: baue(alleTracker(), now: spaet), as: UTF8.self)
        for geheim in ["Montag gut", "Dienstag müde"] { XCTAssertFalse(text.contains(geheim), "Antwort '\(geheim)' ging mit") }
    }

    // MARK: - Nachtraege aus der Gegenpruefung (Tech Lead, #267): Dateien, die server/test/anmeldung.test.ts an den echten Dienst schickt

    /// Verhalten (Nachtrag AC-11): Kaputte Gewohnheiten (leerer Kartentext, sechs Stufen, unzulaessige Kennung) und ein unzulaessiger
    /// Skalenwert entfallen einzeln; die gesunde Gewohnheit und die Meditation stehen in der Abschrift. Feld fuer Feld habits-defekt.json.
    func testKaputteGewohnheitNimmtDieMeditationNichtMit() throws {
        try nimmAn([skala("claude.defekt-gut"), skala("claude.defekt-text", "Ohne Text"), skala("claude.defekt-kennung", "Kennung"),
                    item("claude.defekt-stufen", "Sechs Stufen", ["mode": "levels", "levels": [
                        ["name": "Ja", "icon": "✅", "effect": "success"], ["name": "Nein", "icon": "🔥", "effect": "breaksStreak"]] as [Json]])])
        let gut = try tracker("claude.defekt-gut")
        antworte(gut, "2026-12-07T20:00:00+01:00", level: 4, note: "Gut geschlafen")
        roh(gut, date("2026-12-06T20:00:00+01:00"), value: 9, note: "unzulaessiger Wert")
        let ohneText = try tracker("claude.defekt-text"), kennung = try tracker("claude.defekt-kennung")
        var a = try XCTUnwrap(ohneText.claudeOrigin), b = try XCTUnwrap(kennung.claudeOrigin)
        a.card?.text = "  \n "
        ohneText.claudeOrigin = a
        b.itemId = "claude.UNGUELTIG!"
        kennung.claudeOrigin = b
        try tracker("claude.defekt-stufen").levels = (0..<6).map {
            TrackerLevel(id: $0, key: "k\($0)", icon: "✅", labelKey: "Stufe \($0)", streakEffect: .success)
        }
        let meditation = SessionDiaryEntry(id: UUID(), startedAt: date("2026-12-07T08:00:00+01:00"), kind: .meditation, programId: nil,
                                           durationSeconds: 600, completed: true, rating: nil, note: nil)
        let ist = try wurzel(baue(alleTracker(), now: "2026-12-08T09:00:00+01:00", diary: [meditation]))
        XCTAssertEqual(alleTracker().count, 4, "Testaufbau: drei kaputte und eine gesunde Gewohnheit")
        XCTAssertEqual(unterschiede(normal(ist), normal(try datei("transcript/app-generated/habits-defekt.json"))), [])
    }

    /// Verhalten (Nachtrag AC-12): Aendert Claude Stufen, Art, Rhythmus oder Notizfeld einer beantworteten Gewohnheit, bleiben alle
    /// Tage mit ihren Stufen und Werten, und die Abschrift passt zu sich selbst. Feld fuer Feld habits-geaendert.json.
    func testAendernVonStufenArtUndRhythmusBehaeltDenVerlauf() throws {
        func stufen(_ namen: [String]) -> [Json] {
            zip(namen, [("✅", "success"), ("⚠️", "needsGrace"), ("🔥", "breaksStreak")]).map { ["name": $0, "icon": $1.0, "effect": $1.1] }
        }
        try nimmAn([item("claude.geaendert-stufen", "Einschlafen", symbol: "🌙",
                         ["mode": "levels", "dayStartHour": 4, "levels": stufen(["Ruhig", "Unruhig", "Schwer"])]),
                    skala("claude.geaendert-skala")])
        let s = try tracker("claude.geaendert-stufen"), k = try tracker("claude.geaendert-skala")
        s.displayOrder = 1
        k.displayOrder = 2
        logge(s, "2026-12-06T22:00:00+01:00", value: 1)
        logge(s, "2026-12-07T22:00:00+01:00", value: 0)
        antworte(k, "2026-12-07T20:00:00+01:00", level: 4, note: "Montag gut")
        antworte(k, "2026-12-08T20:00:00+01:00", level: 2)

        // Erst andere Stufen, dann sogar eine andere Art: die App behaelt Art und Stufen, nur Name und Karte aendern sich.
        for neu in [["mode": "levels", "levels": stufen(["Leicht", "Zäh"])], ["mode": "counter", "dailyGoal": 3]] as [Json] {
            try nimmAn([item("claude.geaendert-stufen", "Einschlafen neu", rev: 2, symbol: "🌙", neu),
                        item("claude.geaendert-skala", "Morgen-Check", rev: 2, symbol: "😴",
                             ["text": "Wie erholt bist du aufgewacht?", "answer": ["type": "scale", "note": false] as Json,
                              "fulfilled": ["rule": "entered"] as Json])], now: "2026-12-09T07:00:00Z")
            let ist = try wurzel(baue(alleTracker(), now: "2026-12-09T09:00:00+01:00"))
            XCTAssertEqual(unterschiede(normal(ist), normal(try datei("transcript/app-generated/habits-geaendert.json"))), [])
        }
    }

    // MARK: - AC-6: Eigene und eingebaute Gewohnheiten nie mit Eintraegen

    /// Verhalten (AC-6): Eigene und eingebaute Gewohnheiten gehen nur mit Kennung, Name, Symbol, Art und Einstellungen mit,
    /// nie mit Eintraegen; versteckte Hilfs-Gewohnheiten der Stufenplaene und stillgelegte tauchen nie auf.
    func testEigeneUndEingebauteOhneEintraege() throws {
        let wasser = eigener("Wasser", id: UUID(uuidString: "00000000-0000-4000-8000-0000000000B1")!, order: 1)
        wasser.dailyGoal = 6
        logge(wasser, "2026-12-07T09:00:00+01:00", value: 3, note: "geheime Notiz", trigger: "Durst", location: "Küche")
        let noAlc = try XCTUnwrap(TrackerPreset.all.first { $0.name == "NoAlc" }).createTracker()
        noAlc.displayOrder = 2
        context.insert(noAlc)
        logge(noAlc, "2026-12-07T20:00:00+01:00", value: 1)
        let hilfe = eigener("Hilfe der Stufe", order: 3)
        hilfe.challengeItemId = "claude.versteckt-stufenplan"
        logge(hilfe, "2026-12-07T10:00:00+01:00", value: 1)
        let still = eigener("Stillgelegt", order: 4)
        still.isActive = false

        let liste = items(now: "2026-12-08T09:00:00+01:00")
        XCTAssertEqual(liste.compactMap { $0["id"] as? String },
                       ["builtin.noalc", "own.00000000-0000-4000-8000-0000000000b1"], "NoAlc zuerst, dann der Rest; keine versteckten")
        let erlaubt: Set<String> = ["id", "name", "symbol", "type", "mode", "dailyGoal", "levels", "joker", "dayStartHour", "origin"]
        for e in liste {
            XCTAssertTrue(Set(e.keys).isSubset(of: erlaubt), "\(e["id"] ?? "?"): Felder ausserhalb der Einstellungen: \(Set(e.keys).subtracting(erlaubt))")
            XCTAssertNil(e["progress"]); XCTAssertNil(e["card"])
        }
        XCTAssertEqual(eintrag(liste, "builtin.noalc")["origin"] as? String, "builtin")
        XCTAssertEqual(eintrag(liste, "own.00000000-0000-4000-8000-0000000000b1")["dailyGoal"] as? Int, 6)
    }

    // MARK: - AC-8: Datum und Tagesbeginn

    /// Verhalten (AC-8): Bei einer Gewohnheit mit eigenem Tagesbeginn (Stunde 4) gehoert ein Eintrag vor dieser Stunde zum
    /// Vortag; bei der festen Uhr zaehlt der Tag der Uhr, nie der echte Tag.
    func testTagesbeginnOrdnetEintragVorDerStundeDemVortagZu() throws {
        try nimmAn([item("claude.nachtruhe", "Einschlafen", symbol: "🌙", [
            "mode": "levels", "dayStartHour": 4,
            "levels": [["name": "Ruhig", "icon": "✅", "effect": "success"], ["name": "Schwer", "icon": "🔥", "effect": "breaksStreak"]] as [Json]])])
        let t = try tracker("claude.nachtruhe")
        let ruhig = try XCTUnwrap(t.levels).map(\.id)[0]
        logge(t, "2026-12-08T02:30:00+01:00", value: ruhig)
        logge(t, "2026-12-08T05:00:00+01:00", value: ruhig)
        let e = eintrag(items(now: "2026-12-08T06:00:00+01:00"), "claude.nachtruhe")
        XCTAssertEqual(tage(e).compactMap { $0["date"] as? String }, ["2026-12-07", "2026-12-08"],
                       "02:30 gehoert zum 7.12., 05:00 zum 8.12.")
        XCTAssertEqual(tage(e).compactMap { $0["level"] as? String }, ["Ruhig", "Ruhig"])
        XCTAssertEqual(e["dayStartHour"] as? Int, 4)
    }

    // MARK: - AC-10: Datenschutz

    /// Verhalten (AC-10): Auslöser, Ort, Uhrzeit und Notiz an Gewohnheiten, die keine Karte sind, kommen in der Abschrift nie
    /// vor; die Notiz einer Karte kommt vor (Gegenprobe, damit die Pruefung nicht leer laeuft).
    func testNichtKartenGebenKeineNotizenAuslöserOrtUhrzeit() throws {
        try nimmAn([skala("claude.karte-notiz", rhythm: false),
                    item("claude.wahrnehmen-x", "Autopilot", type: "saboteur", ["mode": "awareness"]),
                    item("claude.zaehler-x", "Wasser", ["mode": "counter", "dailyGoal": 3])])
        antworte(try tracker("claude.karte-notiz"), "2026-12-07T20:15:42+01:00", level: 3, note: "Karten-Notiz-ABC")
        logge(try tracker("claude.wahrnehmen-x"), "2026-12-07T21:15:42+01:00", note: "Geheime-Notiz-XYZ", trigger: "Auslöser-XYZ",
              location: "Ort-XYZ")
        logge(try tracker("claude.zaehler-x"), "2026-12-07T22:15:42+01:00", value: 2, note: "Zähler-Notiz-XYZ", trigger: "Auslöser-ZZZ",
              location: "Ort-ZZZ")
        let own = eigener("Eigene", mode: .awareness, order: 9)
        logge(own, "2026-12-07T17:15:42+01:00", note: "Eigene-Notiz-XYZ", trigger: "Auslöser-EEE", location: "Ort-EEE")

        let text = String(decoding: baue(alleTracker(), now: "2026-12-08T09:00:00+01:00"), as: UTF8.self)
        XCTAssertTrue(text.contains("Karten-Notiz-ABC"), "die Notiz der Karte gehoert zur Abschrift")
        for verboten in ["XYZ", "Auslöser-", "Ort-ZZZ", "Ort-EEE", ":15:42", "\"trigger\"", "\"location\""] {
            XCTAssertFalse(text.contains(verboten), "'\(verboten)' steht in der Abschrift")
        }
        for e in try eintraege(baue(alleTracker(), now: "2026-12-08T09:00:00+01:00")) where e["card"] == nil {
            XCTAssertTrue(tage(e).allSatisfy { $0["note"] == nil }, "\(e["id"] ?? "?"): Notiz an einer Nicht-Karte")
        }
    }

    // MARK: - AC-11: Einzelheiten bereinigen

    /// Verhalten (AC-11): Ein zu langer Name, ein unzulaessiges Symbol, eine falsche Stufenzahl, eine ungueltige Kennung oder ein
    /// leerer Name verderben nie die Abschrift: die Einzelheit wird bereinigt oder nur dieser Eintrag entfaellt, der Rest
    /// (auch Sitzungen) kommt an.
    func testEinzelheitenWerdenBereinigtOderNurDerEintragEntfaellt() throws {
        eigener(String(repeating: "N", count: 60), order: 1)
        eigener("   ", order: 2)
        eigener("Symbol Name", icon: "star.fill", mode: .yesNo, order: 3)
        eigener("Symbol Ziffer", icon: "7", mode: .yesNo, order: 4)
        let sechs = eigener("Sechs Stufen", mode: .levels, order: 5)
        sechs.levels = (0..<6).map { TrackerLevel(id: $0, key: "k\($0)", icon: "✅", labelKey: "Stufe \($0)", streakEffect: .success) }
        let lang = eigener("Lange Stufe", mode: .levels, order: 6)
        lang.levels = [TrackerLevel(id: 0, key: "a", icon: "bolt.fill", labelKey: String(repeating: "S", count: 25), streakEffect: .success),
                       TrackerLevel(id: 1, key: "b", icon: "✅", labelKey: "Kurz", streakEffect: .breaksStreak)]
        eigener("Gültig", order: 7)
        try nimmAn([skala("claude.karte-lang", "Lange Karte", rhythm: false), skala("claude.kennung-kaputt", "Kaputte Kennung", rhythm: false)])
        let karte = try tracker("claude.karte-lang")
        var herkunft = try XCTUnwrap(karte.claudeOrigin)
        herkunft.card?.text = String(repeating: "T", count: 400)
        karte.claudeOrigin = herkunft
        roh(karte, date("2026-12-07T20:00:00+01:00"), value: 3, note: String(repeating: "x", count: 400))
        var kaputt = try XCTUnwrap(try tracker("claude.kennung-kaputt").claudeOrigin)
        kaputt.itemId = "claude.UNGUELTIG!"
        try tracker("claude.kennung-kaputt").claudeOrigin = kaputt

        let sitzung = SessionDiaryEntry(id: UUID(), startedAt: date("2026-12-07T08:00:00+01:00"), kind: .meditation, programId: nil,
                                        durationSeconds: 600, completed: true, rating: nil, note: nil)
        let data = baue(alleTracker(), now: "2026-12-08T09:00:00+01:00", diary: [sitzung])
        let liste = try eintraege(data)
        let namen = Set(liste.compactMap { $0["name"] as? String })
        XCTAssertEqual(namen, [String(repeating: "N", count: 40), "Symbol Name", "Symbol Ziffer", "Lange Stufe", "Gültig", "Lange Karte"],
                       "leerer Name, sechs Stufen und kaputte Kennung entfallen, alles Uebrige bleibt")
        XCTAssertEqual(liste.first { $0["name"] as? String == "Symbol Name" }?["symbol"] as? String, "⭐️")
        XCTAssertEqual(liste.first { $0["name"] as? String == "Symbol Ziffer" }?["symbol"] as? String, "⭐️")
        let stufen = try XCTUnwrap(liste.first { $0["name"] as? String == "Lange Stufe" }?["levels"] as? [Json])
        XCTAssertEqual(stufen.first?["name"] as? String, String(repeating: "S", count: 20), "Stufenname auf 20 gekuerzt")
        XCTAssertEqual(stufen.first?["icon"] as? String, "⭐️", "Stufen-Symbol ersetzt")
        let k = try XCTUnwrap(liste.first { $0["name"] as? String == "Lange Karte" })
        XCTAssertEqual(((k["card"] as? Json)?["text"] as? String)?.count, 300, "Kartentext auf 300 gekuerzt")
        XCTAssertEqual(tage(k).first?["note"] as? String, String(repeating: "x", count: 300), "Notiz auf 300 gekuerzt")
        let sitzungen = ((try wurzel(data)["history"] as? Json)?["sessions"] as? [Json]) ?? []
        XCTAssertEqual(sitzungen.count, 1, "Meditation kommt trotz aller Einzelheiten an")
    }

    // MARK: - AC-12: Groesse

    private func fuenfzigKarten() throws {
        for block in 0..<5 {
            try nimmAn((0..<10).map { skala(String(format: "claude.bulk-%02d", block * 10 + $0), String(format: "Check %02d", block * 10 + $0), rhythm: false) })
        }
        let heute = date("2026-12-08T12:00:00+01:00")
        for t in alleTracker() {
            for tag in 0..<90 {
                roh(t, Self.berlin.date(byAdding: .day, value: -tag, to: heute)!, value: 1 + tag % 5, note: String(repeating: "n", count: 300))
            }
        }
    }

    /// Verhalten (AC-12): Der groesste Inhalt (50 Gewohnheiten mit je 90 Tagen laengster Notiz, dazu 1000 Sitzungen) bleibt unter
    /// 256 KiB, weil das Tagefenster der Gewohnheiten schrumpft; alle Gewohnheiten und alle 1000 Sitzungen bleiben.
    func testGroessterInhaltBleibtUnterDerGrenzeSitzungenWerdenNieGekuerzt() throws {
        try fuenfzigKarten()
        let jetzt = date("2026-12-08T12:00:00+01:00")
        let diary = (0..<1000).map { i in
            SessionDiaryEntry(id: UUID(), startedAt: jetzt.addingTimeInterval(-600 - Double(i) * 900), kind: .meditation, programId: nil,
                              durationSeconds: 600, completed: true, rating: nil, note: nil)
        }
        let data = baue(alleTracker(), now: "2026-12-08T12:00:00+01:00", diary: diary)
        XCTAssertLessThan(data.count, 262_144, "Abschrift ueber 256 KiB: \(data.count) Bytes")
        XCTAssertEqual(((try wurzel(data)["history"] as? Json)?["sessions"] as? [Json])?.count, 1000, "Sitzungen werden nie gekuerzt")
        let liste = try eintraege(data)
        XCTAssertEqual(liste.count, 50, "alle 50 Gewohnheiten bleiben")
        let laengen = Set(liste.map { tage($0).count })
        XCTAssertTrue(laengen.allSatisfy { [30, 7, 0].contains($0) }, "Fenster schrumpft nur auf 30, 7 oder 0 Tage: \(laengen)")
        XCTAssertEqual(laengen.count, 1, "alle Gewohnheiten haben dasselbe Fenster")
        if let letzte = liste.first.flatMap({ tage($0).last }) { XCTAssertEqual(letzte["date"] as? String, "2026-12-08", "es bleiben die neuesten Tage") }
        XCTAssertTrue(liste.allSatisfy { ($0["progress"] as? Json)?["days"] is [Any] }, "progress.days bleibt auch ohne Tage eine Liste")
    }

    /// Verhalten (AC-12): Passt alles, bleiben die vollen 90 Tage; `window` kuerzt auf die neuesten Tage einschliesslich heute.
    func testFensterNeunzigTageUndKuerzung() throws {
        try nimmAn([skala("claude.fenster", rhythm: false)])
        let t = try tracker("claude.fenster")
        let heute = date("2026-12-08T12:00:00+01:00")
        for tag in 0..<95 { roh(t, Self.berlin.date(byAdding: .day, value: -tag, to: heute)!, value: 1 + tag % 5, note: nil) }
        func tageMit(_ fenster: Int) -> [String] { tage(eintrag(items(now: "2026-12-08T12:00:00+01:00", window: fenster), "claude.fenster")).compactMap { $0["date"] as? String } }
        let voll = tageMit(90)
        XCTAssertEqual(voll.count, 90, "höchstens 90 Tage")
        XCTAssertEqual(voll.first, "2026-09-10"); XCTAssertEqual(voll.last, "2026-12-08")
        XCTAssertEqual(tageMit(7), ["2026-12-02", "2026-12-03", "2026-12-04", "2026-12-05", "2026-12-06", "2026-12-07", "2026-12-08"])
        XCTAssertEqual(tageMit(0), [])
        let ohne = tage(eintrag(HabitTranscript.items(alleTracker(), now: heute, calendar: Self.berlin, window: 0), "claude.fenster"))
        XCTAssertEqual(ohne.count, 0, "window 0: progress.days ist leer")
        let ganz = try eintraege(baue(alleTracker(), now: "2026-12-08T12:00:00+01:00"))
        XCTAssertEqual(tage(ganz.first ?? [:]).count, 90, "Passt alles unter die Grenze, bleiben 90 Tage")
    }

    // MARK: - AC-13: nach Mitternacht

    /// Verhalten (AC-13): Um 00:30 Uhr deutscher Zeit (UTC-Tag noch der Vortag) steht die Antwort unter dem deutschen Tag, der
    /// genau einen Tag nach dem UTC-Tag von `generatedAt` liegt; Wochenstand und Zeitpunkt der Abschrift sind stimmig.
    func testNachMitternachtDeutscherTagStehtEinenTagNachDemUtcTag() throws {
        try nimmAn([skala("claude.mitternacht")])
        antworte(try tracker("claude.mitternacht"), "2026-12-08T00:30:00+01:00", level: 5, note: "Spät dran")
        let data = baue(alleTracker(), now: "2026-12-08T00:30:00+01:00")
        XCTAssertEqual(try wurzel(data)["generatedAt"] as? String, "2026-12-07T23:30:00Z", "generatedAt bleibt UTC")
        let e = eintrag(try eintraege(data), "claude.mitternacht")
        XCTAssertEqual(tage(e).compactMap { $0["date"] as? String }, ["2026-12-08"], "Tag nach deutscher Uhr, nicht nach UTC")
        let woche = try XCTUnwrap((e["progress"] as? Json)?["week"] as? Json)
        XCTAssertEqual(woche["start"] as? String, "2026-12-07")
        XCTAssertEqual(woche["met"] as? Int, 1); XCTAssertEqual(woche["of"] as? Int, 3)
    }

    // MARK: - Auswahl bei mehr als 50

    /// Verhalten: Bei mehr als 50 Gewohnheiten kommen zuerst die von Claude, dann NoAlc, dann der Rest nach Anzeigereihenfolge;
    /// es gehen genau 50 hinaus, in genau dieser Reihenfolge.
    func testAuswahlBeiMehrAlsFuenfzig() throws {
        try nimmAn([skala("claude.auswahl-a", "Claude A", rhythm: false), skala("claude.auswahl-b", "Claude B", rhythm: false),
                    skala("claude.auswahl-c", "Claude C", rhythm: false)])
        try tracker("claude.auswahl-a").displayOrder = 91
        try tracker("claude.auswahl-b").displayOrder = 92
        try tracker("claude.auswahl-c").displayOrder = 93
        let noAlc = try XCTUnwrap(TrackerPreset.all.first { $0.name == "NoAlc" }).createTracker()
        noAlc.displayOrder = 50
        context.insert(noAlc)
        for i in 0..<56 { eigener(String(format: "Eigene %02d", i), id: UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", 100 + i))!, order: i) }
        let liste = items(now: "2026-12-08T09:00:00+01:00")
        XCTAssertEqual(liste.count, 50)
        let ids = liste.compactMap { $0["id"] as? String }
        XCTAssertEqual(Array(ids.prefix(4)), ["claude.auswahl-a", "claude.auswahl-b", "claude.auswahl-c", "builtin.noalc"])
        let eigeneNamen = liste.dropFirst(4).compactMap { $0["name"] as? String }
        XCTAssertEqual(eigeneNamen, (0..<46).map { String(format: "Eigene %02d", $0) }, "Rest nach displayOrder, die letzten fallen weg")
    }

    // MARK: - Selbstfuellende Karten in D1

    /// Verhalten: Selbstfuellende Karten (answer auto) fehlen in D1 ganz; die uebrigen Gewohnheiten kommen an.
    func testSelbstfuellendeKartenFehlenInD1() throws {
        try nimmAn([
            item("claude.auto-kraft", "Kraft dreimal", symbol: "💪", ["answer": ["type": "auto", "goal": ["type": "workout", "minutes": 15] as Json] as Json,
                                                                   "rhythm": ["unit": "week", "times": 3] as Json]),
            skala("claude.skala-neben"),
        ])
        XCTAssertEqual(alleTracker().count, 2)
        let ids = items(now: "2026-12-08T09:00:00+01:00").compactMap { $0["id"] as? String }
        XCTAssertEqual(ids, ["claude.skala-neben"], "auto entfaellt in D1")
    }

    // MARK: - AC-7: aeltere Abschrift

    /// Verhalten (AC-7, App-Seite): Ohne Gewohnheiten-Parameter fehlt der Schluessel `trackers` (alte Goldendateien bleiben gleich);
    /// mit leerer Liste steht eine leere Liste da.
    func testTrackersFehltOhneParameterUndIstLeerMitLeererListe() throws {
        let ohne = try wurzel(baue(nil, now: "2026-12-08T09:00:00+01:00"))
        XCTAssertNil(ohne["trackers"], "ohne Parameter kein Schluessel trackers")
        let leer = try wurzel(baue([], now: "2026-12-08T09:00:00+01:00"))
        XCTAssertEqual((leer["trackers"] as? [Any])?.count, 0, "leere Liste statt fehlendem Schluessel")
    }

    // MARK: - Befunde der unabhaengigen Pruefung (F001, F002, F006, F007)

    private static let azoren: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Atlantic/Azores")!
        c.locale = Locale(identifier: "de_DE")
        c.firstWeekday = 2
        return c
    }()

    /// Verhalten (F007): Der Vergleich unterscheidet Wahrheitswerte von Zahlen und meldet gleiche Werte nicht.
    func testVergleichUnterscheidetWahrheitswertVonZahl() {
        let wahr = normal(["x": true] as Json), eins = normal(["x": 1] as Json)
        XCTAssertFalse(unterschiede(wahr, eins).isEmpty, "true und 1 gelten als gleich")
        XCTAssertFalse(unterschiede(eins, wahr).isEmpty, "1 und true gelten als gleich")
        XCTAssertEqual(unterschiede(wahr, normal(["x": true] as Json)), [])
        XCTAssertEqual(unterschiede(eins, normal(["x": 1] as Json)), [])
    }

    /// Verhalten (F001): Auf den Azoren faellt die Mitternacht am 29.03. in die Sommerzeit-Luecke; eine Ja/Nein-Gewohnheit von
    /// Claude mit Eintrag an jedem Tag hat im Fenster 30 an jedem Tag `fulfilled: true`, lueckenlos und ohne doppelte Tage.
    func testSommerzeitLueckeAzorenJaNeinJederTagErfuellt() throws {
        let cal = Self.azoren
        let jetzt = "2026-04-10T12:00:00Z"
        try nimmAn([item("claude.azoren-janein", "Dehnen", symbol: "🤸", ["mode": "yesNo"])])
        let t = try tracker("claude.azoren-janein")
        let heute = date(jetzt)
        for k in 0..<45 { roh(t, cal.date(byAdding: .day, value: -k, to: heute)!, value: nil, note: nil) }
        let liste = HabitTranscript.items(alleTracker(), now: heute, calendar: cal, window: 30)
        let tageListe = tage(eintrag(liste, "claude.azoren-janein"))
        let f = DateFormatter()
        f.calendar = cal; f.timeZone = cal.timeZone; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        let erwartet = (0..<30).reversed().map { f.string(from: cal.date(byAdding: .day, value: -$0, to: heute)!) }
        let ist = tageListe.compactMap { $0["date"] as? String }
        XCTAssertEqual(ist.count, Set(ist).count, "Tage sind nicht eindeutig: \(ist)")
        XCTAssertEqual(ist, erwartet, "Tage lueckenlos von 2026-03-12 bis 2026-04-10")
        XCTAssertTrue(ist.contains("2026-03-29"), "der Tag der Zeitumstellung fehlt")
        XCTAssertEqual(tageListe.map { $0["fulfilled"] as? Bool }, Array(repeating: true, count: 30), "nicht jeder Tag ist erfuellt")
    }

    /// Verhalten (F001): `Tracker.successDays` liefert auch ueber die Sommerzeit-Luecke der Azoren genau die Tage mit Eintrag,
    /// jeder als `startOfDay` des Kalenders.
    func testSuccessDaysAzorenLieferStartOfDay() {
        let cal = Self.azoren
        let heute = date("2026-04-10T12:00:00Z")
        let t = eigener("Dehnen", mode: .yesNo)
        for k in 0..<45 { roh(t, cal.date(byAdding: .day, value: -k, to: heute)!, value: nil, note: nil) }
        let von = cal.date(byAdding: .day, value: -20, to: heute)!
        let erwartet = Set((0...20).map { cal.startOfDay(for: cal.date(byAdding: .day, value: -$0, to: heute)!) })
        let tageMenge = t.successDays(from: von, to: heute, calendar: cal)
        XCTAssertEqual(tageMenge.count, 21, "ein Erfolgstag je Tag, auch am 29.03.")
        XCTAssertEqual(tageMenge, erwartet, "gelieferte Tage sind nicht alle startOfDay")
        XCTAssertTrue(tageMenge.allSatisfy { $0 == cal.startOfDay(for: $0) })
    }

    /// Verhalten (F001): Beginnt die Woche am Tag der Sommerzeit-Luecke (Azoren, Wochenbeginn Sonntag, 29.03.), zaehlen die
    /// Antworten von Sonntag, Montag und Dienstag alle: Wochenstand 3 von 3 ab dem 29.03.
    func testWochenstandAzorenWochenbeginnAmSprungtag() throws {
        var cal = Self.azoren
        cal.firstWeekday = 1
        try nimmAn([skala("claude.azoren-woche")])
        let t = try tracker("claude.azoren-woche")
        for tag in ["2026-03-29", "2026-03-30", "2026-03-31"] { antworte(t, "\(tag)T12:00:00Z", level: 4, calendar: cal) }
        let e = eintrag(items(now: "2026-03-31T20:00:00Z", calendar: cal), "claude.azoren-woche")
        XCTAssertEqual(tage(e).compactMap { $0["date"] as? String }, ["2026-03-29", "2026-03-30", "2026-03-31"])
        let woche = try XCTUnwrap((e["progress"] as? Json)?["week"] as? Json)
        XCTAssertEqual(woche["start"] as? String, "2026-03-29")
        XCTAssertEqual(woche["met"] as? Int, 3)
        XCTAssertEqual(woche["of"] as? Int, 3)
    }

    /// Verhalten (F006): Ein Zaehler mit zwei Eintraegen nahe Int.max stuerzt nicht ab; der Tageswert ist hoechstens 100000.
    func testZaehlerNaheIntMaxStuerztNichtUndKappt() throws {
        try nimmAn([item("claude.zaehler-riesig", "Wasser", symbol: "💧", ["mode": "counter", "dailyGoal": 4])])
        let t = try tracker("claude.zaehler-riesig")
        roh(t, date("2026-12-07T09:00:00+01:00"), value: Int.max, note: nil)
        roh(t, date("2026-12-07T10:00:00+01:00"), value: Int.max - 5, note: nil)
        let e = eintrag(items(now: "2026-12-08T09:00:00+01:00"), "claude.zaehler-riesig")
        XCTAssertEqual(tage(e).compactMap { $0["value"] as? Int }, [100_000])
    }

    /// Verhalten (F002): Passt die Abschrift auch ohne Tage der Gewohnheiten nicht unter 262144 Byte, fehlt der Schluessel
    /// `trackers` ganz und alle 1000 Sitzungen bleiben. Die Testdaten sind nachweislich mit Fenster 0 zu gross.
    func testZuGrossAuchOhneTageLaesstTrackersWegSitzungenBleiben() throws {
        for block in 0..<5 {
            try nimmAn((0..<10).map {
                skala(String(format: "claude.riesig-%02d", block * 10 + $0), String(repeating: "🙂", count: 36) + String(format: "%04d", block * 10 + $0), rhythm: true)
            })
        }
        for t in alleTracker() {
            var herkunft = try XCTUnwrap(t.claudeOrigin)
            herkunft.card?.text = String(repeating: "🙂", count: 300)
            t.claudeOrigin = herkunft
            t.icon = String(repeating: "🙂", count: 16)
        }
        let jetzt = date("2026-12-08T12:00:00+01:00")
        let diary = (0..<1000).map { i in
            SessionDiaryEntry(id: UUID(), startedAt: jetzt.addingTimeInterval(-600 - Double(i) * 2000), kind: .meditation, programId: nil,
                              durationSeconds: 86_400, completed: true, rating: .tooHard, note: String(repeating: "n", count: 200))
        }
        let ohne = baue(nil, now: "2026-12-08T12:00:00+01:00", diary: diary)
        let items0 = HabitTranscript.items(alleTracker(), now: jetzt, calendar: Self.berlin, window: 0)
        XCTAssertEqual(items0.count, 50, "alle 50 groessten Gewohnheiten")
        let items0Data = try JSONSerialization.data(withJSONObject: items0, options: [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes])
        XCTAssertGreaterThan(ohne.count + items0Data.count, 262_144,
                             "Testdaten zu klein: Abschrift ohne trackers \(ohne.count) + Gewohnheiten mit Fenster 0 \(items0Data.count)")

        let data = baue(alleTracker(), now: "2026-12-08T12:00:00+01:00", diary: diary)
        let root = try wurzel(data)
        XCTAssertNil(root["trackers"], "Schluessel trackers muss ganz fehlen, wenn auch Fenster 0 nicht passt")
        XCTAssertEqual(((root["history"] as? Json)?["sessions"] as? [Json])?.count, 1000, "Sitzungen bleiben alle")
    }
}
