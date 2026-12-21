//
//  IPadBreiteUITests.swift
//  LeanHealthTimerUITests
//
//  #350: Auf dem iPad nutzt jeder Reiter die volle Fensterbreite (kein geteilter Bildschirm mit schmaler Spalte).
//  Auf dem iPhone ohne Aussage; der Test steigt dort mit Grund aus.
//

import XCTest

final class IPadBreiteUITests: XCTestCase {

    func testJederReiterNutztDieVolleFensterbreite() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Nur auf dem iPad: Die geteilte Ansicht (schmale Spalte) gibt es nur dort.")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["enable-testing", "uitest-reset-store"]
        app.launch()
        // Auf dem iPad sitzt die Reiterleiste oben und ist keine UITabBar; die Knoepfe tragen die Symbolnamen als Kennung.
        let tabIds = ["figure.mind.and.body", "flame", "chart.bar.fill", "trophy.fill"]
        // In der geteilten Ansicht (Fehlerbild) ist es dagegen die UITabBar unten in der schmalen Spalte.
        func tab(_ index: Int) -> XCUIElement {
            app.tabBars.firstMatch.exists ? app.tabBars.buttons.element(boundBy: index) : app.buttons[tabIds[index]].firstMatch
        }
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30) || app.buttons[tabIds[0]].firstMatch.waitForExistence(timeout: 30), "Reiterleiste fehlt")
        app.dismissHealthSheetIfAny()
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 10))
        let windowWidth = window.frame.width
        XCTAssertGreaterThan(windowWidth, 600, "Fenster unerwartet schmal")
        for index in 0..<4 {
            tab(index).tap()
            let content = app.scrollViews.firstMatch
            XCTAssertTrue(content.waitForExistence(timeout: 10), "Reiter \(index): kein Inhalt")
            XCTAssertGreaterThanOrEqual(content.frame.width, windowWidth * 0.9,
                "Reiter \(index): Inhalt nur \(content.frame.width) von \(windowWidth) Punkten breit")
        }
    }
}
