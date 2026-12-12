//
//  KarteLoeschenErinnerungUITests.swift
//  LeanHealthTimerUITests
//
//  #229 Runde 3 (S12, Epic #160), AC-16 (Schnitt 0 F007): Wird eine gelieferte Karte in der App geloescht, ist fuer ihre
//  Erinnerung keine Mitteilung mehr geplant. Spec: DOCS/specs/features/feature-229-6-wirkung-sprache.md.
//  Lieferung: Paar `s10-schlaf-check-erinnerung` (Karte und Erinnerung auf diese Karte). Geprueft ueber die Diagnose
//  `reminder.diag.pending` der Erinnerungsliste, ohne Neustart nach dem Loeschen (ein Start plant ohnehin neu).
//  Aufruf: UITEST_NO_RETRY=1 ./Scripts/run-uitests.sh KarteLoeschenErinnerungUITests/<methode>
//

import XCTest

final class KarteLoeschenErinnerungUITests: KetteUITestCase {

    private let paar = "s10-schlaf-check-erinnerung.json"

    override func tearDown() {
        if app.state != .notRunning { app.terminate() }
        withdrawAllPairs()   // Ruecknahme und Zuruecksetzen: weder Erinnerung noch geplante Mitteilung bleibt liegen
        super.tearDown()
    }

    private func startMitDiagnose(_ d: ChainDelivery.Item?, reset: Bool) {
        app.launchArguments = ["enable-testing", "uitest-disk-store", "uitest-reminders-list", "uitest-notifications-diag",
                               "-smartRemindersEnabled", "YES"]
        if reset { app.launchArguments.append("uitest-reset-store") }
        app.launchEnvironment = [:]
        if let d {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = d.json
        }
        app.launch()
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if alert.waitForExistence(timeout: 3), alert.buttons.count == 2 { alert.buttons.element(boundBy: 1).tap() }   // Mitteilungen erlauben
        openTab(2)
    }

    /// Oeffnet die Erinnerungsliste und wartet bis 20 s, bis die Diagnose Zeilen fuer `itemId` hat bzw. keine mehr hat.
    private func geplant(_ itemId: String, erwartet: Bool) -> [String] {
        openTab(0)   // den Einstellungen-Knopf gibt es nur in Meditation und Workout, der Test steht im Tracker-Reiter
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
        let link = el("settings.smartReminders")
        for _ in 0..<10 where !(link.exists && link.isHittable) { app.swipeUp() }
        XCTAssertTrue(link.exists && link.isHittable, "settings.smartReminders nicht antippbar")
        link.tap()
        let diag = el("reminder.diag.pending")
        XCTAssertTrue(diag.waitForExistence(timeout: 15), "Diagnose reminder.diag.pending fehlt")
        func zeilen() -> [String] {
            valueText(diag).split(separator: "\n").map(String.init).filter { $0.hasPrefix(itemId + " | ") }
        }
        let deadline = Date().addingTimeInterval(20)
        while zeilen().isEmpty == erwartet, Date() < deadline {
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Planung")], timeout: 0.5)
        }
        return zeilen()
    }

    /// Verhalten (AC-16): Karte mit Erinnerung geliefert, Mitteilung geplant; nach dem Loeschen der Karte in der App ist fuer sie
    /// keine Mitteilung mehr geplant.
    func testKarteLoeschenNimmtGeplanteMitteilungWeg() throws {
        let d = try ChainDelivery(paar).base()
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(d.json.utf8)) as? [String: Any])
        let items = try XCTUnwrap(root["items"] as? [[String: Any]])
        let erinnerung = try XCTUnwrap(items.first { $0["kind"] as? String == "reminder" }?["itemId"] as? String)

        startMitDiagnose(d, reset: true)
        XCTAssertFalse(geplant(erinnerung, erwartet: true).isEmpty, "Vor dem Loeschen muss eine Mitteilung geplant sein")

        app.terminate()
        startMitDiagnose(nil, reset: false)
        waitForCard(d)
        deleteCardViaMenu(d)
        XCTAssertEqual(geplant(erinnerung, erwartet: false), [], "Nach dem Loeschen der Karte darf keine Mitteilung mehr geplant sein")
    }
}
