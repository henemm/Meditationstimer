import XCTest

/// Quelltext-Pruefung (#14, AC-2): Der Abbau-Pfad der Programmkarte (`onDisappear`) beendet die Sitzung ohne
/// Bewertungsblatt und Speicherhinweis, speichert aber weiter; `.task` startet nach dem Ende nicht neu.
final class WorkoutAbbauQuelltextTests: XCTestCase {

    private func source() throws -> String {
        // LeanHealthTimerTests/<Datei> -> Repo-Wurzel
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let url = root.appendingPathComponent("Meditationstimer iOS/Tabs/WorkoutProgramsView.swift")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// Text der Programmkarte ab `struct WorkoutProgramSessionCard`.
    private func card() throws -> String {
        let text = try source()
        guard let start = text.range(of: "struct WorkoutProgramSessionCard") else {
            XCTFail("WorkoutProgramSessionCard fehlt")
            return ""
        }
        return String(text[start.lowerBound...])
    }

    /// Abschnitt zwischen `from` und dem naechsten `to` (exklusiv).
    private func section(_ text: String, from: String, to: String) -> String? {
        guard let a = text.range(of: from),
              let b = text.range(of: to, range: a.upperBound..<text.endIndex) else { return nil }
        return String(text[a.upperBound..<b.lowerBound])
    }

    func testOnDisappearBeendetOhneBlatt() throws {
        let body = try card()
        let block = try XCTUnwrap(section(body, from: ".onDisappear {", to: ".sheet(isPresented: $showEffortSheet"),
                                  "onDisappear-Block der Karte fehlt")
        XCTAssertTrue(block.contains("endSession(manual: true, presentable: false)"),
                      "onDisappear muss endSession(manual: true, presentable: false) rufen")
    }

    func testTaskPrueftSessionEndedVorIdleTimer() throws {
        let body = try card()
        let block = try XCTUnwrap(section(body, from: ".task {", to: "setIdleTimer(true)"),
                                  ".task-Block mit setIdleTimer(true) fehlt")
        XCTAssertTrue(block.contains("guard !sessionEnded else { return }"),
                      ".task muss sessionEnded vor setIdleTimer(true) pruefen")
    }

    func testEndSessionHatPresentableUndSpeichertWeiter() throws {
        let body = try card()
        XCTAssertTrue(body.contains("func endSession(manual: Bool, presentable: Bool = true)"),
                      "endSession braucht den Parameter presentable mit Vorgabe true")
        XCTAssertTrue(body.contains("logSession(presentable: presentable)"),
                      "endSession muss auch ohne Blatt nach Health speichern (logSession(presentable:))")
    }
}
