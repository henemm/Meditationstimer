//
//  LiveActivityContentStateTests.swift
//  LeanHealthTimerTests
//
//  TDD RED: Tests für Workout Phase Timer in Live Activity
//  Feature: phaseEndDate Feld im ContentState für Dual-Timer-Anzeige
//

import XCTest
@testable import Lean_Health_Timer

#if canImport(ActivityKit)
import ActivityKit

final class LiveActivityContentStateTests: XCTestCase {

    // MARK: - phaseEndDate Field Exists

    /// RED: ContentState soll ein optionales phaseEndDate Feld haben
    func testContentState_hasPhaseEndDate() {
        let now = Date()
        let phaseEnd = now.addingTimeInterval(30)
        let sessionEnd = now.addingTimeInterval(600)

        let state = MeditationAttributes.ContentState(
            endDate: sessionEnd,
            phase: 1,
            ownerId: "WorkoutsTab",
            isPaused: false,
            phaseEndDate: phaseEnd
        )

        XCTAssertEqual(state.phaseEndDate, phaseEnd, "phaseEndDate sollte gesetzt sein")
    }

    /// RED: phaseEndDate soll optional (nil) sein für Nicht-Workout-Activities
    func testContentState_phaseEndDate_nilForMeditation() {
        let sessionEnd = Date().addingTimeInterval(600)

        let state = MeditationAttributes.ContentState(
            endDate: sessionEnd,
            phase: 1,
            ownerId: "OffenTab",
            isPaused: false,
            phaseEndDate: nil
        )

        XCTAssertNil(state.phaseEndDate, "phaseEndDate sollte nil sein für Meditation")
    }

    // MARK: - Codable (Serialisierung für ActivityKit)

    /// RED: ContentState mit phaseEndDate muss korrekt serialisiert/deserialisiert werden
    func testContentState_encodeDecode_withPhaseEndDate() throws {
        let now = Date()
        let phaseEnd = now.addingTimeInterval(30)
        let sessionEnd = now.addingTimeInterval(600)

        let original = MeditationAttributes.ContentState(
            endDate: sessionEnd,
            phase: 1,
            ownerId: "WorkoutsTab",
            isPaused: false,
            phaseEndDate: phaseEnd
        )

        let encoder = JSONEncoder()
        let data = try encoder.encode(original)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(MeditationAttributes.ContentState.self, from: data)

        XCTAssertEqual(decoded.phaseEndDate, original.phaseEndDate, "phaseEndDate sollte nach Encode/Decode identisch sein")
        XCTAssertEqual(decoded.endDate, original.endDate)
        XCTAssertEqual(decoded.phase, original.phase)
        XCTAssertEqual(decoded.ownerId, original.ownerId)
        XCTAssertEqual(decoded.isPaused, original.isPaused)
    }

    /// RED: ContentState OHNE phaseEndDate muss weiterhin korrekt deserialisiert werden (Backward Compatibility)
    func testContentState_decode_withoutPhaseEndDate_backwardCompatible() throws {
        // Simuliere altes JSON ohne phaseEndDate Feld
        let json = """
        {
            "endDate": 1000000000,
            "phase": 2,
            "isPaused": false
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        let state = try decoder.decode(MeditationAttributes.ContentState.self, from: json)

        XCTAssertNil(state.phaseEndDate, "phaseEndDate sollte nil sein wenn nicht im JSON vorhanden")
        XCTAssertEqual(state.phase, 2)
        XCTAssertFalse(state.isPaused)
    }

    // MARK: - Hashable (für ActivityKit State Diffing)

    /// RED: Zwei States mit unterschiedlichem phaseEndDate sollen NICHT gleich sein
    func testContentState_hashable_differentPhaseEndDate() {
        let now = Date()
        let sessionEnd = now.addingTimeInterval(600)

        let state1 = MeditationAttributes.ContentState(
            endDate: sessionEnd,
            phase: 1,
            ownerId: "WorkoutsTab",
            isPaused: false,
            phaseEndDate: now.addingTimeInterval(30)
        )

        let state2 = MeditationAttributes.ContentState(
            endDate: sessionEnd,
            phase: 1,
            ownerId: "WorkoutsTab",
            isPaused: false,
            phaseEndDate: now.addingTimeInterval(15)
        )

        XCTAssertNotEqual(state1, state2, "States mit unterschiedlichem phaseEndDate sollen ungleich sein")
    }

    /// RED: Zwei States mit gleichem phaseEndDate (nil) sollen gleich sein
    func testContentState_hashable_bothNilPhaseEndDate() {
        let sessionEnd = Date().addingTimeInterval(600)

        let state1 = MeditationAttributes.ContentState(
            endDate: sessionEnd,
            phase: 1,
            ownerId: "OffenTab",
            isPaused: false,
            phaseEndDate: nil
        )

        let state2 = MeditationAttributes.ContentState(
            endDate: sessionEnd,
            phase: 1,
            ownerId: "OffenTab",
            isPaused: false,
            phaseEndDate: nil
        )

        XCTAssertEqual(state1, state2, "States mit gleichem phaseEndDate (nil) sollen gleich sein")
    }

    // MARK: - #169 Schritt-Felder (AC-1 bis AC-3)

    private func decodeState(_ json: String) throws -> MeditationAttributes.ContentState {
        try JSONDecoder().decode(MeditationAttributes.ContentState.self, from: Data(json.utf8))
    }

    /// AC-1: Alte JSON ohne die sechs neuen Felder bleibt gueltig (mit und ohne phaseEndDate).
    func testContentState_decode_withoutStepFields_backwardCompatible() throws {
        let withoutPhase = try decodeState(#"{"endDate": 1000000000, "phase": 1, "isPaused": false}"#)
        let withPhase = try decodeState(
            #"{"endDate": 1000000000, "phase": 2, "isPaused": true, "ownerId": "WorkoutsTab", "phaseEndDate": 999999990}"#)
        for state in [withoutPhase, withPhase] {
            XCTAssertNil(state.stepLabel)
            XCTAssertNil(state.stepKind)
            XCTAssertNil(state.stepReps)
            XCTAssertNil(state.stepStartDate)
            XCTAssertNil(state.stepElapsed)
            XCTAssertNil(state.totalOpen)
        }
        XCTAssertNil(withoutPhase.phaseEndDate)
        XCTAssertEqual(withoutPhase.phase, 1)
        XCTAssertFalse(withoutPhase.isPaused)
        XCTAssertNotNil(withPhase.phaseEndDate)
        XCTAssertEqual(withPhase.phase, 2)
        XCTAssertTrue(withPhase.isPaused)
        XCTAssertEqual(withPhase.ownerId, "WorkoutsTab")
    }

    /// AC-2: Round-Trip mit allen sechs Feldern; alle nil kodieren keinen der sechs Schluessel.
    func testContentState_stepFields_roundTrip() throws {
        let start = Date(timeIntervalSince1970: 1_000_000_000)
        var full = MeditationAttributes.ContentState(endDate: start.addingTimeInterval(600), phase: 1,
                                                     ownerId: "WorkoutsTab", isPaused: false, phaseEndDate: nil)
        full.stepLabel = "Ausfallschritt · Rechts"
        full.stepKind = "reps"
        full.stepReps = 12
        full.stepStartDate = start
        full.stepElapsed = 42
        full.totalOpen = true
        let decoded = try JSONDecoder().decode(MeditationAttributes.ContentState.self,
                                               from: JSONEncoder().encode(full))
        XCTAssertEqual(decoded.stepLabel, "Ausfallschritt · Rechts")
        XCTAssertEqual(decoded.stepKind, "reps")
        XCTAssertEqual(decoded.stepReps, 12)
        XCTAssertEqual(decoded.stepStartDate, start)
        XCTAssertEqual(decoded.stepElapsed, 42)
        XCTAssertEqual(decoded.totalOpen, true)

        let empty = MeditationAttributes.ContentState(endDate: start, phase: 1, ownerId: nil, isPaused: false,
                                                      phaseEndDate: nil)
        let json = try XCTUnwrap(String(data: JSONEncoder().encode(empty), encoding: .utf8))
        for key in ["stepLabel", "stepKind", "stepReps", "stepStartDate", "stepElapsed", "totalOpen"] {
            XCTAssertFalse(json.contains(key), "Schluessel \(key) steht im JSON trotz nil: \(json)")
        }
    }

    /// AC-3: Beide Attribut-Kopien deklarieren dieselben ContentState-Felder (inkl. der sechs neuen).
    func testAttributeCopiesDeclareIdenticalContentStateFields() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func fields(_ relative: String) throws -> [String] {
            let text = try String(contentsOf: root.appendingPathComponent(relative), encoding: .utf8)
            let lines = text.components(separatedBy: "\n")
            let start = try XCTUnwrap(lines.firstIndex { $0.contains("struct ContentState") }, "\(relative): ContentState fehlt")
            var depth = 0
            var seenOpen = false
            var result: [String] = []
            for line in lines[start...] {
                let code = line.components(separatedBy: "//").first ?? ""
                depth += code.filter { $0 == "{" }.count
                if code.contains("{") { seenOpen = true }
                let trimmed = code.trimmingCharacters(in: .whitespaces)
                if depth == 1, trimmed.hasPrefix("var ") || trimmed.hasPrefix("let ") {
                    result.append(trimmed.replacingOccurrences(of: " ", with: ""))
                }
                depth -= code.filter { $0 == "}" }.count
                if seenOpen && depth <= 0 { break }
            }
            return result
        }
        let app = try fields("Meditationstimer iOS/MeditationActivityAttributes.swift")
        let widget = try fields("MeditationstimerWidget/MeditationActivityAttributes.swift")
        XCTAssertEqual(app, widget, "ContentState-Felder der beiden Kopien weichen ab")
        let names = app.map { $0.dropFirst(3).prefix { $0 != ":" } }.map(String.init)
        for name in ["stepLabel", "stepKind", "stepReps", "stepStartDate", "stepElapsed", "totalOpen"] {
            XCTAssertTrue(names.contains(name), "Feld \(name) fehlt in den Kopien: \(names)")
        }
    }

    // MARK: - #235 AC-S3-8: Uebergabe an ActivityKit ueber eine reine Funktion
    //
    //  Neue API (baut der Developer): `LiveActivityController.contentState(endDate:phase:ownerId:isPaused:phaseEndDate:step:)`
    //  (`nonisolated static`) -> `MeditationAttributes.ContentState`; `start` und `update` bauen nur noch darueber.
    //  Schrittfelder fuer Atem kommen aus dem bestehenden `LiveStepFields.breath(spec:cursor:label:phaseStart:)`.

    private let atemStart = Date(timeIntervalSince1970: 1_800_000_000)

    /// Atemfolge: 2 Runden 4-0-4-0, danach Halten bis Tippen, danach 1 Runde 4-0-4-0.
    private func atemSpec() -> FlowSpec {
        let breath = AtemView.BreathSection(inhale: 4, holdIn: 0, exhale: 4, holdOut: 0, rounds: 2)
        let hold = AtemView.BreathSection(inhale: 0, holdIn: 0, exhale: 0, holdOut: 0, rounds: 1, untilTap: true)
        let last = AtemView.BreathSection(inhale: 4, holdIn: 0, exhale: 4, holdOut: 0, rounds: 1)
        let preset = AtemView.Preset(name: "Probe 235", emoji: "🫁", inhale: 4, holdIn: 0, exhale: 4, holdOut: 0,
                                     repetitions: 2, sections: [breath, hold, last])
        return FlowSpec(preset)
    }

    private func assertStepFields(_ state: MeditationAttributes.ContentState, _ fields: LiveStepFields,
                                  file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(state.stepLabel, fields.stepLabel, "stepLabel", file: file, line: line)
        XCTAssertEqual(state.stepKind, fields.stepKind, "stepKind", file: file, line: line)
        XCTAssertEqual(state.stepReps, fields.stepReps, "stepReps", file: file, line: line)
        XCTAssertEqual(state.stepStartDate, fields.stepStartDate, "stepStartDate", file: file, line: line)
        XCTAssertEqual(state.stepElapsed, fields.stepElapsed, "stepElapsed", file: file, line: line)
        XCTAssertEqual(state.totalOpen, fields.totalOpen, "totalOpen", file: file, line: line)
    }

    /// Verhalten: Ein zaehlender Atem-Schritt kommt mit Sitzungsende, Abschnittsende und allen Schrittfeldern an.
    func testContentStateZaehlenderAtemSchritt() {
        let step = LiveStepFields.breath(spec: atemSpec(), cursor: FlowCursor(section: 0, round: 0, step: 0),
                                         label: "Abschnitt 1", phaseStart: atemStart)
        XCTAssertEqual(step.fields.stepKind, "timed")
        let state = LiveActivityController.contentState(endDate: step.sessionEnd, phase: 1, ownerId: "AtemTab",
                                                        isPaused: false, phaseEndDate: step.sectionEnd, step: step.fields)
        XCTAssertEqual(state.endDate, step.sessionEnd)
        XCTAssertEqual(state.phase, 1)
        XCTAssertEqual(state.ownerId, "AtemTab")
        XCTAssertFalse(state.isPaused)
        XCTAssertEqual(state.phaseEndDate, step.sectionEnd)
        assertStepFields(state, step.fields)
        XCTAssertEqual(state.stepLabel, "Abschnitt 1")
        XCTAssertEqual(state.totalOpen, true, "danach folgt noch ein Halten bis Tippen")
    }

    /// Verhalten: Halten bis Tippen kommt als `hold` mit Startzeit an (zaehlt hoch), `totalOpen` gesetzt.
    func testContentStateHaltenBisTippen() {
        let phaseStart = atemStart.addingTimeInterval(16)
        let step = LiveStepFields.breath(spec: atemSpec(), cursor: FlowCursor(section: 1, round: 0, step: 0),
                                         label: "Halten", phaseStart: phaseStart)
        let state = LiveActivityController.contentState(endDate: step.sessionEnd, phase: 1, ownerId: "AtemTab",
                                                        isPaused: false, phaseEndDate: step.sectionEnd, step: step.fields)
        assertStepFields(state, step.fields)
        XCTAssertEqual(state.stepKind, "hold")
        XCTAssertEqual(state.stepStartDate, phaseStart)
        XCTAssertEqual(state.totalOpen, true)
        XCTAssertNil(state.stepReps)
        XCTAssertFalse(state.isPaused)
    }

    /// Verhalten: Pausiert kommt `isPaused` an, Schrittfelder (samt eingefrorener Zeit) bleiben erhalten.
    func testContentStatePausiert() {
        let step = LiveStepFields.breath(spec: atemSpec(), cursor: FlowCursor(section: 1, round: 0, step: 0),
                                         label: "Halten", phaseStart: atemStart)
        var fields = step.fields
        fields.stepElapsed = 42
        let paused = LiveActivityController.contentState(endDate: step.sessionEnd, phase: 2, ownerId: nil,
                                                         isPaused: true, phaseEndDate: nil, step: fields)
        XCTAssertTrue(paused.isPaused)
        XCTAssertEqual(paused.phase, 2)
        XCTAssertNil(paused.ownerId)
        XCTAssertNil(paused.phaseEndDate)
        XCTAssertEqual(paused.stepElapsed, 42)
        assertStepFields(paused, fields)
    }

    /// Verhalten: Gleiche Eingabe ergibt denselben Zustand (Start und Aktualisierung bauen ueber dieselbe Funktion);
    /// ohne Schrittfelder entsteht der heutige Zustand ohne Schrittangaben.
    func testStartUndUpdateNutzenDieselbeFunktion() {
        let step = LiveStepFields.breath(spec: atemSpec(), cursor: FlowCursor(section: 2, round: 0, step: 1),
                                         label: "Abschnitt 3", phaseStart: atemStart)
        let first = LiveActivityController.contentState(endDate: step.sessionEnd, phase: 1, ownerId: "AtemTab",
                                                        isPaused: false, phaseEndDate: step.sectionEnd, step: step.fields)
        let second = LiveActivityController.contentState(endDate: step.sessionEnd, phase: 1, ownerId: "AtemTab",
                                                         isPaused: false, phaseEndDate: step.sectionEnd, step: step.fields)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.totalOpen, false, "nach dem letzten Halten ist die Sitzungszeit wieder bekannt")

        let plain = LiveActivityController.contentState(endDate: atemStart, phase: 1, ownerId: "OffenTab",
                                                        isPaused: false, phaseEndDate: nil, step: .none)
        XCTAssertEqual(plain, MeditationAttributes.ContentState(endDate: atemStart, phase: 1, ownerId: "OffenTab",
                                                                isPaused: false, phaseEndDate: nil))
    }
}
#endif
