//
//  TrackerManagerSaveFailureTests.swift
//  #302 Punkt 1 (AC-1 bis AC-4): Scheitert das Speichern, bleibt nichts Ungespeichertes im Kontext,
//  es laufen keine Folgen (HealthKit, Smart Reminders), genau eine Protokollzeile ohne Inhalt,
//  und die Abschrift meldet nichts Ungespeichertes.
//
//  Festgelegte Schnittstelle: TrackerManager(save:followUps:report:), siehe Spec 302.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class TrackerManagerSaveFailureTests: XCTestCase {

    private struct DiskFull: Error {}

    /// Schaltbare Speicherstelle und Beobachtung von Folgen und Protokoll.
    private final class Probe {
        var failing = false
        var followUps: [(Tracker, TrackerLog)] = []
        var lines: [String] = []

        func manager() -> TrackerManager {
            TrackerManager(save: { [unowned self] context in
                if self.failing { throw DiskFull() }
                try context.save()
            }, followUps: { [unowned self] tracker, log in
                self.followUps.append((tracker, log))
            }, report: { [unowned self] line in
                self.lines.append(line)
            })
        }
    }

    private let secretName = "Geheimname-Tracker-302"
    private let secretNote = "Geheimnotiz-302"
    private let secretValue = 7_654_321

    private func makeContext() throws -> ModelContext {
        ModelContext(try CardTestSupport.makeContainer())
    }

    private func makeTracker() -> Tracker {
        Tracker(name: secretName, icon: "🔥", type: .good, trackingMode: .counter)
    }

    private func logs(_ context: ModelContext) throws -> [TrackerLog] { try context.fetch(FetchDescriptor<TrackerLog>()) }
    private func trackers(_ context: ModelContext) throws -> [Tracker] { try context.fetch(FetchDescriptor<Tracker>()) }

    private func assertOhneInhalt(_ lines: [String], file: StaticString = #filePath, line: UInt = #line) {
        for text in lines {
            XCTAssertFalse(text.contains(secretName), "Protokollzeile traegt den Namen: \(text)", file: file, line: line)
            XCTAssertFalse(text.contains(secretNote), "Protokollzeile traegt die Notiz: \(text)", file: file, line: line)
            XCTAssertFalse(text.contains(String(secretValue)), "Protokollzeile traegt den Wert: \(text)", file: file, line: line)
        }
    }

    // MARK: AC-1, AC-2, AC-3: logEntry

    /// Verhalten: Scheitert das Speichern eines Eintrags, ist er nicht mehr im Kontext, keine Folgen laufen,
    /// genau eine Protokollzeile ohne Name, Notiz und Wert.
    func test_logEntry_speichernScheitert_kontextSauber_keineFolgen_eineZeileOhneInhalt() throws {
        let context = try makeContext()
        let probe = Probe()
        let manager = probe.manager()
        let tracker = makeTracker()
        manager.createTracker(tracker, in: context)
        probe.followUps.removeAll(); probe.lines.removeAll()

        probe.failing = true
        _ = manager.logEntry(for: tracker, value: secretValue, note: secretNote, in: context)

        XCTAssertEqual(try logs(context).count, 0, "der nicht gespeicherte Eintrag darf nicht im Kontext bleiben")
        XCTAssertEqual(tracker.logs.count, 0, "auch nicht in der Beziehung des Trackers")
        XCTAssertEqual(probe.followUps.count, 0, "keine Folgen (HealthKit, Smart Reminders) nach Fehlschlag")
        XCTAssertEqual(probe.lines.count, 1, "genau eine Protokollzeile")
        assertOhneInhalt(probe.lines)
    }

    /// Verhalten: Gelingt das Speichern, ist der Eintrag da, die Folgen laufen genau einmal, keine Protokollzeile.
    func test_logEntry_speichernGelingt_eintragDa_folgenEinmal_keineZeile() throws {
        let context = try makeContext()
        let probe = Probe()
        let manager = probe.manager()
        let tracker = makeTracker()
        manager.createTracker(tracker, in: context)

        let log = manager.logEntry(for: tracker, value: 1, note: secretNote, in: context)

        XCTAssertEqual(try logs(context).count, 1)
        XCTAssertEqual(probe.followUps.count, 1, "Folgen genau einmal")
        XCTAssertTrue(probe.followUps.first?.0 === tracker)
        XCTAssertTrue(probe.followUps.first?.1 === log)
        XCTAssertEqual(probe.lines.count, 0, "keine Protokollzeile bei Erfolg")
    }

    // MARK: AC-1, AC-3: createTracker, deleteTracker, removeLastLogToday

    /// Verhalten: createTracker bei Speicherfehler laesst keinen Tracker im Kontext zurueck; eine Zeile, kein Wurf.
    func test_createTracker_speichernScheitert_trackerNichtImKontext() throws {
        let context = try makeContext()
        let probe = Probe()
        let manager = probe.manager()
        probe.failing = true

        manager.createTracker(makeTracker(), in: context)

        XCTAssertEqual(try trackers(context).count, 0)
        XCTAssertEqual(probe.lines.count, 1)
        assertOhneInhalt(probe.lines)
    }

    /// Verhalten: deleteTracker bei Speicherfehler laesst den gespeicherten Tracker bestehen; eine Zeile, kein Wurf.
    func test_deleteTracker_speichernScheitert_trackerBleibt() throws {
        let context = try makeContext()
        let probe = Probe()
        let manager = probe.manager()
        let tracker = makeTracker()
        manager.createTracker(tracker, in: context)
        XCTAssertEqual(try trackers(context).count, 1, "Voraussetzung: gespeichert")
        probe.lines.removeAll()

        probe.failing = true
        manager.deleteTracker(tracker, from: context)

        XCTAssertEqual(try trackers(context).count, 1, "Loeschen wurde nicht gespeichert, der Tracker bleibt")
        XCTAssertEqual(probe.lines.count, 1)
        assertOhneInhalt(probe.lines)
    }

    /// Verhalten: removeLastLogToday bei Speicherfehler laesst den Eintrag bestehen; eine Zeile, kein Wurf.
    func test_removeLastLogToday_speichernScheitert_logBleibt() throws {
        let context = try makeContext()
        let probe = Probe()
        let manager = probe.manager()
        let tracker = makeTracker()
        manager.createTracker(tracker, in: context)
        _ = manager.logEntry(for: tracker, value: 1, in: context)
        XCTAssertEqual(try logs(context).count, 1, "Voraussetzung: gespeichert")
        probe.lines.removeAll()

        probe.failing = true
        manager.removeLastLogToday(for: tracker, in: context)

        XCTAssertEqual(try logs(context).count, 1, "Zuruecknehmen wurde nicht gespeichert, der Eintrag bleibt")
        XCTAssertEqual(tracker.logs.count, 1)
        XCTAssertEqual(probe.lines.count, 1)
        assertOhneInhalt(probe.lines)
    }

    // MARK: AC-4: Abschrift

    private func gewohnheiten(_ context: ModelContext) throws -> Data {
        let items = HabitTranscript.items(try trackers(context), now: AppClock.now, calendar: .current, window: 7)
        return try JSONSerialization.data(withJSONObject: items, options: [.sortedKeys])
    }

    /// Verhalten: Nach gescheitertem logEntry meldet die Abschrift den Eintrag nicht (gleich wie vorher);
    /// nach gelungenem Speichern aendert er sie (Gegenprobe).
    func test_abschrift_nachGescheitertemLogEntry_ohneDenEintrag() throws {
        let context = try makeContext()
        let probe = Probe()
        let manager = probe.manager()
        // Gewohnheit von Claude (Zaehler, ohne selbstfuellende Karte): nur deren Eintraege stehen als progress in der Abschrift.
        let tracker = try CardTestSupport.applyExample("tracker-counter.json", context: context)
        try context.save()
        XCTAssertNotNil(tracker.claudeOrigin, "Voraussetzung: Claude-Herkunft")
        let vorher = try gewohnheiten(context)

        probe.failing = true
        _ = manager.logEntry(for: tracker, value: 1, in: context)
        let nachFehler = try gewohnheiten(context)
        XCTAssertEqual(nachFehler, vorher, "die Abschrift darf den ungespeicherten Eintrag nicht enthalten")

        probe.failing = false
        _ = manager.logEntry(for: tracker, value: 1, in: context)
        let nachErfolg = try gewohnheiten(context)
        XCTAssertNotEqual(nachErfolg, vorher, "Gegenprobe: ein gespeicherter Eintrag veraendert die Abschrift")
    }
}
