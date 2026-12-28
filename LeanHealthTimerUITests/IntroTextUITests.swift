//
//  IntroTextUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #168: Einstiegstext vor der offenen Meditation.
//  Spec: DOCS/specs/features/feature-168-einstiegstext.md (AC-3 bis AC-11).
//  Tests, die tippen und das Speichern pruefen, setzen KEIN -introText (NSArgumentDomain ueberdeckt AppStorage).
//  Aufruf immer als Klasse/Methode: ./Scripts/run-uitests.sh IntroTextUITests/<Methode>
//

import XCTest

final class IntroTextUITests: XCTestCase {
    var app: XCUIApplication!

    private let sentence = "Spüre den Atem."
    private let longSentence = "Spüre, wo der Atem gerade ist. Nichts ändern, nichts erzwingen, einfach nur wahrnehmen, wie er kommt und wieder geht, ganz von allein. Danke."

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Hilfen

    private func launch(_ extra: [String] = []) {
        app.launchArguments = ["enable-testing"] + extra
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private func openMeditationTab() {
        app.dismissStartHealthSheetIfAny()
        let tab = app.tabButton(0)
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "Tab Meditation fehlt")
        tab.tap()
    }

    /// Label und Wert des Feldes zusammengefuegt.
    private func introText() -> String {
        let el = element("meditation.introText")
        return "\(el.label) \(el.value as? String ?? "")"
    }

    private func isHint(_ text: String) -> Bool {
        text.contains(UITestCatalog.text("Add a phrase or mantra"))
    }

    private func waitForIntro(_ matches: @escaping (String) -> Bool, timeout: TimeInterval = 5) -> Bool {
        let el = element("meditation.introText")
        guard el.waitForExistence(timeout: 10) else { return false }
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, !matches(introText()) { _ = el.waitForExistence(timeout: 0.3) }
        return matches(introText())
    }

    private func tapDone(file: StaticString = #filePath, line: UInt = #line) {
        let done = app.buttons["Fertig"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5), "Tastaturknopf 'Fertig' fehlt", file: file, line: line)
        done.tap()
    }

    private func keyboardGone(timeout: TimeInterval = 5) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "count == 0"), object: app.keyboards)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    private func focusField(file: StaticString = #filePath, line: UInt = #line) {
        let el = element("meditation.introText")
        XCTAssertTrue(el.waitForExistence(timeout: 10), "meditation.introText fehlt", file: file, line: line)
        el.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "Tastatur erscheint nicht", file: file, line: line)
    }

    private func deleteAllText() {
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 310))
    }

    /// Stellt den leeren Zustand per Oberflaeche her (ohne -introText-Argument).
    private func ensureEmptyViaUI(file: StaticString = #filePath, line: UInt = #line) {
        let el = element("meditation.introText")
        XCTAssertTrue(el.waitForExistence(timeout: 10), "meditation.introText fehlt", file: file, line: line)
        if isHint(introText()) { return }
        focusField(file: file, line: line)
        deleteAllText()
        tapDone(file: file, line: line)
        XCTAssertTrue(waitForIntro(isHint), "Leerer Zustand nicht herstellbar: '\(introText())'", file: file, line: line)
    }

    private func startMeditation(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.startOpenMeditation(), "Meditation startet nicht", file: file, line: line)
        addTeardownBlock { [app] in
            if let app, app.buttons["Beenden"].firstMatch.exists { app.buttons["Beenden"].firstMatch.tap() }
        }
    }

    // MARK: - AC-3

    /// Verhalten: Ohne Text zeigt die Karte den Hinweis, zwischen Glocken-Zeile und Startknopf.
    func testHintShownWithoutText() throws {
        launch(["-introText", ""])
        openMeditationTab()
        let field = element("meditation.introText")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "meditation.introText fehlt")
        XCTAssertTrue(isHint(introText()), "Hinweis fehlt, Anzeige: '\(introText())'")
        let bell = element("meditation.bellInterval")
        XCTAssertTrue(bell.waitForExistence(timeout: 5), "Zeile meditation.bellInterval fehlt")
        let play = app.buttons["play.circle.fill"]
        XCTAssertTrue(play.waitForExistence(timeout: 5), "Startknopf fehlt")
        XCTAssertGreaterThanOrEqual(field.frame.minY, bell.frame.maxY - 1, "Feld muss unter der Glocken-Zeile liegen")
        XCTAssertLessThan(field.frame.maxY, play.frame.minY + 1, "Feld muss ueber dem Startknopf liegen")
    }

    // MARK: - AC-4

    /// Verhalten: Hinweis antippen, Satz tippen, "Fertig" -> Tastatur weg, Karte zeigt den Satz.
    func testTypingAndDoneSavesSentence() throws {
        launch()
        openMeditationTab()
        ensureEmptyViaUI()
        focusField()
        app.typeText(sentence)
        tapDone()
        XCTAssertTrue(keyboardGone(), "Tastatur bleibt stehen")
        XCTAssertTrue(waitForIntro { $0.contains(self.sentence) }, "Karte zeigt '\(introText())', erwartet den Satz")
        XCTAssertFalse(isHint(introText()), "Hinweis darf nicht mehr erscheinen")
    }

    // MARK: - AC-5

    /// Verhalten: Nur Leerzeichen ergibt nach "Fertig" wieder den Hinweis.
    func testWhitespaceOnlyKeepsHint() throws {
        launch()
        openMeditationTab()
        ensureEmptyViaUI()
        focusField()
        app.typeText("   ")
        tapDone()
        XCTAssertTrue(keyboardGone(), "Tastatur bleibt stehen")
        XCTAssertTrue(waitForIntro(isHint), "Erwartet Hinweis, Anzeige: '\(introText())'")
    }

    // MARK: - AC-6

    /// Verhalten: Langer Satz (drei Zeilen) wird gezeigt, der Startknopf bleibt sichtbar und antippbar.
    func testPrefilledSentenceShownAndStartVisible() throws {
        launch(["-introText", longSentence])
        openMeditationTab()
        let field = element("meditation.introText")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "meditation.introText fehlt")
        XCTAssertFalse(isHint(introText()), "Hinweis statt Satz")
        XCTAssertTrue(introText().contains("Spüre, wo der Atem"), "Satz fehlt: '\(introText())'")
        let play = app.buttons["play.circle.fill"]
        XCTAssertTrue(play.waitForExistence(timeout: 5), "Startknopf fehlt")
        XCTAssertTrue(play.isHittable, "Startknopf nicht antippbar")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(play.frame), "Startknopf ausserhalb des sichtbaren Bereichs")
    }

    // MARK: - AC-7

    /// Verhalten: In der Phase "Dauer" steht der Satz ueber dem Ring statt des Titels "Meditation".
    func testRunningSessionShowsSentenceInsteadOfTitle() throws {
        launch(["-introText", sentence])
        startMeditation()
        let run = element("meditation.runIntro")
        XCTAssertTrue(run.waitForExistence(timeout: 5), "meditation.runIntro fehlt")
        XCTAssertTrue("\(run.label) \(run.value as? String ?? "")".contains(sentence), "Satz fehlt: '\(run.label)'")
        XCTAssertFalse(app.staticTexts["Meditation"].exists, "Titel 'Meditation' darf nicht erscheinen")
    }

    // MARK: - AC-8

    /// Verhalten: Ohne Text zeigt die Sitzung wie bisher den Titel "Meditation".
    func testRunningSessionWithoutTextShowsMeditationTitle() throws {
        launch(["-introText", ""])
        startMeditation()
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 5), "Ring fehlt")
        XCTAssertTrue(app.staticTexts["Meditation"].firstMatch.waitForExistence(timeout: 5), "Titel 'Meditation' fehlt")
        XCTAssertFalse(element("meditation.runIntro").exists, "meditation.runIntro darf ohne Text nicht existieren")
    }

    // MARK: - AC-9

    /// Verhalten (#191 AC-2): Im Ausklang bleibt der Satz stehen, darunter steht die Zeile "Ausklang".
    func testClosingPhaseShowsClosingTitle() throws {
        launch(["-introText", sentence, "-phase1Minutes", "1", "-phase2Minutes", "1"])
        startMeditation()
        let run = element("meditation.runIntro")
        XCTAssertTrue(run.waitForExistence(timeout: 5), "meditation.runIntro fehlt in der Phase Dauer")
        let phase = element("meditation.runPhase")
        XCTAssertTrue(phase.waitForExistence(timeout: 90), "Zeile meditation.runPhase fehlt im Ausklang")
        XCTAssertTrue("\(phase.label) \(phase.value as? String ?? "")".contains(UITestCatalog.text("Closing")),
                      "Zeile 'Ausklang' fehlt: '\(phase.label)'")
        XCTAssertTrue(run.exists, "Satz muss im Ausklang stehen bleiben")
        XCTAssertTrue("\(run.label) \(run.value as? String ?? "")".contains(sentence), "Satz fehlt im Ausklang: '\(run.label)'")
    }

    // MARK: - AC-10

    /// Verhalten: Der Satz bleibt nach App-Neustart erhalten (kein -introText-Argument).
    func testSentencePersistsAfterRelaunch() throws {
        launch()
        openMeditationTab()
        ensureEmptyViaUI()
        focusField()
        app.typeText(sentence)
        tapDone()
        XCTAssertTrue(waitForIntro { $0.contains(self.sentence) }, "Satz nicht gespeichert: '\(introText())'")
        app.terminate()
        app.launch()
        openMeditationTab()
        XCTAssertTrue(waitForIntro { $0.contains(self.sentence) }, "Satz nach Neustart weg: '\(introText())'")
    }

    // MARK: - AC-11

    /// Verhalten: Gespeicherten Satz antippen, loeschen, neuen tippen, "Fertig" -> neuer Satz.
    func testEditingReplacesSentence() throws {
        let newSentence = "Lass los."
        launch()
        openMeditationTab()
        ensureEmptyViaUI()
        focusField()
        app.typeText(sentence)
        tapDone()
        XCTAssertTrue(waitForIntro { $0.contains(self.sentence) }, "Ausgangssatz nicht gespeichert: '\(introText())'")
        focusField()
        deleteAllText()
        app.typeText(newSentence)
        tapDone()
        XCTAssertTrue(keyboardGone(), "Tastatur bleibt stehen")
        XCTAssertTrue(waitForIntro { $0.contains(newSentence) && !$0.contains(self.sentence) },
                      "Karte zeigt '\(introText())', erwartet den neuen Satz")
    }
}
