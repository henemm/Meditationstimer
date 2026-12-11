//
//  ReminderTranscriptTests.swift
//  LeanHealthTimerTests
//
//  #262 (S13 Schnitt 4), AC-17: Die Abschrift der App traegt die smarten Erinnerungen.
//  Form: openspec/specs/integrations/claude-erinnerung.md Abschnitt 3, Contracts/transcript/transcript-v2.schema.json ($defs/reminder).
//  Geprueft wird ueber TranscriptBuilder.build, also an dem, was wirklich hinausgeht. Die Goldendatei reminders.json ist von Hand
//  geschrieben und laeuft auch durch den Pruefer (Contracts/validator) und den Dienst (server/test/app-generated.test.ts).
//
//  Feste Uhr und fester Kalender (Europe/Berlin), nie die echte Zeit.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ReminderTranscriptTests: XCTestCase {

    private typealias Json = [String: Any]

    private let keineSerien = TranscriptStreaks(meditation: .init(current: 0, longest: 0), workout: .init(current: 0, longest: 0))
    private let programmId = UUID(uuidString: "00000000-0000-4000-8000-0000000000B1")!
    private let atemId = UUID(uuidString: "00000000-0000-4000-8000-0000000000B2")!

    // MARK: - Hilfen

    private func kalender(_ zone: String = "Europe/Berlin") -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        return c
    }

    private func date(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }

    private func uuid(_ n: Int) -> UUID { UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", n))! }

    private func ownId(_ n: Int) -> String { "own." + uuid(n).uuidString.lowercased() }

    private func herkunft(_ itemId: String, rev: Int = 1, why: String = "Passt zu deinem Plan.", paket: Bool = false) -> ClaudeOrigin {
        ClaudeOrigin(itemId: itemId, revision: rev, why: why, packageId: paket ? "claude.golden-paket" : nil,
                     packageName: paket ? "Ruhiger Dezember" : nil, deliveredAt: date("2026-12-05T09:00:00Z"))
    }

    private func erinnerung(_ n: Int, _ titel: String = "Abends", text: String = "Kurz innehalten.", um: String = "2026-12-01T20:30:00+01:00",
                            tage: Set<Weekday> = [.monday], rueckblick: Int = 12, an: Bool = true, art: ActivityType = .mindfulness,
                            ziel: ReminderTarget? = nil, claude: ClaudeOrigin? = nil) -> SmartReminder {
        var r = SmartReminder(id: uuid(n), title: titel, message: text, hoursInactive: rueckblick, triggerTime: date(um),
                              isEnabled: an, selectedDays: tage, activityType: art)
        r.target = ziel
        r.claude = claude
        return r
    }

    private func baue(_ reminders: [SmartReminder]?, trackers: [Tracker]? = nil, challenges: [ClaudeStoredChallenge]? = nil,
                      withoutHabits: Bool = false, log: [ClaudeApplyLogEntry] = [], exercises: [ClaudeStoredExercise] = [],
                      zone: String = "Europe/Berlin") -> Data {
        let programm = WorkoutSet(id: programmId, name: "Kern 20", emoji: "💪",
                                  phases: [WorkoutPhase(name: "Planke", workDuration: 45, restDuration: 15, exerciseId: "builtin.planke")],
                                  repetitions: 3, description: nil)
        let kraft = WorkoutSet(id: uuid(901), name: "Kraft zu Hause", emoji: "🏠",
                               phases: [WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10, exerciseId: "builtin.planke")],
                               repetitions: 2, description: nil, claude: herkunft("claude.golden-kraft"))
        let atem = AtemView.Preset(id: atemId, name: "Meine Ruhe", emoji: "🪷", inhale: 4, holdIn: 2, exhale: 6, holdOut: 1,
                                   repetitions: 8, description: nil)
        return TranscriptBuilder.build(sets: [programm, kraft], presets: [atem], claudeExercises: exercises, log: log, diary: [],
                                       streaks: keineSerien, trackers: trackers, challenges: challenges, withoutHabits: withoutHabits,
                                       reminders: reminders, calendar: kalender(zone),
                                       now: date("2026-12-07T23:30:00Z"))
    }

    private func wurzel(_ d: Data) throws -> Json { try XCTUnwrap(try JSONSerialization.jsonObject(with: d) as? Json) }

    private func eintraege(_ d: Data) throws -> [Json] {
        try XCTUnwrap(try wurzel(d)["reminders"] as? [Json], "Schluessel reminders fehlt in der Abschrift")
    }

    private func eintraege(_ reminders: [SmartReminder], trackers: [Tracker]? = nil) throws -> [Json] {
        try eintraege(baue(reminders, trackers: trackers))
    }

    private func ids(_ items: [Json]) -> [String] { items.compactMap { $0["id"] as? String } }

    /// Sortierter JSON-Text: unterscheidet auch `true` von `1`.
    private func text(_ any: Any) throws -> String {
        String(decoding: try JSONSerialization.data(withJSONObject: any, options: [.sortedKeys, .prettyPrinted, .fragmentsAllowed]), as: UTF8.self)
    }

    /// Das Ziel der einen Erinnerung, die nach einer gesunden uebrig bleibt; nil, wenn sie entfaellt.
    private func ziel(_ r: SmartReminder, trackers: [Tracker]? = nil) throws -> Json? {
        let alle = try eintraege([r], trackers: trackers)
        XCTAssertLessThanOrEqual(alle.count, 1)
        return alle.first?["target"] as? Json
    }

    private func pruefeZiel(_ ist: Json?, _ soll: Json, file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(try text(try XCTUnwrap(ist, "Erinnerung entfaellt", file: file, line: line)), try text(soll), file: file, line: line)
    }

    private func kartenTracker() throws -> (tracker: Tracker, itemId: String, container: ModelContainer) {
        let container = try CardTestSupport.makeContainer()
        let tracker = try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: ModelContext(container))
        return (tracker, try XCTUnwrap(tracker.claudeOrigin?.itemId), container)
    }

    // MARK: - Ziele

    /// Verhalten: Given je eine Erinnerung je Zielart, Then steht das Ziel in der Form des Schemas da.
    func testZielMeditation() throws {
        try pruefeZiel(try ziel(erinnerung(1, ziel: .meditation)), ["type": "meditation"])
    }

    func testZielWorkoutMitUndOhneProgramm() throws {
        try pruefeZiel(try ziel(erinnerung(1, art: .workout, ziel: .workout(programId: nil))), ["type": "workout"])
        let eigenes = "own." + programmId.uuidString.lowercased()
        for id in [eigenes, "claude.golden-kraft"] {
            try pruefeZiel(try ziel(erinnerung(1, art: .workout, ziel: .workout(programId: id))), ["type": "workout", "programId": id])
        }
    }

    func testZielAtemuebung() throws {
        let id = "own." + atemId.uuidString.lowercased()
        try pruefeZiel(try ziel(erinnerung(1, ziel: .breath(breathId: id))), ["type": "breath", "breathId": id])
    }

    func testZielNoAlc() throws {
        try pruefeZiel(try ziel(erinnerung(1, art: .noalc, ziel: .noalc)), ["type": "noalc"])
    }

    /// Verhalten: Eine Karte nennt nur ihren Namen, nie Kennung oder Antworten.
    func testZielKarteNenntDenNamenDerKarte() throws {
        let (tracker, itemId, container) = try kartenTracker()
        try withExtendedLifetime(container) {
            let r = erinnerung(1, ziel: .card(itemId: itemId), claude: herkunft("claude.karten-erinnerung"))
            try pruefeZiel(try ziel(r, trackers: [tracker]), ["type": "tracker", "name": tracker.name])
        }
    }

    func testZielEigeneGewohnheit() throws {
        var r = erinnerung(1)
        r.trackerID = uuid(77)
        r.trackerName = "Wasser"
        try pruefeZiel(try ziel(r), ["type": "tracker", "name": "Wasser"])
    }

    /// Verhalten: Erinnerungen aus der Zeit vor #61 haben kein `target`; das Ziel folgt aus der Art.
    func testAlteErinnerungOhneZielFolgtDerArt() throws {
        for (art, soll) in [(ActivityType.mindfulness, "meditation"), (.workout, "workout"), (.noalc, "noalc")] {
            try pruefeZiel(try ziel(erinnerung(1, art: art)), ["type": soll])
        }
    }

    // MARK: - Herkunft, Uhrzeit, Tage

    func testEigeneUndClaudeErinnerungTragenIhreHerkunftsfelder() throws {
        var angepasst = erinnerung(2, ziel: .meditation, claude: herkunft("claude.erinnerung-b", rev: 3, paket: true))
        angepasst.modifiedAt = date("2026-12-06T09:00:00Z")
        let alle = try eintraege([erinnerung(1, an: false, ziel: .meditation), angepasst,
                                  erinnerung(3, ziel: .meditation, claude: herkunft("claude.erinnerung-c"))])
        XCTAssertEqual(ids(alle), ["claude.erinnerung-b", "claude.erinnerung-c", ownId(1)], "Claude zuerst")
        XCTAssertEqual(alle.map { $0["state"] as? String }, ["adapted", "active", nil])
        XCTAssertEqual(alle.map { $0["revision"] as? Int }, [3, 1, nil])
        XCTAssertEqual(alle.map { $0["packageName"] as? String }, ["Ruhiger Dezember", nil, nil])
        XCTAssertEqual(alle.map { $0["enabled"] as? Bool }, [true, true, false])
        XCTAssertEqual(Set(alle[2].keys), ["id", "origin", "title", "message", "time", "weekdays", "lookbackHours", "enabled", "target"])
    }

    /// Verhalten: Die Uhrzeit ist die Ortszeit des Kalenders, zweistellig; die Wochentage stehen von Montag bis Sonntag.
    func testUhrzeitInDerZeitzoneDesKalendersUndTageInFesterFolge() throws {
        let r = erinnerung(1, um: "2026-12-01T06:05:00Z", tage: [.sunday, .wednesday, .monday, .saturday])
        for (zone, soll) in [("Europe/Berlin", "07:05"), ("America/New_York", "01:05"), ("Asia/Kolkata", "11:35")] {
            XCTAssertEqual(try eintraege(baue([r], zone: zone)).first?["time"] as? String, soll, zone)
        }
        XCTAssertEqual(try eintraege([r]).first?["weekdays"] as? [String], ["monday", "wednesday", "saturday", "sunday"])
    }

    // MARK: - Unpassende Eintraege nehmen nie die Abschrift mit

    /// Verhalten: Given ein unpassender Eintrag zwischen zwei gesunden, Then fehlt nur er.
    func testUnpassenderEintragEntfaelltAllein() throws {
        let (tracker, _, container) = try kartenTracker()
        var ohneNamen = erinnerung(5)
        ohneNamen.trackerID = uuid(77)
        ohneNamen.trackerName = " "
        let faelle: [(String, SmartReminder)] = [
            ("Programm unbekannt", erinnerung(5, ziel: .workout(programId: "claude.gibt-es-nicht"))),
            ("Atemuebung unbekannt", erinnerung(5, ziel: .breath(breathId: "claude.gibt-es-nicht"))),
            ("Programm als Atemuebung", erinnerung(5, ziel: .breath(breathId: "claude.golden-kraft"))),
            ("Karte unbekannt", erinnerung(5, ziel: .card(itemId: "claude.gibt-es-nicht"))),
            ("Gewohnheit ohne Namen", ohneNamen),
            ("keine Wochentage", erinnerung(5, tage: [])),
            ("leerer Titel", erinnerung(5, "")),
            ("Titel nur Leerraum", erinnerung(5, " \u{A0}")),
            ("leerer Text", erinnerung(5, text: "\n ")),
            ("ungueltige Claude-Kennung", erinnerung(5, claude: herkunft("claude.X Y"))),
        ]
        try withExtendedLifetime(container) {
            for (name, kaputt) in faelle {
                let alle = try eintraege([erinnerung(1), kaputt, erinnerung(2)], trackers: [tracker])
                XCTAssertEqual(ids(alle), [ownId(1), ownId(2)], name)
            }
        }
    }

    /// Verhalten: Ohne Zugang zu den Gewohnheiten ist der Name der Karte unbekannt: nur diese Erinnerung entfaellt.
    func testKarteOhneZugangZuDenGewohnheitenEntfaellt() throws {
        XCTAssertEqual(ids(try eintraege([erinnerung(1, ziel: .card(itemId: "claude.schlaf-check")), erinnerung(2)])), [ownId(2)])
    }

    func testZuLangeTexteWerdenGekuerztUndZeichenBereinigt() throws {
        let e = try XCTUnwrap(try eintraege([erinnerung(1, String(repeating: "T", count: 60),
                                                        text: "Zeile 1\nZeile\t2\u{2028}" + String(repeating: "🙂", count: 300))]).first)
        XCTAssertEqual((e["title"] as? String)?.unicodeScalars.count, 40)
        let text = try XCTUnwrap(e["message"] as? String)
        XCTAssertEqual(text.unicodeScalars.count, 200)
        XCTAssertTrue(text.hasPrefix("Zeile 1\nZeile2🙂"), "Zeilenumbruch bleibt, Tabulator und Trenner fallen weg")
    }

    func testRueckblickWirdAufEinBisVierundzwanzigBegrenzt() throws {
        let alle = try eintraege([0, -5, 1, 24, 48, .max].enumerated().map { erinnerung($0.offset + 1, rueckblick: $0.element) })
        XCTAssertEqual(alle.map { $0["lookbackHours"] as? Int }, [1, 1, 1, 24, 24, 24])
    }

    func testDoppelteKennungBleibtEinmal() throws {
        let alle = try eintraege([erinnerung(1, "Erste"), erinnerung(1, "Zweite"),
                                  erinnerung(2, "Dritte", claude: herkunft("claude.doppelt")),
                                  erinnerung(3, "Vierte", claude: herkunft("claude.doppelt"))])
        XCTAssertEqual(alle.map { $0["title"] as? String }, ["Dritte", "Erste"])
    }

    func testHoechstensFuenfzigUndClaudeZuerst() throws {
        let viele = (1...55).map { erinnerung($0) } + [erinnerung(99, claude: herkunft("claude.zuletzt"))]
        let alle = try eintraege(viele)
        XCTAssertEqual(ids(alle), ["claude.zuletzt"] + (1...49).map(ownId))
    }

    // MARK: - Schluessel und Groesse

    func testOhneListeFehltDerSchluesselMitLeererListeIstErLeer() throws {
        XCTAssertNil(try wurzel(baue(nil))["reminders"])
        XCTAssertEqual(try eintraege([]).count, 0)
    }

    /// Verhalten: Reicht der Platz auch ohne Gewohnheiten nicht, entfallen die Erinnerungen; Meditation und Workout gehen weiter hinaus.
    func testZuGrosseAbschriftGehtOhneErinnerungenHinaus() throws {
        let uebungen = (0..<400).map { i in
            ClaudeStoredExercise(id: UUID(), name: "Uebung \(i)", nameEn: nil, category: "core", effect: String(repeating: "e", count: 200),
                                 instructions: String(repeating: "a", count: i < 10 ? 1500 : 60), notes: nil, claude: herkunft("claude.uebung-\(i)"))
        }
        let grenze = 262_144, text = String(repeating: "🙂", count: 200)
        let viele = (1...50).map { erinnerung($0, text: text) }
        let ohne = baue(nil, exercises: uebungen)
        XCTAssertLessThan(ohne.count, grenze, "Aufbau: ohne Erinnerungen muss es passen")
        let knapp = baue([erinnerung(1)], exercises: Array(uebungen.prefix(10)))
        XCTAssertEqual(try eintraege(knapp).count, 1, "Passt es, bleiben sie")
        XCTAssertEqual(baue(viele, exercises: uebungen), ohne, "Aufbau: mit Erinnerungen muss es zu gross sein")
    }

    /// Verhalten: Passt die Abschrift nicht, entfallen zuerst Gewohnheiten und Plaene (mit Vermerk), die Erinnerungen bleiben, auch die an
    /// eine Karte; erst wenn es auch dann zu gross ist, entfallen sie. Seit #267 D3 in dieser Reihenfolge (vorher entfielen die Erinnerungen
    /// vor den Gewohnheiten): So nennt der Vermerk `shortened` alles, was neben ihnen fehlt, und braucht keinen Wert, den der Dienst ablehnt.
    func testGewohnheitenUndPlaeneEntfallenVorDenErinnerungen() throws {
        let (tracker, itemId, container) = try kartenTracker()
        try withExtendedLifetime(container) {
            let liste = [erinnerung(1), erinnerung(2, ziel: .card(itemId: itemId))]
            let plan = TranscriptTestSupport.plan(start: "2026-12-05", stages: [.impulses(["Eins", "Zwei", "Drei"])])
            @MainActor func uebung(_ n: Int, _ laenge: Int) -> ClaudeStoredExercise {
                ClaudeStoredExercise(id: uuid(5000 + n), name: "Uebung \(n)", nameEn: nil, category: "core", effect: "Wirkung",
                                     instructions: String(repeating: "a", count: laenge), notes: nil, claude: herkunft("claude.fuell-\(n)"))
            }
            @MainActor func frei(_ uebungen: [ClaudeStoredExercise]) -> Int {
                let data = baue(liste, trackers: [tracker], withoutHabits: true, exercises: uebungen)
                return (try? wurzel(data))?["reminders"] == nil ? 0 : 262_144 - data.count   // ohne Erinnerungen war es schon zu gross
            }
            var fuellung: [ClaudeStoredExercise] = []
            while frei(fuellung) > 2500 { fuellung.append(uebung(fuellung.count, 1500)) }
            let letzte = try XCTUnwrap(stride(from: 1500, to: 0, by: -20).map { fuellung + [uebung(999, $0)] }.first { frei($0) > 60 })   // 60: Platz fuer den Vermerk
            XCTAssertLessThan(frei(letzte), 400, "Aufbau: fuer Gewohnheiten und Plaene darf kein Platz sein")

            let knapp = baue(liste, trackers: [tracker], challenges: [plan], exercises: letzte), root = try wurzel(knapp)
            XCTAssertEqual(ids(try eintraege(knapp)), [ownId(1), ownId(2)], "die Erinnerungen bleiben")
            XCTAssertNil(root["trackers"]); XCTAssertNil(root["challenges"])
            XCTAssertEqual((root["shortened"] as? Json)?["omitted"] as? [String], ["trackers", "challenges"])

            let viele = liste + (3...9).map { erinnerung($0) }
            let zuGross = try wurzel(baue(viele, trackers: [tracker], challenges: [plan], exercises: letzte))
            XCTAssertNil(zuGross["reminders"], "auch ohne Gewohnheiten zu gross: dann ohne Erinnerungen")
            XCTAssertEqual((zuGross["shortened"] as? Json)?["omitted"] as? [String], ["trackers", "challenges"])
        }
    }

    // MARK: - Gespeicherte Liste

    private func defaults() -> UserDefaults {
        let name = "ReminderTranscriptTests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return d
    }

    /// Verhalten: Fehlt die Liste, gibt es keine Erinnerung; ist sie unlesbar, fehlt der Schluessel, und nichts wird blockiert.
    func testGespeicherteListeLesbarFehlendUnlesbar() throws {
        let d = defaults()
        XCTAssertEqual(TranscriptBuilder.readCurrent(defaults: d).reminders, [])
        d.set(Data(), forKey: ClaudeStore.smartRemindersKey)
        XCTAssertEqual(TranscriptBuilder.readCurrent(defaults: d).reminders, [])
        let liste = [erinnerung(1, ziel: .noalc)]
        d.set(try JSONEncoder().encode(liste), forKey: ClaudeStore.smartRemindersKey)
        XCTAssertEqual(TranscriptBuilder.readCurrent(defaults: d).reminders, liste)
        d.set(Data("kaputt".utf8), forKey: ClaudeStore.smartRemindersKey)
        let input = TranscriptBuilder.readCurrent(defaults: d)
        XCTAssertNil(input.reminders)
        XCTAssertFalse(input.unreadable, "Eine unlesbare Erinnerungsliste darf die Abschrift nicht blockieren")
    }

    // MARK: - Goldendatei

    /// Fester Bestand: jede Zielart, eigene und von Claude, dazu Eintraege, die gekuerzt werden oder entfallen.
    private func goldenBestand(_ karte: String) -> [SmartReminder] {
        var wasser = erinnerung(14, "Trinken", text: "Ein Glas Wasser?", um: "2026-12-01T11:00:00+01:00", tage: Set(Weekday.allCases), rueckblick: 3)
        wasser.trackerID = uuid(77)
        wasser.trackerName = "Wasser"
        var angepasst = erinnerung(2, "Abendkarte", text: "Wie war die Nacht?", um: "2026-12-01T08:05:00+01:00", tage: [.saturday, .sunday],
                                   rueckblick: 24, ziel: .card(itemId: karte), claude: herkunft("claude.golden-erinnerung-karte", rev: 2, why: ""))
        angepasst.modifiedAt = date("2026-12-06T09:00:00Z")
        return [
            erinnerung(11, "Morgens sitzen", text: "Zehn Minuten.\nMehr nicht.", um: "2026-12-01T07:00:00+01:00",
                       tage: [.friday, .monday], rueckblick: 24, an: false),
            erinnerung(12, "Bewegen", text: "Zeit fuer Kraft.", um: "2026-12-01T18:00:00+01:00", tage: [.tuesday], rueckblick: 48, art: .workout),
            erinnerung(1, "Kraft am Abend", text: "Dein Programm wartet.", um: "2026-12-01T19:30:00+01:00", tage: [.tuesday, .thursday],
                       rueckblick: 20, art: .workout, ziel: .workout(programId: "claude.golden-kraft"),
                       claude: herkunft("claude.golden-erinnerung-kraft", paket: true)),
            erinnerung(21, "Ziel weg", ziel: .workout(programId: "claude.geloescht")),
            erinnerung(22, "Karte weg", ziel: .card(itemId: "claude.geloescht"), claude: herkunft("claude.golden-karte-weg")),
            erinnerung(23, "Nie", tage: []),
            erinnerung(24, "Ohne Text", text: ""),
            angepasst,
            erinnerung(13, "Eintragen", text: "NoAlc eintragen.", um: "2026-12-01T09:00:00+01:00", tage: [.wednesday], rueckblick: 1, art: .noalc),
            wasser,
            erinnerung(15, "Ruhig atmen", text: "Meine Ruhe.", um: "2026-12-01T22:15:00+01:00", tage: [.sunday],
                       ziel: .breath(breathId: "own." + atemId.uuidString.lowercased())),
            erinnerung(11, "Doppelte Kennung"),
        ]
    }

    /// Verhalten: Aus dem festen Bestand entsteht Feld fuer Feld die von Hand geschriebene Goldendatei reminders.json.
    func testFesterBestandGleichGoldendatei() throws {
        let (tracker, itemId, container) = try kartenTracker()
        try withExtendedLifetime(container) {
            let ist = try wurzel(baue(goldenBestand(itemId), trackers: [tracker]))
            let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
                .appendingPathComponent("../Contracts/transcript/app-generated/reminders.json").standardized
            let golden = try wurzel(try Data(contentsOf: url))
            XCTAssertEqual(try text(ist["reminders"] ?? "fehlt"), try text(try XCTUnwrap(golden["reminders"])), "Erinnerungen")
            XCTAssertEqual(Set(ist.keys), Set(golden.keys))
            for teil in golden.keys where teil != "reminders" {
                XCTAssertEqual(try text(ist[teil] ?? "fehlt"), try text(try XCTUnwrap(golden[teil])), teil)
            }
        }
    }
}
