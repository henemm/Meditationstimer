//
//  SessionFeedbackUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #49 (AC-9 bis AC-12): Rueckmeldung "Passte das Programm?" im Anstrengungs-Blatt und
//  Tagebuch-Eintrag, gelesen ueber die DEBUG-Anzeige `diaryReadout` (Startargument `uitest-diary-readout`).
//  Aufruf: ./Scripts/run-uitests.sh SessionFeedbackUITests/<Methode>
//
//  Programm: "Tabata Classic" (kuerzestes eingebautes Programm, ca. 230 s). Countdown 3 s per
//  `-countdownBeforeStart`. Die Health-Freigabe wird in einem ersten Start mit langem Countdown
//  erteilt (Programm dort abgebrochen) und gilt fuer den zweiten Start.
//

import XCTest

final class SessionFeedbackUITests: XCTestCase {
    var app: XCUIApplication!
    private let presetName = "Tabata Classic"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.resetAuthorizationStatus(for: .health)
        try grantHealthWithLongCountdown()
        app.terminate()
        launch(countdown: 3)
        openWorkoutTab()
    }

    // MARK: - Helfer

    private func launch(countdown: Int) {
        app = XCUIApplication()
        app.launchArguments = ["enable-testing", "uitest-diary-readout",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
                               "-countdownBeforeStart", "<integer>\(countdown)</integer>"]
        app.launch()
        app.dismissStartHealthSheetIfAny()
    }

    /// Erster Start: Programm starten, "Allow" und Blatt komplett erlauben, im Countdown abbrechen.
    private func grantHealthWithLongCountdown() throws {
        launch(countdown: 300)
        openWorkoutTab()
        startPreset(handlePrompts: false)
        let alert = app.healthAccessAlert
        if alert.waitForExistence(timeout: 10) {
            alert.buttons.matching(NSPredicate(format: "label == 'Allow' OR label == 'Erlauben'")).firstMatch.tap()
            XCTAssertTrue(app.allowHealthSheetCompletely(), "Health-Blatt (Alle auswaehlen / Erlauben) erscheint nicht")
        }
        let cancel = app.buttons.matching(NSPredicate(format: "label == 'Cancel' OR label == 'Abbrechen'")).firstMatch
        if cancel.waitForExistence(timeout: 10) { cancel.tap() }
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Tabs haben keine Kennung: positionsbasiert (1 = Workout).
    private func openWorkoutTab() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 1).tap()
    }

    private func startPreset(handlePrompts: Bool = true) {
        let start = element("workout.programRow.\(presetName).start")
        XCTAssertTrue(start.waitForExistence(timeout: 20), "Start-Knopf von \(presetName) fehlt")
        start.tap()
        if handlePrompts { app.handleProgramStartHealthPrompts() }
    }

    /// Abbruch-Knopf der Karte (Kennung `workout.training.close` seit #234, Beschriftung "Schliessen").
    private var closeButton: XCUIElement { app.buttons["workout.training.close"].firstMatch }

    private var sheetTitle: XCUIElement { app.staticTexts["Wie anstrengend war das?"] }
    private var fitQuestion: XCUIElement { app.staticTexts["Passte das Programm?"] }
    private func ratingButton(_ raw: String) -> XCUIElement { element("feedbackRating.\(raw)") }
    private var noteField: XCUIElement { element("feedbackNote") }

    /// Programm starten, ~5 s nach dem Countdown laufen lassen, per X beenden, auf das Blatt warten.
    private func runAndCloseProgram() {
        startPreset()
        XCTAssertTrue(closeButton.waitForExistence(timeout: 15), "X-Knopf der Programmkarte fehlt")
        let running = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Runde 1 /'")).firstMatch
        XCTAssertTrue(running.waitForExistence(timeout: 20), "Programm laeuft nicht (Rundenanzeige fehlt)")
        // ~5 s weiterlaufen lassen (mehr als 3 s Mindestdauer), ohne sleep: Wartezeit auf ein nie eintretendes Ereignis.
        _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Laufzeit")], timeout: 5)
        closeButton.tap()
        XCTAssertTrue(sheetTitle.waitForExistence(timeout: 15), "Blatt 'Wie anstrengend war das?' erscheint nicht")
    }

    /// Liest die Anzeige im Workout-Tab (nach Schliessen des Blatts).
    private func readout() -> [String: String] {
        let label = app.descendants(matching: .any).matching(identifier: "diaryReadout").firstMatch
        XCTAssertTrue(label.waitForExistence(timeout: 10), "diaryReadout fehlt")
        var dict: [String: String] = [:]
        for part in label.label.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            if kv.count == 2 { dict[String(kv[0])] = String(kv[1]) }
        }
        return dict
    }

    private func waitForReadout(where predicate: @escaping ([String: String]) -> Bool, timeout: TimeInterval = 10) -> [String: String] {
        let deadline = Date().addingTimeInterval(timeout)
        var current = readout()
        while !predicate(current), Date() < deadline {
            _ = XCTWaiter().wait(for: [XCTestExpectation()], timeout: 0.5)
            current = readout()
        }
        return current
    }

    // MARK: - AC-9

    /// Verhalten: Das Blatt zeigt unter der Anstrengung "Passte das Programm?" mit drei Optionen und Notizfeld; keine Vorauswahl.
    func testBlattZeigtRueckmeldungOhneVorauswahl() throws {
        runAndCloseProgram()
        XCTAssertTrue(fitQuestion.waitForExistence(timeout: 5), "Frage 'Passte das Programm?' fehlt")
        for raw in ["too_easy", "right", "too_hard"] {
            let b = ratingButton(raw)
            XCTAssertTrue(b.waitForExistence(timeout: 5), "feedbackRating.\(raw) fehlt")
            XCTAssertFalse(b.isSelected, "feedbackRating.\(raw) darf nicht vorgewaehlt sein")
        }
        XCTAssertTrue(noteField.waitForExistence(timeout: 5), "feedbackNote fehlt")
    }

    // MARK: - AC-10

    /// Verhalten: "Zu schwer" plus Notiz plus Speichern landet im Tagebuch.
    func testSpeichernSchreibtRueckmeldungInsTagebuch() throws {
        runAndCloseProgram()
        let hard = ratingButton("too_hard")
        XCTAssertTrue(hard.waitForExistence(timeout: 5), "feedbackRating.too_hard fehlt")
        hard.tap()
        XCTAssertTrue(noteField.waitForExistence(timeout: 5), "feedbackNote fehlt")
        noteField.tap()
        noteField.typeText("Nach der Planke war Schluss")
        let save = app.buttons["Speichern"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), "Speichern fehlt")
        if !save.isHittable { app.swipeUp() }
        save.tap()
        XCTAssertTrue(sheetTitle.waitForNonExistence(timeout: 15), "Blatt schliesst nicht")
        let r = waitForReadout { $0["rating"] == "too_hard" }
        XCTAssertEqual(r["kind"], "workout")
        XCTAssertEqual(r["completed"], "0")
        XCTAssertEqual(r["rating"], "too_hard")
        XCTAssertEqual(r["note"], "Nach der Planke war Schluss")
        let pid = r["programId"] ?? ""
        XCTAssertTrue(pid.hasPrefix("builtin.") || pid.hasPrefix("own.") || pid.hasPrefix("claude."),
                      "programId unerwartet: \(pid)")
    }

    // MARK: - AC-11

    /// Verhalten: Ueberspringen speichert die Einheit, aber keine Rueckmeldung.
    func testUeberspringenLaesstRueckmeldungLeer() throws {
        let before = Int(readout()["count"] ?? "0") ?? 0
        runAndCloseProgram()
        let skip = app.buttons["Überspringen"]
        XCTAssertTrue(skip.waitForExistence(timeout: 5), "Ueberspringen fehlt")
        skip.tap()
        XCTAssertTrue(sheetTitle.waitForNonExistence(timeout: 15), "Blatt schliesst nicht")
        let r = waitForReadout { (Int($0["count"] ?? "0") ?? 0) == before + 1 }
        XCTAssertEqual(Int(r["count"] ?? "") ?? -1, before + 1, "Eintrag der Einheit fehlt")
        XCTAssertEqual(r["kind"], "workout")
        XCTAssertEqual(r["rating"], "-")
        XCTAssertEqual(r["note"], "-")
    }

    // MARK: - AC-12

    /// Verhalten: Ein bis zum Ende gelaufenes Programm zaehlt als beendet (`completed=1`).
    /// Kuerzestes eingebautes Programm ("Tabata Classic", ca. 230 s), daher grosszuegiger Timeout;
    /// ohne Eingriff in die Programmkarte gibt es kein kuerzeres.
    func testNatuerlichesEndeIstBeendet() throws {
        let before = Int(readout()["count"] ?? "0") ?? 0
        startPreset()
        // Nach dem natuerlichen Ende erscheint das Anstrengungs-Blatt von selbst.
        XCTAssertTrue(sheetTitle.waitForExistence(timeout: 360), "Blatt nach natuerlichem Ende erscheint nicht")
        let skip = app.buttons["Überspringen"]
        XCTAssertTrue(skip.waitForExistence(timeout: 5), "Ueberspringen fehlt")
        skip.tap()
        XCTAssertTrue(sheetTitle.waitForNonExistence(timeout: 15), "Blatt schliesst nicht")
        let r = waitForReadout { (Int($0["count"] ?? "0") ?? 0) == before + 1 }
        XCTAssertEqual(Int(r["count"] ?? "") ?? -1, before + 1)
        XCTAssertEqual(r["kind"], "workout")
        XCTAssertEqual(r["completed"], "1")
    }
}
