//
//  HealthAlertKennungenUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED fuer #251 (AC-1): Die Knoepfe der eigenen Health-Hinweisfenster der App sind allein ueber Kennungen
//  zu finden (keine Textsuche, keine Position, keine erzwungene Sprache):
//    health.alert.allow / health.alert.cancel          (Health-Freigabe, Workout- und Meditationsreiter)
//    workout.notSaved.startAnyway / workout.notSaved.settings   ("Workout won't be saved")
//  Nicht ausgeloest: workout.saveFailed.ok / workout.saveFailed.settings ("Not Saved to Health"). Der Alert erscheint erst,
//  wenn ein Programm nach der Mindestdauer ohne Schreibfreigabe endet; das dauert Minuten und ist im Simulator nicht
//  zuverlaessig kurz herzustellen. Diese beiden Kennungen sind NUR im Code gesetzt (WorkoutProgramsView.swift), kein
//  UI-Test belegt sie; der Helfer nutzt sie in `acknowledgeWriteFailedAlertIfAny`.
//  Sprache: Die Grundklasse laeuft in der Sprache des Simulators; `HealthAlertKennungenEnglischUITests` faehrt dieselben
//  Tests mit englischer App-Sprache (#251 AC-1, Ausnahme in Tests/release/test-234-sprache.sh). Die Alerts gehoeren der App,
//  die Sprache des App-Prozesses reicht dafuer.
//
//  Aufruf: ./Scripts/mit-sperren.sh ./Scripts/run-uitests.sh HealthAlertKennungenUITests/
//          ./Scripts/mit-sperren.sh ./Scripts/run-uitests.sh HealthAlertKennungenEnglischUITests/
//

import XCTest

class HealthAlertKennungenUITests: XCTestCase {
    var app: XCUIApplication!
    private let presetName = "Tabata Classic"
    /// Zusaetzliche Startargumente (Sprache), nur in der englischen Unterklasse gesetzt.
    var languageArguments: [String] { [] }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.resetAuthorizationStatus(for: .health)   // Zustand "nie gefragt" (WWDC20 10220), beendet die App
        app.launchArguments = ["enable-testing", "uitest-reset-store", "-countdownBeforeStart", "<integer>300</integer>"]
            + languageArguments
        app.launch()
        app.dismissStartHealthSheetIfAny()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
    }

    // MARK: - Helfer

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private var countdownText: XCUIElement { element("countdown.text") }
    private var startButton: XCUIElement { element("workout.programRow.\(presetName).start") }

    /// Tabs haben keine Kennung: positionsbasiert (0 = Meditation, 1 = Workout).
    private func openTab(_ index: Int) {
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    private func tapProgramStart() {
        openTab(1)
        XCTAssertTrue(startButton.waitForExistence(timeout: 20), "Start-Knopf von \(presetName) fehlt")
        startButton.tap()
    }

    /// Ein Hinweisfenster steht (Beleg, dass das Ausbleiben eines Knopfs an der Kennung liegt, nicht am Ausloeser).
    private func assertAlertShown(_ what: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 10), "Hinweisfenster '\(what)' erscheint nicht",
                      file: file, line: line)
    }

    private func assertButton(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(id).waitForExistence(timeout: 5), "Knopf mit Kennung \(id) fehlt", file: file, line: line)
        // Beleg der Sprache im Protokoll (keine Pruefung ueber Text): Kennung und sichtbare Beschriftung.
        print("KNOPF251 \(id) label=\(element(id).label) sprache=\(languageArguments.isEmpty ? "Simulator" : "en")")
    }

    /// Stellt "Schreiben verweigert" her: Start, Freigabe-Alert ueber Kennung "Allow", im System-Blatt ablehnen.
    private func makeWriteDenied() {
        tapProgramStart()
        assertAlertShown("Health-Freigabe")
        assertButton("health.alert.allow")
        element("health.alert.allow").tap()
        app.dismissHealthSheetIfAny(until: countdownText)
        if countdownText.waitForExistence(timeout: 5) {
            let cancel = element("countdown.cancel")
            XCTAssertTrue(cancel.waitForExistence(timeout: 5), "Cancel im Countdown fehlt")
            cancel.tap()
        }
        XCTAssertTrue(startButton.waitForExistence(timeout: 10), "Programmliste fehlt nach Verweigern")
    }

    // MARK: - Health-Freigabe im Workout-Reiter

    /// Verhalten: Der Freigabe-Alert beim Programmstart zeigt "Allow" und "Cancel" mit den Kennungen
    /// health.alert.allow und health.alert.cancel; "Cancel" schliesst ihn ohne Programmstart.
    func test_workoutFreigabeAlert_knoepfeUeberKennung() throws {
        tapProgramStart()
        assertAlertShown("Health-Freigabe")
        assertButton("health.alert.allow")
        assertButton("health.alert.cancel")
        element("health.alert.cancel").tap()
        XCTAssertFalse(element("health.alert.cancel").waitForExistence(timeout: 3), "Alert bleibt nach Cancel stehen")
        XCTAssertFalse(countdownText.exists, "Nach Cancel darf kein Programm starten")
    }

    // MARK: - Health-Freigabe im Meditationsreiter

    /// Verhalten: Offene Meditation starten ohne Freigabe -> derselbe Alert mit denselben Kennungen
    /// (health.alert.allow, health.alert.cancel); "Cancel" schliesst ihn, die Meditation startet nicht.
    func test_meditationFreigabeAlert_knoepfeUeberKennung() throws {
        openTab(0)
        let play = app.buttons["play.circle.fill"]
        XCTAssertTrue(play.waitForExistence(timeout: 10), "Start-Knopf der offenen Meditation fehlt")
        play.tap()
        assertAlertShown("Health-Freigabe (Meditation)")
        assertButton("health.alert.allow")
        assertButton("health.alert.cancel")
        element("health.alert.cancel").tap()
        XCTAssertFalse(element("health.alert.cancel").waitForExistence(timeout: 3), "Alert bleibt nach Cancel stehen")
    }

    // MARK: - "Workout won't be saved"

    /// Verhalten: Bei verweigerter Schreibfreigabe fragt die App vor dem Start mit zwei Knoepfen nach, gefunden allein
    /// ueber workout.notSaved.startAnyway und workout.notSaved.settings; "Start Anyway" startet das Programm.
    func test_workoutNotSavedAlert_knoepfeUeberKennung() throws {
        makeWriteDenied()
        tapProgramStart()
        assertAlertShown("Workout won't be saved")
        assertButton("workout.notSaved.settings")
        assertButton("workout.notSaved.startAnyway")
        element("workout.notSaved.startAnyway").tap()
        XCTAssertTrue(countdownText.waitForExistence(timeout: 20), "Nach 'Start Anyway' muss das Programm laufen")
    }
}

/// #251 AC-1 (Adversary F001): dieselben Tests mit englischer App-Sprache. Knoepfe weiter nur ueber Kennungen.
final class HealthAlertKennungenEnglischUITests: HealthAlertKennungenUITests {
    override var languageArguments: [String] { ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"] }
}
