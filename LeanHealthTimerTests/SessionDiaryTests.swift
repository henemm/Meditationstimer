//
//  SessionDiaryTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #49: Tagebuch der Einheiten (AC-1 bis AC-8).
//  Spec: DOCS/specs/features/feature-49-tagebuch.md
//  Eigene UserDefaults-Suite je Test, feste Uhr ueber `SessionDiary(defaults:now:)`.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class SessionDiaryTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!
    private var clock = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 86_400

    override func setUp() {
        super.setUp()
        suiteName = "SessionDiaryTests." + UUID().uuidString
        defaults = UserDefaults(suiteName: suiteName)
        clock = Date(timeIntervalSince1970: 1_800_000_000)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    private func makeDiary() -> SessionDiary {
        SessionDiary(defaults: defaults, now: { [unowned self] in self.clock })
    }

    @discardableResult
    private func recordWorkout(_ diary: SessionDiary, at start: Date, seconds: Int = 600) -> UUID {
        diary.record(kind: .workout, programId: "own.x", startedAt: start, durationSeconds: seconds, completed: true)
    }

    // MARK: - AC-1

    /// Verhalten: Eine Einheit landet mit allen Feldern im Tagebuch, ohne Rueckmeldung.
    func testRecordLegtEintragAn() {
        let diary = makeDiary()
        let t0 = clock.addingTimeInterval(-3600)
        let id = diary.record(kind: .workout, programId: "own.x", startedAt: t0, durationSeconds: 600, completed: true)
        let entries = diary.entries()
        XCTAssertEqual(entries.count, 1)
        let e = entries[0]
        XCTAssertEqual(e.id, id)
        XCTAssertEqual(e.kind, .workout)
        XCTAssertEqual(e.programId, "own.x")
        XCTAssertEqual(e.startedAt, t0)
        XCTAssertEqual(e.durationSeconds, 600)
        XCTAssertTrue(e.completed)
        XCTAssertNil(e.rating)
        XCTAssertNil(e.note)
    }

    // MARK: - AC-2

    /// Verhalten: Zweimal dieselbe Einheit (gleiche Art, gleicher Beginn) ergibt einen Eintrag.
    func testGleicheArtUndStartWirdNichtDoppeltGespeichert() {
        let diary = makeDiary()
        let t0 = clock.addingTimeInterval(-3600)
        let first = recordWorkout(diary, at: t0)
        let second = recordWorkout(diary, at: t0, seconds: 700)
        XCTAssertEqual(first, second)
        XCTAssertEqual(diary.entries().count, 1)
    }

    /// Verhalten: Gleicher Beginn bei anderer Art ist eine eigene Einheit.
    func testGleicherStartAndereArtIstEigenerEintrag() {
        let diary = makeDiary()
        let t0 = clock.addingTimeInterval(-3600)
        let a = recordWorkout(diary, at: t0)
        let b = diary.record(kind: .breath, programId: nil, startedAt: t0, durationSeconds: 120, completed: true)
        XCTAssertNotEqual(a, b)
        XCTAssertEqual(diary.entries().count, 2)
    }

    // MARK: - AC-3

    /// Verhalten: Eintraege aelter als 90 Tage entfallen, juengere bleiben.
    func testEintraegeAelterAls90TageEntfallen() {
        let now = clock
        let diary = makeDiary()
        clock = now.addingTimeInterval(-91 * day + 3600)   // zum Aufnahmezeitpunkt noch jung
        let old = recordWorkout(diary, at: now.addingTimeInterval(-91 * day))
        clock = now.addingTimeInterval(-89 * day)
        let recent = recordWorkout(diary, at: now.addingTimeInterval(-89 * day))
        clock = now
        let fresh = recordWorkout(diary, at: now.addingTimeInterval(-60))
        let ids = diary.entries().map(\.id)
        XCTAssertTrue(ids.contains(recent), "89 Tage alter Eintrag muss bleiben")
        XCTAssertTrue(ids.contains(fresh))
        XCTAssertFalse(ids.contains(old), "91 Tage alter Eintrag muss entfallen")
    }

    // MARK: - AC-4

    /// Verhalten: Hoechstens 1000 Eintraege; der aelteste entfaellt, der neue bleibt.
    func testHoechstens1000EintraegeNeuesteBleiben() {
        let diary = makeDiary()
        var firstId: UUID?
        for i in 0..<1000 {
            // i = 999 ist der aelteste (999 Minuten vor now), alle innerhalb 90 Tage
            let id = recordWorkout(diary, at: clock.addingTimeInterval(-Double(i + 1) * 60))
            if i == 999 { firstId = id }
        }
        XCTAssertEqual(diary.entries().count, 1000)
        let newId = recordWorkout(diary, at: clock)
        let entries = diary.entries()
        XCTAssertEqual(entries.count, 1000)
        XCTAssertTrue(entries.contains { $0.id == newId }, "Neuer Eintrag bleibt")
        XCTAssertFalse(entries.contains { $0.id == firstId }, "Aeltester Eintrag entfaellt")
    }

    // MARK: - AC-5

    private func noteAfterSetFeedback(_ input: String) -> String? {
        let diary = makeDiary()
        let id = recordWorkout(diary, at: clock.addingTimeInterval(-600))
        diary.setFeedback(id: id, rating: .right, note: input)
        return diary.entries().first { $0.id == id }?.note
    }

    /// Verhalten: Notiz wird getrimmt und einzeilig.
    func testNotizWirdGetrimmtUndEinzeilig() {
        XCTAssertEqual(noteAfterSetFeedback("  Nach der Planke\nwar Schluss.  "), "Nach der Planke war Schluss.")
        let tabbed = noteAfterSetFeedback("a\tb\r\nc")
        XCTAssertEqual(tabbed, "a b c")
        XCTAssertFalse(tabbed?.contains("\n") ?? true)
        XCTAssertFalse(tabbed?.contains("\t") ?? true)
    }

    /// Verhalten: Nur Leerraum ergibt keine Notiz.
    func testLeereNotizWirdNil() {
        XCTAssertNil(noteAfterSetFeedback("   "))
    }

    /// Verhalten: Notiz ist hoechstens 200 Zeichen lang.
    func testNotizWirdAuf200Zeichenbegrenzt() {
        let result = noteAfterSetFeedback(String(repeating: "x", count: 250))
        XCTAssertEqual(result?.count, 200)
    }

    // MARK: - AC-6

    /// Verhalten: Bewertung und Notiz werden am Workout-Eintrag gespeichert.
    func testSetFeedbackSchreibtBewertungUndNotiz() {
        let diary = makeDiary()
        let id = recordWorkout(diary, at: clock.addingTimeInterval(-600))
        diary.setFeedback(id: id, rating: .tooHard, note: "Zu viel")
        let e = diary.entries().first { $0.id == id }
        XCTAssertEqual(e?.rating, .tooHard)
        XCTAssertEqual(e?.note, "Zu viel")
    }

    /// Verhalten: Unbekannte Kennung aendert nichts; bei Meditation/Atem bleibt die Bewertung leer.
    func testSetFeedbackIgnoriertUnbekannteIdUndNichtWorkout() {
        let diary = makeDiary()
        let w = recordWorkout(diary, at: clock.addingTimeInterval(-900))
        let m = diary.record(kind: .meditation, programId: nil, startedAt: clock.addingTimeInterval(-800),
                             durationSeconds: 300, completed: true)
        let b = diary.record(kind: .breath, programId: "own.y", startedAt: clock.addingTimeInterval(-700),
                             durationSeconds: 120, completed: true)
        let before = diary.entries()
        diary.setFeedback(id: UUID(), rating: .tooEasy, note: "x")
        XCTAssertEqual(diary.entries(), before, "Unbekannte id darf nichts aendern")
        diary.setFeedback(id: m, rating: .right, note: "n")
        diary.setFeedback(id: b, rating: .right, note: "n")
        let after = diary.entries()
        XCTAssertNil(after.first { $0.id == m }?.rating)
        XCTAssertNil(after.first { $0.id == b }?.rating)
        XCTAssertNil(after.first { $0.id == w }?.rating)
    }

    /// Verhalten: Die gespeicherten Rohwerte sind die des Rueckblick-Formats (B3).
    func testBewertungRohwerteEntsprechenB3() throws {
        XCTAssertEqual(SessionDiaryEntry.Rating.tooEasy.rawValue, "too_easy")
        XCTAssertEqual(SessionDiaryEntry.Rating.right.rawValue, "right")
        XCTAssertEqual(SessionDiaryEntry.Rating.tooHard.rawValue, "too_hard")
        XCTAssertEqual(SessionDiaryEntry.Kind.meditation.rawValue, "meditation")
        XCTAssertEqual(SessionDiaryEntry.Kind.workout.rawValue, "workout")
        XCTAssertEqual(SessionDiaryEntry.Kind.breath.rawValue, "breath")
        let diary = makeDiary()
        let id = recordWorkout(diary, at: clock.addingTimeInterval(-600))
        diary.setFeedback(id: id, rating: .tooHard, note: nil)
        let entry = try XCTUnwrap(diary.entries().first)
        let json = String(decoding: try JSONEncoder().encode(entry), as: UTF8.self)
        XCTAssertTrue(json.contains("\"too_hard\""), json)
        XCTAssertTrue(json.contains("\"workout\""), json)
    }

    // MARK: - AC-7

    /// Verhalten: Kennung eines Programms folgt der Regel des Rueckblick-Exports.
    /// (Vergleich gegen die Regel aus TranscriptBuilder.meta: `own.` + UUID klein.)
    func testProgrammKennungFolgtTranscriptBuilderRegel() {
        let u = UUID()
        XCTAssertEqual(SessionDiary.programId(claudeItemId: "claude.ruecken-a-7hq2mz", uuid: u),
                       "claude.ruecken-a-7hq2mz")
        XCTAssertEqual(SessionDiary.programId(claudeItemId: nil, uuid: u), "own." + u.uuidString.lowercased())
    }

    // MARK: - AC-8

    /// Verhalten: Das Tagebuch ueberlebt einen Neustart (neue Instanz, gleicher Speicher).
    func testTagebuchUeberlebtNeueInstanz() {
        let t0 = clock.addingTimeInterval(-600)
        let id = recordWorkout(makeDiary(), at: t0, seconds: 321)
        let again = makeDiary().entries()
        XCTAssertEqual(again.count, 1)
        XCTAssertEqual(again.first?.id, id)
        XCTAssertEqual(again.first?.durationSeconds, 321)
        XCTAssertEqual(again.first?.startedAt, t0)
    }

    /// Verhalten: Beschaedigter Speicher ergibt eine leere Liste, ohne Absturz.
    func testBeschaedigterSpeicherErgibtLeereListe() {
        defaults.set(Data("das ist kein json {{{".utf8), forKey: "sessionDiary")
        XCTAssertEqual(makeDiary().entries(), [])
    }

    /// Verhalten: Dauer wird auf 0 bis 86 400 Sekunden begrenzt.
    func testDauerWirdBegrenzt() {
        let diary = makeDiary()
        let neg = recordWorkout(diary, at: clock.addingTimeInterval(-300), seconds: -5)
        let huge = recordWorkout(diary, at: clock.addingTimeInterval(-200), seconds: 200_000)
        let entries = diary.entries()
        XCTAssertEqual(entries.first { $0.id == neg }?.durationSeconds, 0)
        XCTAssertEqual(entries.first { $0.id == huge }?.durationSeconds, 86_400)
    }

    // MARK: - #163 AC-10: holdSeconds

    /// Verhalten (AC-10): Eine Einheit mit zwei Halten speichert die gehaltenen Sekunden in Reihenfolge.
    func testHoldSecondsRundreise() {
        let diary = makeDiary()
        let t0 = clock.addingTimeInterval(-3600)
        diary.record(kind: .breath, programId: nil, startedAt: t0, durationSeconds: 300, completed: true, holdSeconds: [42, 65])
        XCTAssertEqual(diary.entries().first?.holdSeconds, [42, 65])
        let again = makeDiary().entries()
        XCTAssertEqual(again.first?.holdSeconds, [42, 65])
    }

    /// Verhalten (AC-10): Ohne Halten (Standard und leere Liste) ist `holdSeconds` nil.
    func testHoldSecondsLeerIstNil() {
        let diary = makeDiary()
        diary.record(kind: .breath, programId: nil, startedAt: clock.addingTimeInterval(-3600), durationSeconds: 300, completed: true)
        diary.record(kind: .breath, programId: nil, startedAt: clock.addingTimeInterval(-1800), durationSeconds: 300, completed: true, holdSeconds: [])
        let entries = diary.entries()
        XCTAssertEqual(entries.count, 2)
        XCTAssertTrue(entries.allSatisfy { $0.holdSeconds == nil })
    }

    /// Verhalten (AC-10): Negative Werte werden auf 0 geklemmt.
    func testHoldSecondsNegativeWerteAufNullGeklemmt() {
        let diary = makeDiary()
        diary.record(kind: .breath, programId: nil, startedAt: clock.addingTimeInterval(-3600), durationSeconds: 300, completed: true, holdSeconds: [-4, 10])
        XCTAssertEqual(diary.entries().first?.holdSeconds, [0, 10])
    }

    /// Verhalten (AC-10): Ein Altbestand im Speicher ohne das Feld wird unveraendert gelesen.
    func testHoldSecondsEintragOhneFeldDekodiertUndKodiertNichts() throws {
        let diary = makeDiary()
        diary.record(kind: .meditation, programId: nil, startedAt: clock.addingTimeInterval(-60), durationSeconds: 60, completed: true)
        let stored = try XCTUnwrap(diary.entries().first)
        let data = try JSONEncoder().encode(stored)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("holdSeconds"), "nil darf nicht kodiert werden")
        XCTAssertNil(try JSONDecoder().decode(SessionDiaryEntry.self, from: data).holdSeconds)
    }

    // MARK: - #191 AC-5 / AC-6: Thema an der Meditations-Sitzung

    @discardableResult
    private func recordMeditation(_ diary: SessionDiary, secondsAgo: TimeInterval = 600) -> UUID {
        diary.record(kind: .meditation, programId: nil, startedAt: clock.addingTimeInterval(-secondsAgo),
                     durationSeconds: 300, completed: true)
    }

    // MARK: - #395 Rueckblick nur mit Satz

    /// Verhalten: Der Satz der Sitzung steht im Tagebuch, ohne Satz bleibt das Feld leer.
    func testRecordMerktSichDenSatz() {
        let diary = makeDiary()
        let with = diary.record(kind: .meditation, programId: nil, startedAt: clock.addingTimeInterval(-600),
                                durationSeconds: 300, completed: true, intention: "Ich bin hier.")
        let without = recordMeditation(diary, secondsAgo: 300)
        XCTAssertEqual(diary.entries().first { $0.id == with }?.intention, "Ich bin hier.")
        XCTAssertNil(diary.entries().first { $0.id == without }?.intention)
    }

    /// Verhalten: Antwort "Teils" und Notiz landen an der Meditation; Notiz bereinigt wie beim Workout, keine Bewertung.
    func testSetReflectionSchreibtAntwortUndNotiz() {
        let diary = makeDiary()
        let id = diary.record(kind: .meditation, programId: nil, startedAt: clock.addingTimeInterval(-600),
                              durationSeconds: 300, completed: true, intention: "Ruhig atmen.")
        diary.setReflection(id: id, carried: .partly, note: "  Am Ende\nunruhig  ")
        let e = makeDiary().entries().first { $0.id == id }
        XCTAssertEqual(e?.carried, .partly)
        XCTAssertEqual(e?.note, "Am Ende unruhig")
        XCTAssertNil(e?.rating)
        XCTAssertEqual(e?.intention, "Ruhig atmen.")
    }

    /// Verhalten: Ohne Antwort und mit leerer Notiz bleibt die Sitzung ohne Rueckblick.
    func testSetReflectionLeerSpeichertNichts() {
        let diary = makeDiary()
        let id = recordMeditation(diary)
        diary.setReflection(id: id, carried: nil, note: "   ")
        let e = diary.entries().first { $0.id == id }
        XCTAssertNil(e?.carried)
        XCTAssertNil(e?.note)
    }

    /// Verhalten: Workout, Atemuebung und unbekannte Kennung bekommen keinen Rueckblick.
    func testSetReflectionNurFuerMeditation() {
        let diary = makeDiary()
        let w = recordWorkout(diary, at: clock.addingTimeInterval(-900))
        let b = diary.record(kind: .breath, programId: "own.y", startedAt: clock.addingTimeInterval(-700),
                             durationSeconds: 120, completed: true)
        let before = diary.entries()
        diary.setReflection(id: w, carried: .yes, note: "x")
        diary.setReflection(id: b, carried: .yes, note: "x")
        diary.setReflection(id: UUID(), carried: .yes, note: "x")
        XCTAssertEqual(diary.entries(), before)
    }

    /// Verhalten: Alte Eintraege ohne die neuen Felder bleiben lesbar (Thema bleibt erhalten).
    func testAlteEintraegeOhneSatzBleibenLesbar() throws {
        let old = #"[{"id":"6F1D6A52-0D2B-4E37-9C0A-111111111111","startedAt":0,"kind":"meditation","durationSeconds":600,"completed":true,"note":"Dankbarkeit"}]"#
        defaults.set(Data(old.utf8), forKey: SessionDiary.key)
        let e = try XCTUnwrap(makeDiary().entries().first)
        XCTAssertEqual(e.note, "Dankbarkeit")
        XCTAssertNil(e.intention)
        XCTAssertNil(e.carried)
    }
}
