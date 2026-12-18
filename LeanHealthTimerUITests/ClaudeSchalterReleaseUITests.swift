import XCTest

/// #332: Die fertige Fassung (Release, ohne `enable-testing`) zeigt den Bereich „Claude“ in den Einstellungen.
/// Sinnvoll nur mit `-configuration Release`; im Debug-Bau ist die Verbindung immer an.
/// Startet ohne `enable-testing`, weil dieses Argument die Verbindung unabhängig vom Schalter einschaltet.
final class ClaudeSchalterReleaseUITests: XCTestCase {
    func testFertigeFassungZeigtClaudeInDenEinstellungen() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = []
        app.launch()
        let gear = app.buttons["gearshape"]
        _ = app.dismissHealthSheetIfAny(until: gear)
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
        let link = app.descendants(matching: .any).matching(identifier: "claudeSettings.link").firstMatch
        for _ in 0..<10 where !link.exists { app.swipeUp() }
        XCTAssertTrue(link.waitForExistence(timeout: 15), "Bereich Claude fehlt in den Einstellungen der fertigen Fassung")
    }
}
